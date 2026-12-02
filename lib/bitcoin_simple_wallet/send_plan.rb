# frozen_string_literal: true

module BitcoinSimpleWallet
  # The "payment order": everything that must be decided before a
  # transaction can be built and signed.
  #
  # Sending money is split into two phases:
  #   1. planning (pure, no bitcoin-flavoured code): which UTXOs to spend,
  #      how much change, which fee tier -> produces this object;
  #   2. execution (bitcoinrb/PSBT): build the transaction, sign it,
  #      extract the raw payload -> TransactionBuilder.
  #
  # This object is the immutable message between the phases. It is a plain
  # value object (Data.define): easy to pass around, compare and inspect,
  # and impossible to mutate by accident once the plan has been made.
  #
  # +receiving+ is the key the wallet signs its own P2WPKH inputs with;
  # the rest is exactly what ends up on the wire.
  SendPlan = Data.define(
    :selected,
    :amount_sats,
    :change_sats,
    :recipient_script,
    :change_script,
    :receiving
  )
end
