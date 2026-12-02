# frozen_string_literal: true

module BitcoinSimpleWallet
  module Keys
    # File-backed key store. Keys are expected to live encrypted at rest
    # under storage/ (gitignored); the directory is created lazily by the
    # crypto block.
    #
    # TODO: implement save/load blocks
    class Store
      attr_reader :dir

      def initialize(dir: nil)
        @dir = dir || Config.new.storage_dir
      end

      def exist?(name)
        File.exist?(path(name))
      end

      def path(name)
        File.join(dir, "#{sanitize(name)}.key")
      end

      def save(name, secret, passphrase:)
        raise NotImplementedError, "AES-256-GCM encryption lands with the crypto block"
      end

      def load(name, passphrase:)
        raise NotImplementedError, "AES-256-GCM decryption lands with the crypto block"
      end

      private

      def sanitize(name)
        name.to_s.gsub(/[^a-zA-Z0-9_-]/, "_")
      end
    end
  end
end
