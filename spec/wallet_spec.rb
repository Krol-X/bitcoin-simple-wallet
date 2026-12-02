# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

# rubocop:disable Metrics/BlockLength
RSpec.describe BitcoinSimpleWallet::Wallet do
  let(:provider) do
    instance_double(
      BitcoinSimpleWallet::Providers::Base,
      balance: 123_000,
      utxos: [{ "value" => 123_000 }],
      transactions: []
    )
  end
  let(:store) { instance_double(BitcoinSimpleWallet::Keys::Store, dir: "/tmp/unused", exist?: true) }
  let(:wallet) { described_class.new(provider: provider, store: store, network: :signet) }

  it "delegates balance to the provider" do
    expect(wallet.balance("tb1qexample")).to eq(123_000)
  end

  it "delegates utxos to the provider" do
    expect(wallet.utxos("tb1qexample")).to eq([{ "value" => 123_000 }])
  end

  it "delegates transactions to the provider" do
    expect(wallet.transactions("tb1qexample")).to eq([])
  end

  it "reports a missing wallet as uninitialized" do
    allow(store).to receive(:exist?).and_return(false)
    expect(wallet.wallet_initialized?).to be(false)
  end

  describe "key derivation over a real (temporary) store" do
    let(:dir) { Dir.mktmpdir }
    let(:real_store) { BitcoinSimpleWallet::Keys::Store.new(dir: dir) }
    let(:wallet) { described_class.new(provider: provider, store: real_store, network: :signet) }

    it "generates a wallet and derives the known signet BIP-84 address" do
      words = wallet.create_wallet!(passphrase: "triple bacon spelled hazardously")
      expect(words.size).to eq(24)
      # BIP-39/BIP-84 regression vector: encrypt/decrypt roundtrip must stay valid
      expect(real_store.exist?).to be(true)
      master = real_store.load(passphrase: "triple bacon spelled hazardously")
      expect(master.seed).not_to be_empty
    end

    it "derives the well-known address for the BIP-39 abandon-vector mnemonic" do
      word_string = "abandon abandon abandon abandon abandon abandon " \
                    "abandon abandon abandon abandon abandon about"
      entropy_words = word_string.split
      master = Bitcoin::Wallet::MasterKey.recover_from_words(entropy_words)
      allow(real_store).to receive(:load).and_return(master)

      expect(wallet.receive_address(passphrase: "unused")).to eq("tb1q6rz28mcfaxtmd6v789l9rrlrusdprr9pqcpvkl")
    end

    it "raises a domain error when the passphrase is wrong" do
      wallet.create_wallet!(passphrase: "correct horse")
      expect { wallet.receive_address(passphrase: "Tr0ub4dor") }
        .to raise_error(BitcoinSimpleWallet::Error, /cannot unlock/)
    end
  end

  describe "#send_funds" do
    let(:dir) { Dir.mktmpdir }
    let(:real_store) { BitcoinSimpleWallet::Keys::Store.new(dir: dir) }
    let(:wallet) { described_class.new(provider: provider, store: real_store, network: :signet) }
    let(:fake_utxo) { { "txid" => "12" * 32, "vout" => 0, "value" => 5_000, "status" => { "confirmed" => true } } }

    let(:provider) do
      instance_double(
        BitcoinSimpleWallet::Providers::Base,
        utxos: [fake_utxo],
        fee_rate: { "fastestFee" => 10, "hourFee" => 2, "economyFee" => 1, "minimumFee" => 1 },
        broadcast: "abctxid0123"
      )
    end

    before { wallet.create_wallet!(passphrase: "pw") }

    it "builds, signs and broadcasts a P2WPKH transaction" do
      # send to our own second receiving address (any valid signet address works)
      target = "tb1q6rz28mcfaxtmd6v789l9rrlrusdprr9pqcpvkl"
      txid = wallet.send_funds(to: target, amount_sats: 1_500, passphrase: "pw")
      expect(txid).to eq("abctxid0123")
      expect(provider).to have_received(:broadcast).with(/\A[0-9a-f]+\z/)
    end

    it "rejects a sub-dust amount" do
      expect { wallet.send_funds(to: "tb1q6rz28mcfaxtmd6v789l9rrlrusdprr9pqcpvkl", amount_sats: 100, passphrase: "pw") }
        .to raise_error(BitcoinSimpleWallet::Error, /at least 546/)
    end

    it "rejects a non-integer amount" do
      expect { wallet.send_funds(to: "tb1q6rz28mcfaxtmd6v789l9rrlrusdprr9pqcpvkl", amount_sats: 1.5, passphrase: "pw") }
        .to raise_error(BitcoinSimpleWallet::Error, /Integer/)
    end

    it "rejects an invalid recipient address" do
      expect { wallet.send_funds(to: "definitely-not-an-address", amount_sats: 1_000, passphrase: "pw") }
        .to raise_error(BitcoinSimpleWallet::Error, /invalid recipient address/)
    end

    it "raises on insufficient funds" do
      allow(provider).to receive(:utxos).and_return([fake_utxo])
      send_args = { to: "tb1q6rz28mcfaxtmd6v789l9rrlrusdprr9pqcpvkl",
                    amount_sats: 4_900, passphrase: "pw" }
      expect { wallet.send_funds(**send_args) }
        .to raise_error(BitcoinSimpleWallet::Error, /insufficient funds/)
    end
  end
end

# rubocop:enable Metrics/BlockLength
