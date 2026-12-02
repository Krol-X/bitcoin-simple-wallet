# frozen_string_literal: true

module BitcoinSimpleWallet
  # Interactive mode (REPL), entered when the CLI runs with no flags.
  #
  # Commands may be abbreviated to any unambiguous prefix, in the spirit of
  # Ruby's own method naming: +bal+ is +balance+, +q+ is +quit+. A token that
  # matches several commands is rejected as ambiguous.
  #
  # The passphrase is read once per session (see Passphrase) and only lives
  # in memory while the REPL is running; one-shot -a/-s commands are
  # unaffected.
  class Interactive
    COMMANDS = %w[balance send receive help quit].freeze
    ALIASES = { "exit" => "quit" }.freeze
    PROMPT = "bsw> "

    # @param wallet [Wallet] facade the REPL talks to (injected for tests)
    def initialize(wallet:, out: $stdout, err: $stderr, input: $stdin)
      @wallet = wallet
      @out = out
      @err = err
      @input = input
      @passphrase = nil
    end

    # @return [0] always, after quit/EOF
    def run
      @passphrase = Passphrase.read
      prepare_wallet
      @out.puts "Interactive mode. Type 'help' for commands, 'quit' to exit."
      loop { break unless run_once }
      @passphrase = nil
      0
    end

    private

    # Prints the recovery phrase on first run, like the one-shot -a flow.
    def prepare_wallet
      return if @wallet.wallet_initialized?

      words = @wallet.create_wallet!(passphrase: @passphrase)
      @out.puts "Created a new wallet. Your recovery phrase (24 words) is below."
      @out.puts "Back it up NOW — it will NOT be shown again and cannot be recovered:"
      @out.puts Mnemonic.format(words)
      @out.puts
    end

    # Reads and dispatches one line of input.
    # @return [Boolean] false when the session is over
    def run_once
      @out.print PROMPT
      line = @input.gets
      return false if line.nil? # EOF / Ctrl-D

      token, *args = line.split
      return true if token.nil? # empty line: re-prompt

      handle(resolve(token.downcase), args)
    rescue Error => e
      @err.puts "Error: #{e.message}"
      true
    end

    def handle(command, args)
      case command
      when "balance" then show_balance
      when "send"    then run_send(args)
      when "receive" then show_receive
      when "help"    then show_help
      when "quit"
        @out.puts "Bye."
        return false
      end
      true
    end

    # Expands a token to a canonical command, allowing unambiguous prefixes.
    def resolve(token)
      return ALIASES[token] if ALIASES.key?(token)

      matches = COMMANDS.select { |name| name.start_with?(token) }
      return matches.first if matches.one?
      raise Error, "unknown command #{token.inspect} (type 'help')" if matches.empty?

      raise Error, "ambiguous command #{token.inspect}: #{matches.join(", ")}"
    end

    def show_balance
      address = receiving_address
      balance = @wallet.balance(address)
      @out.puts "Address: #{address}"
      @out.puts "Balance: #{balance} sats (#{Amount.format_btc(balance)} BTC)"
    end

    # Prints the receiving address and an ASCII QR code of it (no block
    # glyphs or ANSI codes: safe on any terminal encoding).
    def show_receive
      address = receiving_address
      @out.puts "Address: #{address}"
      @out.puts QrAscii.render(address)
    end

    def run_send(args)
      address = args[0] || ask("Recipient address: ")
      amount = args[1] || ask("Amount in BTC: ")
      sats = Amount.parse_btc(amount)
      txid = @wallet.send_funds(to: address, amount_sats: sats, passphrase: @passphrase)
      @out.puts "Sent #{sats} sats to #{address}"
      @out.puts "TxID: #{txid}"
    end

    def show_help
      @out.puts "Commands:"
      @out.puts "  balance                 show the receiving address and balance"
      @out.puts "  send [ADDRESS] [BTC]    send BTC to ADDRESS (asks when omitted)"
      @out.puts "  receive                 show the receiving address"
      @out.puts "  help                    show this help"
      @out.puts "  quit                    exit the interactive mode"
      @out.puts "Any unambiguous prefix works, e.g. 'bal', 'sen' or 'q'."
    end

    def receiving_address
      @wallet.receive_address(passphrase: @passphrase)
    end

    def ask(question)
      @out.print question
      answer = @input.gets
      raise Error, "no input provided" if answer.nil?

      answer.strip
    end
  end
end
