# frozen_string_literal: true

require "spec_helper"
require "stringio"

# rubocop:disable Metrics/BlockLength
RSpec.describe BitcoinSimpleWallet::CLI do
  subject(:run) do
    described_class.new(argv, out: out, err: err, input: input, wallet: wallet).start
  end

  let(:out) { StringIO.new }
  let(:err) { StringIO.new }
  let(:input) { StringIO.new }
  let(:wallet) do
    instance_double(
      BitcoinSimpleWallet::Wallet,
      wallet_initialized?: true,
      receive_address: "tb1qexampleaddress000000000000000000000",
      balance: 2000,
      send_funds: "deadbeef" * 8
    )
  end

  before { allow(BitcoinSimpleWallet::Passphrase).to receive(:read).and_return("pw") }

  context "with no flags" do
    let(:argv) { [] }
    let(:input) { StringIO.new("quit\n") }

    it "enters interactive mode and exits 0" do
      expect { run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(0) }
      expect(out.string).to include("Interactive mode")
      expect(out.string).to include("Bye.")
    end
  end

  context "with -a" do
    let(:argv) { ["-a"] }

    it "prints address and balance" do
      expect { run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(0) }
      expect(out.string).to include("Address: tb1qexampleaddress")
      expect(out.string).to include("Balance: 2000 sats")
    end
  end

  context "with -s but no amount" do
    let(:argv) { ["-s", "tb1qexampleaddress000000000000000000000"] }

    it "prints a usage error and exits 2" do
      expect { run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(2) }
      expect(err.string).to include("usage: -s ADDRESS AMOUNT")
    end
  end

  context "with -s and an invalid amount" do
    let(:argv) { ["-s", "tb1qexampleaddress000000000000000000000", "one-bitcoin"] }

    it "prints the parse error and exits 2" do
      expect { run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(2) }
      expect(err.string).to include("invalid BTC amount")
    end
  end

  context "with an unknown flag" do
    let(:argv) { ["--nope"] }

    it "prints the parser error and exits 2" do
      expect { run }.to raise_error(SystemExit) { |e| expect(e.status).to eq(2) }
      expect(err.string).to include("Error:")
    end
  end
end

# rubocop:enable Metrics/BlockLength
