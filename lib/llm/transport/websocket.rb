# frozen_string_literal: true

class LLM::Transport
  ##
  # {LLM::Transport::WebSocket LLM::Transport::WebSocket} is a minimal
  # WebSocket client (RFC 6455) for APIs that are only reachable over a
  # WebSocket, such as OpenAI's Realtime API. It sends and receives text
  # messages, answers pings, and closes the connection.
  #
  # The opening handshake is written by hand because Net::HTTP reads
  # past informational (1xx) responses, so it can't return the
  # `101 Switching Protocols` that starts a WebSocket session.
  #
  # @api private
  class WebSocket
    require "socket"

    ##
    # The GUID RFC 6455 appends to Sec-WebSocket-Key
    GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

    ##
    # Frame opcodes
    OPCODES = {continuation: 0x0, text: 0x1, binary: 0x2, close: 0x8, ping: 0x9, pong: 0xA}.freeze

    ##
    # The response to the opening handshake. A `101` means the
    # connection was upgraded; any other status is an ordinary HTTP
    # error response, so a provider's error handler can read it.
    class Response < LLM::Transport::Response
      ##
      # @return [String]
      attr_reader :code

      ##
      # @return [Object]
      attr_accessor :body

      ##
      # @param [String] code
      # @param [Hash<String, String>] headers
      # @param [String] body
      def initialize(code, headers, body)
        @code = code
        @headers = headers
        @body = body
      end

      ##
      # @param [String] key
      # @return [String, nil]
      def [](key)
        @headers[key.to_s.downcase]
      end

      ##
      # @param [Object, nil] dest
      # @yieldparam [String] chunk
      # @return [void]
      def read_body(dest = nil, &block)
        dest << body if dest
        block&.call(body)
        body
      end

      ##
      # @return [Boolean]
      def success?
        code == "101"
      end

      ##
      # @return [Boolean]
      def ok?
        code == "101"
      end

      ##
      # @return [Boolean]
      def bad_request?
        code == "400"
      end

      ##
      # @return [Boolean]
      def unauthorized?
        code == "401"
      end

      ##
      # @return [Boolean]
      def forbidden?
        code == "403"
      end

      ##
      # @return [Boolean]
      def not_found?
        code == "404"
      end

      ##
      # @return [Boolean]
      def rate_limited?
        code == "429"
      end

      ##
      # @return [Boolean]
      def server_error?
        code.start_with?("5")
      end
    end

    ##
    # @param [String] host
    # @param [Integer] port
    # @param [Boolean] ssl
    # @param [Integer] timeout
    #  The number of seconds to wait for a read or a write
    # @param [Integer] connect_timeout
    #  The number of seconds to wait for the TCP connection to open
    def initialize(host:, port:, ssl:, timeout:, connect_timeout:)
      @host = host
      @port = port
      @ssl = ssl
      @timeout = timeout
      @connect_timeout = connect_timeout
      @socket = nil
    end

    ##
    # Opens the connection and performs the opening handshake
    # @param [String] path
    #  The request path, including any query string
    # @param [Hash<String, String>] headers
    #  Headers to send with the handshake request
    # @raise [ArgumentError]
    #  When a header name or value contains CR or LF
    # @raise [LLM::Error]
    #  When the server answers `101` without a valid Sec-WebSocket-Accept
    # @return [LLM::Transport::WebSocket::Response]
    def open(path, headers = {})
      LLM.require "digest", "~> 3.3" unless defined?(::Digest)
      key = [SecureRandom.random_bytes(16)].pack("m0")
      request = handshake(path, headers, key)
      @socket = connect
      @socket.write(request)
      res = read_response
      return res unless res.success?
      expected = [Digest::SHA1.digest("#{key}#{GUID}")].pack("m0")
      return res if res["sec-websocket-accept"] == expected
      close
      raise LLM::Error, "WebSocket handshake failed: unexpected Sec-WebSocket-Accept"
    end

    ##
    # Sends a text message
    # @param [String] message
    # @return [void]
    def write(message)
      write_frame(OPCODES[:text], message.b)
    end

    ##
    # Reads the next text or binary message. Pings are answered and
    # pongs are skipped while waiting for it.
    # @return [String, nil]
    #  The message, or nil once the server has closed the connection
    def read
      message = nil
      loop do
        fin, opcode, payload = read_frame
        case opcode
        when OPCODES[:text], OPCODES[:binary] then message = payload
        when OPCODES[:continuation]
          raise LLM::Error, "WebSocket protocol error: unexpected continuation frame" unless message
          message << payload
        when OPCODES[:ping] then next write_frame(OPCODES[:pong], payload)
        when OPCODES[:pong] then next
        when OPCODES[:close]
          close
          return nil
        else raise LLM::Error, "WebSocket protocol error: unknown opcode #{opcode}"
        end
        return message.force_encoding(Encoding::UTF_8) if fin
      end
    end

    ##
    # Sends a close frame when the connection is still open, then closes
    # the socket. Both are best effort, so a connection that has already
    # failed doesn't replace the error that ended it.
    # @return [void]
    def close
      return unless @socket
      begin
        write_frame(OPCODES[:close], [1000].pack("n"))
      rescue
        nil
      end
      @socket.close
    rescue
      nil
    ensure
      @socket = nil
    end

    private

    def connect
      socket = TCPSocket.new(@host, @port, connect_timeout: @connect_timeout)
      socket.timeout = @timeout
      return socket unless @ssl
      LLM.require "openssl", "~> 4.0" unless defined?(::OpenSSL)
      context = OpenSSL::SSL::SSLContext.new
      context.set_params(verify_mode: OpenSSL::SSL::VERIFY_PEER)
      ssl = OpenSSL::SSL::SSLSocket.new(socket, context)
      ssl.hostname = @host
      ssl.sync_close = true
      ssl.connect
      ssl.post_connection_check(@host)
      ssl
    end

    def handshake(path, headers, key)
      host = [80, 443].include?(@port) ? @host : "#{@host}:#{@port}"
      lines = [
        "GET #{path} HTTP/1.1",
        "Host: #{host}",
        "Upgrade: websocket",
        "Connection: Upgrade",
        "Sec-WebSocket-Key: #{key}",
        "Sec-WebSocket-Version: 13"
      ]
      headers.each do |name, value|
        next if name.to_s.casecmp?("content-type")
        raise ArgumentError, "header field cannot include CR/LF" if "#{name}#{value}".match?(/[\r\n]/)
        lines << "#{name}: #{value}"
      end
      "#{lines.join("\r\n")}\r\n\r\n"
    end

    def read_response
      status = @socket.gets("\r\n").to_s
      code = status.split(" ", 3)[1].to_s
      raise LLM::Error, "WebSocket handshake failed: no HTTP status line" if code.empty?
      headers = {}
      while (line = @socket.gets("\r\n")) && line != "\r\n"
        name, value = line.split(":", 2)
        headers[name.to_s.strip.downcase] = value.to_s.strip
      end
      body = (code == "101") ? "" : read_body(headers)
      Response.new(code, headers, body)
    end

    def read_body(headers)
      if headers["transfer-encoding"].to_s.downcase.include?("chunked")
        body = +""
        while (size = @socket.gets("\r\n").to_s.split(";").first.to_s.strip.to_i(16)) > 0
          body << read_exactly(size)
          @socket.gets("\r\n")
        end
        body
      elsif headers["content-length"]
        read_exactly(headers["content-length"].to_i)
      else
        @socket.read.to_s
      end
    end

    def read_frame
      byte1, byte2 = read_exactly(2).unpack("CC")
      fin = byte1.anybits?(0x80)
      opcode = byte1 & 0x0F
      length = byte2 & 0x7F
      length = read_exactly(2).unpack1("n") if length == 126
      length = read_exactly(8).unpack1("Q>") if length == 127
      mask = byte2.anybits?(0x80) ? read_exactly(4).bytes : nil
      payload = read_exactly(length)
      payload = unmask(payload, mask) if mask
      [fin, opcode, payload]
    end

    def write_frame(opcode, payload)
      mask = SecureRandom.random_bytes(4).bytes
      frame = [0x80 | opcode].pack("C")
      frame << if payload.bytesize < 126
        [0x80 | payload.bytesize].pack("C")
      elsif payload.bytesize < 65_536
        [0x80 | 126, payload.bytesize].pack("Cn")
      else
        [0x80 | 127, payload.bytesize].pack("CQ>")
      end
      frame << mask.pack("C*") << unmask(payload, mask)
      @socket.write(frame)
    end

    def unmask(payload, mask)
      payload.bytes.each_with_index.map { |byte, i| byte ^ mask[i % 4] }.pack("C*")
    end

    def read_exactly(length)
      data = @socket.read(length)
      raise EOFError, "WebSocket connection closed by the server" if data.nil? || data.bytesize < length
      data
    end
  end
end
