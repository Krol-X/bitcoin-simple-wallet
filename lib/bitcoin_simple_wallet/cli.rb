# frozen_string_literal: true

require "optparse"

module BitcoinSimpleWallet
  # Command line entry point: -a (account), -s ADDRESS AMOUNT (send), -h (help).
  #
  # TODO: implement interactive mode
  class CLI
    def self.start(argv = ARGV) = new(argv).start

    def initialize(argv, out: $stdout, err: $stderr, wallet: nil)
      @argv = argv.dup
      @out = out
      @err = err
      @action = :repl
      @active_wallet = wallet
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

      sats = Amount.parse_btc(amount)
      passphrase = Passphrase.read
      txid = active_wallet.send_funds(to: address, amount_sats: sats, passphrase: passphrase)
      @out.puts "Sent #{sats} sats to #{address}"
      @out.puts "TxID: #{txid}"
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
      passphrase = Passphrase.read
      report_first_run!(active_wallet, passphrase) unless active_wallet.wallet_initialized?

      address = active_wallet.receive_address(passphrase: passphrase)
      balance = active_wallet.balance(address)
      @out.puts "Address: #{address}"
      @out.puts "Balance: #{balance} sats (#{Amount.format_btc(balance)} BTC)"
    end

    def report_first_run!(wallet, passphrase)
      words = wallet.create_wallet!(passphrase: passphrase)
      @out.puts "Created a new wallet. Your recovery phrase (24 words) is below."
      @out.puts "Back it up NOW — it will NOT be shown again and cannot be recovered:"
      @out.puts format_mnemonic(words)
      @out.puts
    end

    def format_mnemonic(words)
      numbered = words.each_with_index.map { |word, i| format("%<n>2d. %<word>s", n: i + 1, word: word) }
      numbered.each_slice(4).map { |row| row.join("   ") }.join("\n")
    end

    # Lazily built so tests can inject a double via the wallet: argument.
    def active_wallet
      @active_wallet ||= begin
        config = Config.new
        provider = Providers::Esplora.new(base_url: config.api_base_url)
        Wallet.new(provider: provider, network: config.network)
      end
    end
  end
end
