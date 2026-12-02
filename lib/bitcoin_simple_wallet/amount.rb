# frozen_string_literal: true

module BitcoinSimpleWallet
  # satoshi-aware amount parsing/formatting (no Float anywhere).
  module Amount
    SATS_PER_BTC = 100_000_000
    PATTERN = /\A(\d+)(?:\.(\d{1,8}))?\z/

    # Parses a decimal BTC string like "0.0002" / "1.5" / "2" into satoshis.
    # @raise [Error] on malformed input or more than 8 decimals
    def self.parse_btc(string)
      match = PATTERN.match(string.to_s.strip)
      raise Error, "invalid BTC amount: #{string.inspect} (expected e.g. 0.001 or 2.5)" unless match

      btc, fraction = match.captures
      sats = btc.to_i * SATS_PER_BTC
      sats += fraction.ljust(8, "0").to_i if fraction
      sats
    end

    # Formats satoshis as a BTC string without trailing zeros.
    def self.format_btc(sats)
      raise Error, "sats must be a non-negative Integer" unless sats.is_a?(Integer) && sats >= 0

      whole, fraction = sats.divmod(SATS_PER_BTC)
      fraction_str = format("%08d", fraction).sub(/0+\z/, "")
      fraction_str.empty? ? whole.to_s : "#{whole}.#{fraction_str}"
    end
  end
end
