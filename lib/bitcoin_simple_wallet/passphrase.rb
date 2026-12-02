# frozen_string_literal: true

require "io/console"

module BitcoinSimpleWallet
  # Reads the wallet passphrase: BSW_PASSPHRASE from the environment,
  # otherwise an interactive prompt without echo.
  module Passphrase
    # @return [String] the passphrase (never logged)
    def self.read(env: ENV, stdin: $stdin, stdout: $stdout)
      from_env = env["BSW_PASSPHRASE"]
      return from_env unless from_env.nil? || from_env.empty?

      interactive_read!(stdin, stdout)
    end

    def self.interactive_read!(stdin, stdout)
      unless stdin.respond_to?(:noecho) && stdin.tty?
        raise Error, "no BSW_PASSPHRASE set and stdin is not interactive; refusing to ask without a terminal"
      end

      stdout.print "Wallet passphrase: "
      value = stdin.noecho(&:gets).to_s.chomp
      stdout.puts
      raise Error, "passphrase must not be empty" if value.empty?

      value
    end
  end
end
