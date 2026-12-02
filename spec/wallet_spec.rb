# frozen_string_literal: true

require "spec_helper"

RSpec.describe BitcoinSimpleWallet::Wallet do
  let(:provider) do
    instance_double(BitcoinSimpleWallet::Providers::Base, balance: 123_000, utxos: [{ "value" => 123_000 }])
  end
  let(:store) { instance_double(BitcoinSimpleWallet::Keys::Store, dir: "/tmp/unused") }
  let(:wallet) { described_class.new(provider: provider, store: store) }

  it "delegates balance to the provider" do
    expect(wallet.balance("tb1qexample")).to eq(123_000)
  end

  it "delegates utxos to the provider" do
    expect(wallet.utxos("tb1qexample")).to eq([{ "value" => 123_000 }])
  end

  it "raises a domain error for receiving address until keys land" do
    expect { wallet.receive_address }.to raise_error(BitcoinSimpleWallet::Error, /bitcoinrb/)
  end

  it "raises a domain error for sending until the transaction builder lands" do
    expect { wallet.send_funds(to: "tb1qexample", amount_sats: 1_000) }
      .to raise_error(BitcoinSimpleWallet::Error, /not implemented/)
  end
end
