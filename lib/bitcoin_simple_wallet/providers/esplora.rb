# frozen_string_literal: true

require "json"
require "net/http"

module BitcoinSimpleWallet
  module Providers
    # mempool.space / Blockstream Esplora-compatible API client.
    #
    # Works against any Esplora HTTP API: mempool.space (mainnet, signet,
    # testnet, testnet4), blockstream.info or a self-hosted electrs. Network
    # selection lives in Config; this class only knows the base URL.
    class Esplora < Base
      attr_reader :base_url

      def initialize(base_url:)
        super()
        @base_url = base_url.chomp("/")
      end

      def balance(address)
        stats = http_get_json("/address/#{address}")
        net_sats(stats.fetch("chain_stats")) + net_sats(stats.fetch("mempool_stats"))
      end

      def utxos(address)
        http_get_json("/address/#{address}/utxo")
      end

      def transactions(address, limit: 25)
        http_get_json("/address/#{address}/txs").first(limit)
      end

      def broadcast(tx_hex)
        http_request(:post, "/tx", tx_hex.to_s, "text/plain").body
      end

      # mempool.space moved the fees endpoint to /v1; stock Esplora (electrs)
      # serves /fees/recommended. Try the classic path first, fall back on 404.
      def fee_rate
        http_get_json("/fees/recommended")
      rescue Error => e
        raise e unless e.message.include?("(404)")

        http_get_json("/v1/fees/recommended")
      end

      private

      def net_sats(stats)
        stats.fetch("funded_txo_sum") - stats.fetch("spent_txo_sum")
      end

      def http_get_json(path)
        JSON.parse(http_request(:get, path).body)
      end

      def http_request(method, path, body = nil, content_type = nil)
        uri = URI("#{base_url}#{path}")
        response = perform(uri, method, body, content_type)
        unless response.code.to_i.between?(200, 299)
          raise Error, "API request failed (#{response.code}): #{response.body}"
        end

        response
      rescue Timeout::Error, SystemCallError, SocketError, OpenSSL::SSL::SSLError => e
        raise Error, "API request failed: #{e.message}"
      end

      def perform(uri, method, body, content_type)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"
        http.open_timeout = 5
        http.read_timeout = 10
        http.request(build_request(uri, method, body, content_type))
      end

      def build_request(uri, method, body, content_type)
        if method == :get
          Net::HTTP::Get.new(uri)
        else
          request = Net::HTTP::Post.new(uri)
          request["Content-Type"] = content_type if content_type
          request.body = body if body
          request
        end
      end
    end
  end
end
