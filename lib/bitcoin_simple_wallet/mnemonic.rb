# frozen_string_literal: true

module BitcoinSimpleWallet
  # Renders the recovery phrase as numbered, four-column rows for first-run output.
  module Mnemonic
    # @param [Array<String>] words the words of the recovery phrase
    # @return [String] one numbered row per four words
    def self.format(words)
      numbered = words.each_with_index.map do |word, index|
        Kernel.format("%<n>2d. %<word>s", n: index + 1, word: word)
      end
      numbered.each_slice(4).map { |row| row.join("   ") }.join("\n")
    end
  end
end
