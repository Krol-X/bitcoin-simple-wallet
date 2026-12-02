# frozen_string_literal: true

require "spec_helper"

RSpec.describe BitcoinSimpleWallet::Providers::Esplora do
  it "strips the trailing slash from the base URL" do
    provider = described_class.new(base_url: "https://example.invalid/api/")
    expect(provider.base_url).to eq("https://example.invalid/api")
  end

  it "keeps a well-formed base URL unchanged" do
    provider = described_class.new(base_url: "https://example.invalid/api")
    expect(provider.base_url).to eq("https://example.invalid/api")
  end

  it "raises a domain error (not a raw network error) when the host is unreachable" do
    provider = described_class.new(base_url: "https://127.0.0.1:1")
    expect { provider.fee_rate }.to raise_error(BitcoinSimpleWallet::Error)
  end
end
