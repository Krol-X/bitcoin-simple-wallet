# frozen_string_literal: true

require_relative "lib/bitcoin_simple_wallet/version"

Gem::Specification.new do |spec|
  spec.name = "bitcoin_simple_wallet"
  spec.version = BitcoinSimpleWallet::VERSION
  spec.authors = ["Alex Krol"]
  spec.email = ["krolmail@list.ru"]

  spec.summary = "A minimal Bitcoin signet wallet for the command line, with one-shot commands and an interactive mode"
  spec.homepage = "https://github.com/Krol-X/bitcoin-simple-wallet"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 4.0.7"
  # spec.metadata["allowed_push_host"] = ""
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/Krol-X/bitcoin-simple-wallet"

  # Checkout-agnostic file list: works without .git (Docker build context,
  # archive handoffs), no git binary needed.
  spec.files = Dir.glob(%w[exe/* lib/**/* LICENSE.txt README.md], File::FNM_DOTMATCH)
                  .select { |f| File.file?(f) }
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "bitcoinrb", "~> 1.16"
  spec.add_dependency "rqrcode", "~> 3.0"
  spec.add_dependency "zeitwerk", "~> 2.8"
end
