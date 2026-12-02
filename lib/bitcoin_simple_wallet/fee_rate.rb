# frozen_string_literal: true

module BitcoinSimpleWallet
  # Picks a fee tier from a provider fee-rate hash with sane fallbacks.
  # Values are sat/vB.
  module FeeRate
    TIERS = %w[fastestFee halfHourFee hourFee economyFee minimumFee].freeze

    module_function

    def pick(fee_hash, tier = "hourFee")
      raise Error, "provider returned an invalid fee rate: #{fee_hash.inspect}" unless fee_hash.is_a?(Hash)

      ([tier] + TIERS).uniq.each do |name|
        value = Float(fee_hash[name], exception: false)
        return value if value&.positive?
      end
      raise Error, "provider fee rate is missing all of: #{([tier] + TIERS).uniq.join(", ")}"
    end
  end
end
