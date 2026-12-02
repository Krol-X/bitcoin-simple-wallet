# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "fileutils"

# rubocop:disable Metrics/BlockLength
RSpec.describe BitcoinSimpleWallet::Keys::Store do
  let(:dir) { Dir.mktmpdir }
  let(:store) { described_class.new(dir: dir) }

  after { FileUtils.remove_entry(dir) }

  it "roundtrips the seed through encryption" do
    master = Bitcoin::Wallet::MasterKey.generate
    address_before = begin
      Bitcoin.chain_params = :signet
      key = master.derive("m/84'/1'/0'/0/0")
      Bitcoin::Script.to_p2wpkh(Digest::RMD160.hexdigest(Digest::SHA256.digest(key.pub.htb))).to_addr
    end

    store.save(master, passphrase: "pw-1")
    expect(File.exist?(store.path)).to be(true)
    expect(File.stat(store.path).mode & 0o777).to eq(0o600) if File.stat(store.path).respond_to?(:mode)

    loaded = store.load(passphrase: "pw-1")
    key = loaded.derive("m/84'/1'/0'/0/0")
    address_after = Bitcoin::Script.to_p2wpkh(Digest::RMD160.hexdigest(Digest::SHA256.digest(key.pub.htb))).to_addr
    expect(address_after).to eq(address_before)
  end

  it "never writes plaintext seed bytes to disk" do
    master = Bitcoin::Wallet::MasterKey.generate
    seed_bytes = master.seed.htb
    store.save(master, passphrase: "pw-2")
    raw = File.binread(store.path)
    expect(raw.include?(seed_bytes)).to be(false)
  end

  it "raises a domain error for a missing file" do
    expect { store.load(passphrase: "nope") }
      .to raise_error(BitcoinSimpleWallet::Error, /no wallet yet/)
  end

  it "raises a domain error for a wrong passphrase" do
    store.save(Bitcoin::Wallet::MasterKey.generate, passphrase: "right")
    expect { store.load(passphrase: "wrong") }
      .to raise_error(BitcoinSimpleWallet::Error, /cannot unlock/)
  end
end

# rubocop:enable Metrics/BlockLength
