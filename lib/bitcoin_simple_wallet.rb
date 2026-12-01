# frozen_string_literal: true

require "bitcoin"
require "zeitwerk"
require_relative "bitcoin_simple_wallet/version"

loader = Zeitwerk::Loader.for_gem
loader.inflector.inflect("cli" => "CLI")
loader.setup

module BitcoinSimpleWallet
  class Error < StandardError; end
end
