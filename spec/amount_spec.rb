# frozen_string_literal: true

require "spec_helper"

# rubocop:disable Metrics/BlockLength
RSpec.describe BitcoinSimpleWallet::Amount do
  describe ".parse_btc" do
    it "parses whole BTC" do
      expect(described_class.parse_btc("2")).to eq(200_000_000)
    end

    it "parses fractional BTC to exact satoshis" do
      expect(described_class.parse_btc("1.5")).to eq(150_000_000)
      expect(described_class.parse_btc("0.00000001")).to eq(1)
      expect(described_class.parse_btc("0.0002")).to eq(20_000)
      expect(described_class.parse_btc("0.1")).to eq(10_000_000)
    end

    it "rejects too many decimals" do
      expect { described_class.parse_btc("0.000000001") }
        .to raise_error(BitcoinSimpleWallet::Error, /invalid BTC amount/)
    end

    it "rejects malformed input" do
      ["", "abc", "-1", "1.", ".5", "NaN", "1e-2"].each do |bad|
        expect { described_class.parse_btc(bad) }.to raise_error(BitcoinSimpleWallet::Error, /invalid BTC amount/)
      end
    end
  end

  describe ".format_btc" do
    it "formats with and without fractions" do
      expect(described_class.format_btc(200_000_000)).to eq("2")
      expect(described_class.format_btc(150_000_000)).to eq("1.5")
      expect(described_class.format_btc(20_000)).to eq("0.0002")
      expect(described_class.format_btc(1)).to eq("0.00000001")
      expect(described_class.format_btc(0)).to eq("0")
    end

    it "roundtrips through parse_btc" do
      [0, 1, 546, 20_000, 100_000_000, 90_000_000_000_000].each do |sats|
        expect(described_class.parse_btc(described_class.format_btc(sats))).to eq(sats)
      end
    end

    it "rejects negative input" do
      expect { described_class.format_btc(-1) }.to raise_error(BitcoinSimpleWallet::Error)
    end
  end
end

# rubocop:enable Metrics/BlockLength
