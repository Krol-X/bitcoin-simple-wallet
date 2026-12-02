# frozen_string_literal: true

module BitcoinSimpleWallet
  module Providers
    # Contract for blockchain API providers.
    #
    # BitcoinSimpleWallet::Error on any failure.
    class Base
      # Balance in satoshis (confirmed + mempool) for the given address.
      def balance(address)
        raise NotImplementedError, "#{self.class}#balance is not implemented"
      end

      # List of UTXOs (provider-shaped hashes) for the given address.
      def utxos(address)
        raise NotImplementedError, "#{self.class}#utxos is not implemented"
      end

      # Most recent transactions for the address (newest first).
      def transactions(address, limit: 25)
        raise NotImplementedError, "#{self.class}#transactions is not implemented"
      end

      # Broadcast a raw transaction hex, returns the txid.
      def broadcast(tx_hex)
        raise NotImplementedError, "#{self.class}#broadcast is not implemented"
      end

      # Fee estimates (e.g. { "halfHourFee" => 2, ... }) in sat/vB.
      def fee_rate
        raise NotImplementedError, "#{self.class}#fee_rate is not implemented"
      end
    end
  end
end
