# frozen_string_literal: true

module BitcoinSimpleWallet
  # Renders a string as an ASCII QR code: two characters per module,
  # a 4-module quiet zone on every side. No block glyphs and no ANSI
  # escapes, so it scans and it prints on any terminal encoding.
  module QrAscii
    QUIET = 4

    # @param [String] data the payload to encode (e.g. a bitcoin address)
    # @return [String] the rendered code (newline-separated rows)
    def self.render(data)
      require "rqrcode"
      modules = RQRCode::QRCode.new(data).modules
      pad = " " * (QUIET * 2)
      border = pad + "  " * modules.size + pad
      lines = modules.map { |row| encode_row(row, pad) }
      ([border] + lines + [border]).join("\n")
    end

    # @api private
    def self.encode_row(row, pad)
      pad + row.map { |dark| dark ? "##" : "  " }.join + pad
    end

    private_class_method :encode_row
  end
end
