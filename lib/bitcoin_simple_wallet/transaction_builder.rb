# frozen_string_literal: true

module BitcoinSimpleWallet
  # Builds, signs and serializes the wallet's P2WPKH transaction (PSBT flow),
  # returning raw hex. Spends UTXOs sent to the wallet's own first receiving
  # address, so the prevout scriptPubkey is identical for every input.
  #
  # Consumes the SendPlan produced by the planning phase (read-only).
  class TransactionBuilder
    def initialize(receiving:)
      @receiving = receiving
    end

    def build_and_sign(plan:)
      input_script = p2wpkh_script(@receiving)
      psbt = unsigned_psbt(plan, input_script)
      sign_inputs!(psbt, plan.selected, input_script)

      psbt.finalize!
      psbt.extract_tx.to_payload.bth # extract_tx verifies every signature
    end

    private

    # Unsigned PSBT for +plan+ with every prevout attached (witness_utxo).
    def unsigned_psbt(plan, input_script)
      inputs = build_inputs(plan.selected)
      outputs = build_outputs(plan.amount_sats, plan.change_sats, plan.recipient_script, plan.change_script)
      psbt = psbt(inputs, outputs)
      psbt.inputs.each_with_index do |input, index|
        input.witness_utxo = Bitcoin::TxOut.new(value: plan.selected[index]["value"], script_pubkey: input_script)
      end
      psbt
    end

    def p2wpkh_script(ext_key)
      Bitcoin::Script.to_p2wpkh(
        Digest::RMD160.hexdigest(Digest::SHA256.digest(ext_key.pub.htb))
      )
    end

    def build_inputs(selected)
      selected.map do |utxo|
        Bitcoin::TxIn.new(
          out_point: Bitcoin::OutPoint.from_txid(utxo["txid"], utxo["vout"]),
          sequence: 0xffffffff
        )
      end
    end

    def build_outputs(amount_sats, change_sats, recipient_script, change_script)
      outputs = [Bitcoin::TxOut.new(value: amount_sats, script_pubkey: recipient_script)]
      outputs << Bitcoin::TxOut.new(value: change_sats, script_pubkey: change_script) if change_sats.positive?
      outputs
    end

    def psbt(inputs, outputs)
      tx = Bitcoin::Tx.new
      tx.version = 2
      inputs.each { |input| tx.in << input }
      outputs.each { |output| tx.out << output }
      Bitcoin::PSBT::Tx.new(tx)
    end

    def sign_inputs!(psbt, selected, input_script)
      signing_key = Bitcoin::Key.new(priv_key: @receiving.priv)
      psbt.inputs.each_with_index do |input, index|
        digest = sighash(psbt, index, input_script, selected[index]["value"])
        signature = signing_key.sign(digest, false) + [Bitcoin::SIGHASH_TYPE[:all]].pack("C")
        input.add_sig(signing_key.pubkey, signature)
      end
    end

    def sighash(psbt, index, input_script, amount)
      psbt.tx.sighash_for_input(index, input_script, sig_version: :witness_v0, amount: amount)
    end
  end
end
