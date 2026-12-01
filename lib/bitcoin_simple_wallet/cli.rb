# frozen_string_literal: true

require "optparse"

module BitcoinSimpleWallet
  # Command line entry point: -a (account), -s ADDRESS AMOUNT (send), -h (help).
  # Without flags prints a hint about the upcoming interactive mode.
  class CLI
    def self.start(argv = ARGV) = new(argv).start

    def initialize(argv, out: $stdout, err: $stderr)
      @argv = argv.dup
      @out = out
      @err = err
      @action = :repl
    end

    def start
      dispatch(parser.parse(@argv))
      exit 0
    rescue OptionParser::ParseError, Error => e
      @err.puts "Error: #{e.message}"
      @err.puts parser
      exit 2
    end

    private

    def dispatch(rest)
      case @action
      when :account then show_account
      when :send    then send_command(rest)
      else @out.puts "Interactive mode is under construction. Try -a, -s, or -h."
      end
    end

    def send_command(rest)
      address, amount = rest
      raise Error, "usage: -s ADDRESS AMOUNT" unless address && amount

      send_funds(address, amount)
    end

    def parser
      @parser ||= OptionParser.new do |o|
        o.banner = "Usage: bitcoin_simple_wallet [-a] [-s ADDRESS AMOUNT] [-h]"
        o.on("-a", "--account", "Show address and balance") { @action = :account }
        o.on("-s", "--send",    "Send <ADDRESS> <AMOUNT> BTC") { @action = :send }
        o.on("-h", "--help",    "Show this help") do
          @out.puts o
          exit 0
        end
      end
    end

    def show_account
      @out.puts "Address: not implemented yet (Keys::Generator lands next)"
      @out.puts "Balance: 0 sBTC"
    end

    def send_funds(address, amount)
      @out.puts "Sending #{amount} BTC to #{address}..."
      @out.puts "Not implemented yet (TxBuilder lands with bitcoinrb)"
    end
  end
end
