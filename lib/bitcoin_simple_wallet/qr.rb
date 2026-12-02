# frozen_string_literal: true

module BitcoinSimpleWallet
  # Renders a string as a terminal QR code with ANSI background colors:
  # forced white background cells and forced black modules, so the code
  # looks like a printed sticker and scans on both dark and light terminal
  # themes (a "light glyphs on dark background" rendering is an inverted
  # QR, which most phone cameras refuse to read).
  #
  # Two spaces per module keep cells roughly square on typical terminal
  # fonts (cells are ~2x as tall as wide). A 4-module quiet zone is
  # included on every side, as the standard requires.
  module Qr
    # @param [String] data the payload to encode (e.g. a bitcoin address)
    # @return [String] the rendered code, newline-separated rows, ANSI-framed
    def self.render(data)
      require "rqrcode"
      RQRCode::QRCode.new(data).as_ansi(
        light: "\033[47m",
        dark: "\033[40m",
        fill_character: "  ",
        quiet_zone_size: 4
      )
    end
  end
end
