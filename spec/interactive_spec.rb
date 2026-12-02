# frozen_string_literal: true

require "spec_helper"
require "stringio"

# rubocop:disable Metrics/BlockLength
RSpec.describe BitcoinSimpleWallet::Interactive do
  subject(:run) { described_class.new(wallet: wallet, out: out, err: err, input: input).run }

  let(:out) { StringIO.new }
  let(:err) { StringIO.new }
  let(:input) { StringIO.new(script) }
  let(:script) { "quit\n" }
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

  it "greets, exits on quit and returns 0" do
    expect(run).to eq(0)
    expect(out.string).to include("Interactive mode")
    expect(out.string).to include("Bye.")
  end

  it "exits cleanly on EOF" do
    let_script = StringIO.new("")
    repl = described_class.new(wallet: wallet, out: out, err: err, input: let_script)
    expect(repl.run).to eq(0)
  end

  it "prints help with abbreviation hint" do
    let_script = StringIO.new("help\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(out.string).to include("  balance")
    expect(out.string).to include("  send")
    expect(out.string).to include("Any unambiguous prefix")
  end

  it "resolves unambiguous prefixes like Ruby method names" do
    expect(described_class.new(wallet: wallet, out: out, err: err, input: StringIO.new).send(:resolve,
                                                                                             "bal")).to eq("balance")
    expect(described_class.new(wallet: wallet, out: out, err: err, input: StringIO.new).send(:resolve,
                                                                                             "sen")).to eq("send")
    expect(described_class.new(wallet: wallet, out: out, err: err, input: StringIO.new).send(:resolve,
                                                                                             "q")).to eq("quit")
    expect(described_class.new(wallet: wallet, out: out, err: err, input: StringIO.new).send(:resolve,
                                                                                             "exit")).to eq("quit")
  end

  it "rejects an unknown command and keeps the session alive" do
    let_script = StringIO.new("frobnicate\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(err.string).to include("unknown command")
    expect(out.string).to include("Bye.")
  end

  it "rejects an ambiguous prefix" do
    stub_const("BitcoinSimpleWallet::Interactive::COMMANDS", %w[send sell quit])
    repl = described_class.new(wallet: wallet, out: out, err: err, input: StringIO.new)
    expect { repl.send(:resolve, "se") }.to raise_error(BitcoinSimpleWallet::Error, /ambiguous command/)
  end

  it "shows the address and balance for 'bal'" do
    let_script = StringIO.new("bal\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(out.string).to include("Address: tb1qexampleaddress")
    expect(out.string).to include("Balance: 2000 sats (0.00002 BTC)")
  end

  it "shows the address and an ANSI QR code for 'receive'" do
    let_script = StringIO.new("receive\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(out.string).to include("Address: tb1qexampleaddress")
    expect(out.string).to include("\033[47m")
    expect(out.string).to include("\033[40m")
    expect(out.string.lines.count).to be > 15
    expect(out.string).not_to include("Balance:")
  end

  it "sends with inline arguments" do
    let_script = StringIO.new("send tb1qrecipient 0.001\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(wallet).to have_received(:send_funds)
      .with(to: "tb1qrecipient", amount_sats: 100_000, passphrase: "pw")
    expect(out.string).to include("Sent 100000 sats to tb1qrecipient")
    expect(out.string).to include("TxID: #{"deadbeef" * 8}")
  end

  it "asks for address and amount when they are missing" do
    let_script = StringIO.new("send\ntb1qrecipient\n0.001\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(wallet).to have_received(:send_funds)
      .with(to: "tb1qrecipient", amount_sats: 100_000, passphrase: "pw")
  end

  it "prints the parse error for a bad amount without sending" do
    let_script = StringIO.new("send tb1qrecipient one-bitcoin\nquit\n")
    described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
    expect(err.string).to include("invalid BTC amount")
    expect(wallet).not_to have_received(:send_funds)
  end

  context "when the wallet is not initialized yet" do
    let(:mnemonic) { (%w[abandon] * 23 + ["art"]).freeze }
    let(:wallet) do
      instance_double(
        BitcoinSimpleWallet::Wallet,
        wallet_initialized?: false,
        create_wallet!: mnemonic,
        receive_address: "tb1qexampleaddress000000000000000000000",
        balance: 0
      )
    end

    it "creates the wallet, shows the phrase once and keeps the session alive" do
      let_script = StringIO.new("balance\nquit\n")
      described_class.new(wallet: wallet, out: out, err: err, input: let_script).run
      expect(wallet).to have_received(:create_wallet!).with(passphrase: "pw")
      expect(out.string).to include("recovery phrase (24 words)")
      expect(out.string).to include(" 1. abandon")
      expect(out.string).to include("Balance: 0 sats")
    end
  end
end

# rubocop:enable Metrics/BlockLength
