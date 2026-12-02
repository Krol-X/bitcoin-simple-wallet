# frozen_string_literal: true

module BitcoinSimpleWallet
  # Facade over the providers and the key store.
  # The CLI/REPL talk to this class only; provider and store are injected
  # so the facade stays trivially testable.
  class Wallet
    def initialize(provider:, store: Keys::Store.new)
      @provider = provider
      @store = store
    end

    def balance(address)
      provider.balance(address)
    end

    def utxos(address)
      provider.utxos(address)
    end

    def transactions(address)
      provider.transactions(address)
    end

    # TODO: derive the receiving address from the stored key (bitcoinrb, BIP-84).
    def receive_address
      raise Error, "key derivation lands with the bitcoinrb block"
    end

    # TODO: build, sign and broadcast a P2WPKH transaction (PSBT path).
    def send_funds(to:, amount_sats:)
      raise Error, "sending #{amount_sats} sats to #{to} is not implemented yet"
    end

    private

    attr_reader :provider, :store
  end
end
