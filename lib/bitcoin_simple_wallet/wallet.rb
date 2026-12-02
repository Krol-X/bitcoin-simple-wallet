# frozen_string_literal: true

require "bitcoin"

module BitcoinSimpleWallet
  # Facade over the providers and the key store.
  # The CLI/REPL talk to this class only; provider, store and network are
  # injected so the facade stays trivially testable.
  #
  # Key handling follows BIP-84 (m/84'/COIN'/ACCOUNT'/chain/index): the first
  # receiving address is m/84'/1'/0'/0/0 on signet/testnet/testnet4 (coin_type 1)
  # and m/84'/0'/0'/0/0 on mainnet. The change chain is /1/.
  class Wallet
    def initialize(provider:, store: Keys::Store.new, network: :signet)
      @provider = provider
      @store = store
      @network = network.to_sym
      Bitcoin.chain_params = @network # process-wide; idempotent
    end

    def balance(address)
      @provider.balance(address)
    end

    def utxos(address)
      @provider.utxos(address)
    end

    def transactions(address)
      @provider.transactions(address)
    end

    def wallet_initialized?
      @store.exist?
    end

    # Creates a brand-new wallet, persists it encrypted and returns the
    # recovery phrase. The phrase is NOT stored anywhere else and must be
    # backed up by the caller right now.
    # @return [Array<String>] 24 words
    def create_wallet!(passphrase:)
      master = Bitcoin::Wallet::MasterKey.generate
      mnemonic = master.mnemonic
      @store.save(master, passphrase: passphrase)
      mnemonic
    end

    # First receiving address (BIP-84, m/84'/coin'/0'/0/0).
    def receive_address(passphrase:)
      receiving = derive_key(master(passphrase), derivation_path(0))
      p2wpkh_address(receiving)
    end

    # Builds, signs and broadcasts a P2WPKH transaction spending the wallet's
    # UTXOs. Returns the broadcast transaction id.
    def send_funds(to:, amount_sats:, passphrase:, fee_tier: "hourFee")
      raise Error, "amount_sats must be an Integer" unless amount_sats.is_a?(Integer)
      raise Error, "amount must be at least #{UtxoSelector::DUST_SATS} sats" if amount_sats < UtxoSelector::DUST_SATS

      plan = build_plan(to, amount_sats, passphrase, fee_tier)
      builder = TransactionBuilder.new(receiving: plan.receiving)
      args = plan.to_h.slice(:selected, :amount_sats, :change_sats, :recipient_script, :change_script)
      tx_hex = builder.build_and_sign(**args)
      @provider.broadcast(tx_hex).to_s.strip
    end

    private

    def master(passphrase)
      @store.load(passphrase: passphrase)
    end

    SendPlan = Data.define(:selected, :amount_sats, :change_sats, :recipient_script, :change_script, :receiving)

    def build_plan(to, amount_sats, passphrase, fee_tier)
      receiving, change = derive_wallet_keys(passphrase)
      selected, change_sats = pick_selection(normalized_utxos(p2wpkh_address(receiving)), amount_sats, fee_tier)
      SendPlan.new(
        selected: selected,
        amount_sats: amount_sats,
        change_sats: change_sats,
        recipient_script: script_from_address!(to),
        change_script: p2wpkh_script(change),
        receiving: receiving
      )
    end

    def derive_wallet_keys(passphrase)
      seed = master(passphrase)
      [derive_key(seed, derivation_path(0)), derive_key(seed, derivation_path(1))]
    end

    def pick_selection(utxos, amount_sats, fee_tier)
      fee_rate = FeeRate.pick(@provider.fee_rate, fee_tier)
      selected, change_sats = UtxoSelector.new.select(utxos, amount_sats, fee_rate)
      unless selected
        raise Error, "insufficient funds: have #{utxos.sum { |u| u["value"] }} sats, " \
                     "not enough to cover #{amount_sats} sats plus fees"
      end

      [selected, change_sats]
    end

    def derivation_path(chain) = format("m/84'/%<coin>d'/0'/%<chain>d/0", coin: coin_type, chain: chain)
    def coin_type = @network == :mainnet ? 0 : 1

    def derive_key(master, path)
      master.derive(path)
    end

    def p2wpkh_script(ext_key)
      Bitcoin::Script.to_p2wpkh(hash160(ext_key.pub))
    end

    def p2wpkh_address(ext_key)
      p2wpkh_script(ext_key).to_addr
    end

    def hash160(pubkey_hex)
      Digest::RMD160.hexdigest(Digest::SHA256.digest(pubkey_hex.htb))
    end

    # Validates the address against the configured chain and returns its script.
    def script_from_address!(address)
      Bitcoin::Script.parse_from_addr(address)
    rescue ArgumentError => e
      raise Error, "invalid recipient address #{address}: #{e.message}"
    end

    def normalized_utxos(address)
      utxos = @provider.utxos(address).map { |u| normalize_utxo(u) }
      raise Error, "no spendable UTXOs for #{address}" if utxos.empty?

      utxos
    end

    def normalize_utxo(utxo)
      value = utxo.fetch("value") { raise Error, "UTXO is missing value: #{utxo.inspect}" }
      valid_value = value.is_a?(Integer) && value.positive?
      raise Error, "UTXO value must be a positive Integer, got: #{value.inspect}" unless valid_value

      { "txid" => utxo.fetch("txid"), "vout" => utxo.fetch("vout"), "value" => value }
    rescue KeyError => e
      raise Error, "UTXO is missing #{e.key}: #{utxo.inspect}"
    end
  end
end
