# frozen_string_literal: true

require "fileutils"

module BitcoinSimpleWallet
  module Keys
    # Passphrase-protected, file-backed store for the wallet's BIP-39 seed.
    #
    # The seed is never written to disk in plaintext: saving encrypts it with
    # AES-256-GCM (PBKDF2-HMAC-SHA512 key derivation, 210k rounds) via
    # Bitcoin::Wallet::MasterKey, and the file is created with mode 0600.
    # Plaintext restoration is impossible without the passphrase.
    class Store
      FILE_NAME = "wallet.key"
      FILE_MODE = 0o600

      attr_reader :dir

      def initialize(dir: nil)
        @dir = dir || Config.new.storage_dir
      end

      def path
        File.join(dir, FILE_NAME)
      end

      def exist?
        File.exist?(path)
      end

      # Encrypts the master key (mutating it) and writes the payload.
      # @return [String] the path the payload was written to
      def save(master_key, passphrase:)
        raise Error, "master key is already encrypted" if master_key.encrypted

        FileUtils.mkdir_p(dir)
        master_key.encrypt(passphrase)
        File.open(path, "wb", FILE_MODE) do |file|
          file.write(master_key.to_payload)
        end
        path
      end

      # Decrypts the stored seed.
      # @return [Bitcoin::Wallet::MasterKey] a decrypted master key
      # @raise [Error] when the file is missing, the passphrase is wrong,
      #   or the payload is corrupted
      def load(passphrase:)
        raise Error, "no wallet yet (missing #{File.join(dir, FILE_NAME)})" unless exist?

        master_key = Bitcoin::Wallet::MasterKey.parse_from_payload(File.binread(path))
        master_key.decrypt(passphrase)
        master_key
      rescue ArgumentError => e
        raise Error, "cannot unlock wallet (wrong passphrase?): #{e.message}"
      end
    end
  end
end
