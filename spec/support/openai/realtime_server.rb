# frozen_string_literal: true

require "socket"
require "digest"

module LLM
  ##
  # A stub of OpenAI's Realtime API for the speech specs. It accepts one
  # WebSocket connection, records the handshake and the client's
  # messages, then plays back the scripted server events.
  class RealtimeServer
    GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

    ##
    # @return [Integer]
    attr_reader :port

    ##
    # @return [String, nil]
    attr_reader :request_line

    ##
    # @return [Hash<String, String>]
    attr_reader :headers

    ##
    # @return [Array<Hash>]
    attr_reader :messages

    ##
    # @return [Array<String>]
    attr_reader :pongs

    ##
    # @param [Array<Hash, Symbol>] events
    #  Server events to send after the client's three messages; `:ping`
    #  sends a ping, `:close` a close frame, and a Hash under
    #  `fragmented:` is sent as a text frame plus a continuation frame
    # @param [Array] reject
    #  An HTTP status and JSON body to answer the handshake with instead,
    #  plus `chunked: true` to send the body chunked on a kept-alive
    #  connection
    # @param [String, nil] accept
    #  A Sec-WebSocket-Accept value to send instead of the right one
    def initialize(events: [], reject: nil, accept: nil)
      @events = events
      @reject = reject
      @accept = accept
      @headers = {}
      @messages = []
      @pongs = []
      @server = TCPServer.new("127.0.0.1", 0)
      @port = @server.addr[1]
      @connected = false
      @thread = Thread.new { listen }
    end

    ##
    # Waits for the connection to finish, then closes the server
    # @return [void]
    def stop
      @thread.join(5) if @connected
      @server.close
      @thread.join(1)
    end

    private

    def listen
      sock = @server.accept
      @connected = true
      serve(sock)
    rescue IOError
      nil
    end

    def serve(sock)
      @request_line = sock.gets("\r\n").to_s.chomp
      while (line = sock.gets("\r\n")) && line != "\r\n"
        name, value = line.split(":", 2)
        @headers[name.downcase] = value.strip
      end
      return reject(sock) if @reject
      accept = @accept || [Digest::SHA1.digest("#{@headers["sec-websocket-key"]}#{GUID}")].pack("m0")
      sock.write("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n" \
                 "Sec-WebSocket-Accept: #{accept}\r\n\r\n")
      3.times do
        opcode, payload = read_frame(sock)
        return if opcode == 0x8
        @messages << JSON.parse(payload)
      end
      @events.each { play(sock, it) }
      loop do
        opcode, payload = read_frame(sock)
        @pongs << payload if opcode == 0xA
        break if opcode == 0x8
      end
    rescue IOError, SystemCallError
      nil
    ensure
      sock.close
    end

    def reject(sock)
      code, body, options = @reject
      body = JSON.generate(body)
      if options&.dig(:chunked)
        sock.write("HTTP/1.1 #{code} Error\r\nContent-Type: application/json\r\n" \
                   "Transfer-Encoding: chunked\r\nConnection: keep-alive\r\n\r\n" \
                   "#{body.bytesize.to_s(16)}\r\n#{body}\r\n0\r\n\r\n")
        IO.select([sock], nil, nil, 5)
      else
        sock.write("HTTP/1.1 #{code} Error\r\nContent-Type: application/json\r\n" \
                   "Content-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
      end
    end

    def play(sock, event)
      if event == :ping
        write_frame(sock, 0x9, "hi")
      elsif event == :close
        write_frame(sock, 0x8, [1000].pack("n"))
      elsif event[:fragmented]
        json = JSON.generate(event[:fragmented])
        write_frame(sock, 0x1, json[0, 10], fin: false)
        write_frame(sock, 0x0, json[10..])
      else
        write_frame(sock, 0x1, JSON.generate(event))
      end
    end

    def write_frame(sock, opcode, payload, fin: true)
      payload = payload.b
      head = [(fin ? 0x80 : 0) | opcode].pack("C")
      head << if payload.bytesize < 126
        [payload.bytesize].pack("C")
      else
        [126, payload.bytesize].pack("Cn")
      end
      sock.write(head + payload)
    end

    def read_frame(sock)
      head = sock.read(2) or raise EOFError
      byte1, byte2 = head.unpack("CC")
      length = byte2 & 0x7F
      length = sock.read(2).unpack1("n") if length == 126
      length = sock.read(8).unpack1("Q>") if length == 127
      mask = sock.read(4).bytes
      payload = sock.read(length).bytes.each_with_index.map { |b, i| b ^ mask[i % 4] }.pack("C*")
      [byte1 & 0x0F, payload]
    end
  end
end
