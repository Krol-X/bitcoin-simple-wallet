# frozen_string_literal: true

module BitcoinSimpleWallet
  # Runtime configuration: network selection and API endpoints.
  #
  # Values come from the environment (BSW_NETWORK, BSW_API_BASE_URL,
  # BSW_STORAGE_DIR) with sensible signet defaults; every lookup is explicit
  # so tests can inject a bare Hash instead of touching ENV.
  class Config
    NETWORKS = %i[signet testnet testnet4 mainnet].freeze

    MEMPOOL_BASE_URLS = {
      signet: "https://mempool.space/signet/api",
      testnet: "https://mempool.space/testnet/api",
      testnet4: "https://mempool.space/testnet4/api",
      mainnet: "https://mempool.space/api"
    }.freeze

    DEFAULT_NETWORK = :signet

    attr_reader :network

    def initialize(env: ENV, network: nil)
      @env = env
      @network = (network || env["BSW_NETWORK"] || DEFAULT_NETWORK).to_sym
      raise_unless_supported!
    end

    def api_base_url
      env["BSW_API_BASE_URL"] || MEMPOOL_BASE_URLS.fetch(network)
    end

    def storage_dir
      env["BSW_STORAGE_DIR"] || File.join(project_root, "storage")
    end

    private

    attr_reader :env

    def raise_unless_supported!
      return if NETWORKS.include?(@network)

      raise Error, "unknown network: #{@network} (expected one of: #{NETWORKS.join(", ")})"
    end

    def project_root
      File.expand_path("../..", __dir__)
    end
  end
end
