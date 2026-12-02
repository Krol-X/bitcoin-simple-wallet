# frozen_string_literal: true

require "spec_helper"

# rubocop:disable Metrics/BlockLength

RSpec.describe BitcoinSimpleWallet::Config do
  it "defaults to signet with the signet mempool endpoint" do
    config = described_class.new(env: {})
    expect(config.network).to eq(:signet)
    expect(config.api_base_url).to eq("https://mempool.space/signet/api")
  end

  it "honours BSW_NETWORK" do
    config = described_class.new(env: { "BSW_NETWORK" => "mainnet" })
    expect(config.api_base_url).to eq("https://mempool.space/api")
  end

  it "prefers an explicit network over BSW_NETWORK" do
    config = described_class.new(env: { "BSW_NETWORK" => "mainnet" }, network: "signet")
    expect(config.network).to eq(:signet)
    expect(config.api_base_url).to eq("https://mempool.space/signet/api")
  end

  it "lets BSW_API_BASE_URL win over the network-derived default" do
    config = described_class.new(env: { "BSW_NETWORK" => "mainnet",
                                        "BSW_API_BASE_URL" => "https://example.invalid/api" })
    expect(config.network).to eq(:mainnet)
    expect(config.api_base_url).to eq("https://example.invalid/api")
  end

  it "lets BSW_API_BASE_URL win even with an explicit network argument" do
    config = described_class.new(env: { "BSW_API_BASE_URL" => "https://example.invalid/api" }, network: "testnet")
    expect(config.network).to eq(:testnet)
    expect(config.api_base_url).to eq("https://example.invalid/api")
  end

  it "rejects an unknown network" do
    expect { described_class.new(env: {}, network: "dogecoin") }
      .to raise_error(BitcoinSimpleWallet::Error, /unknown network/)
  end

  it "allows overriding the API base URL" do
    config = described_class.new(env: { "BSW_API_BASE_URL" => "https://example.invalid/api" })
    expect(config.api_base_url).to eq("https://example.invalid/api")
  end

  it "honours BSW_STORAGE_DIR" do
    config = described_class.new(env: { "BSW_STORAGE_DIR" => "/tmp/somewhere" })
    expect(config.storage_dir).to eq("/tmp/somewhere")
  end

  it "defaults the storage dir to ./storage relative to the project root" do
    config = described_class.new(env: {})
    expect(config.storage_dir).to end_with("storage")
  end
end

# rubocop:enable Metrics/BlockLength
