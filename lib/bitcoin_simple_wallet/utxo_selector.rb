# frozen_string_literal: true

module BitcoinSimpleWallet
  # Largest-first UTXO selection for a single-address P2WPKH wallet.
  #
  # Estimates P2WPKH transaction size at 10.5 + 68 per input + 31 per output.
  # When the leftover would be dust it is folded into the miner fee instead
  # of creating a dust change output.
  class UtxoSelector
    DUST_SATS = 546

    # @return [Array] [selected utxos, change in sats] or [nil, 0]
    def select(utxos, amount_sats, fee_rate_sats_vb)
      selected = []
      sum = 0
      utxos.sort_by { |utxo| -utxo["value"] }.each do |utxo|
        selected << utxo
        sum += utxo["value"]
        change = sum - amount_sats - fee(selected.size, 2, fee_rate_sats_vb)
        return [selected, change] if change >= DUST_SATS
        return [selected, 0] if sum >= amount_sats + fee(selected.size, 1, fee_rate_sats_vb)
      end
      [nil, 0]
    end

    def vsize_estimate(input_count, output_count)
      (10.5 + 68 * input_count + 31 * output_count).ceil
    end

    private

    def fee(input_count, output_count, fee_rate_sats_vb)
      (vsize_estimate(input_count, output_count) * fee_rate_sats_vb).ceil
    end
  end
end
