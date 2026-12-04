# frozen_string_literal: true

require "setup"

RSpec.describe "LLM::OpenAI::Audio" do
  let(:key) { ENV["OPENAI_SECRET"] || "TOKEN" }
  let(:provider) { LLM.openai(key:) }

  context "when given a successful create operation",
        vcr: {cassette_name: "openai/audio/successful_create"} do
    subject(:response) { provider.audio.create_speech(input: "A dog on a rocket to the moon", model: "gpt-4o-mini-tts") }

    it "is successful" do
      expect(response).to be_instance_of(LLM::Response)
    end

    it "returns an audio" do
      expect(response.audio).to be_instance_of(LLM::URIData)
      expect(response.audio.content_type).to eq("audio/mpeg")
      expect(response.audio.decoded).to be_instance_of(StringIO)
    end
  end

  context "when given a create operation with a Realtime model" do
    let(:pcm) { "\x01\x00\x02\x00\x03\x00\x04\x00".b }
    let(:events) do
      [
        {type: "session.created"},
        :ping,
        {type: "response.output_audio.delta", delta: [pcm[0, 4]].pack("m0")},
        {fragmented: {type: "response.output_audio.delta", delta: [pcm[4, 4]].pack("m0")}},
        {type: "response.done", response: {status: "completed"}}
      ]
    end
    let(:server) { LLM::RealtimeServer.new(events:) }
    let(:provider) { LLM.openai(key: "TOKEN", host: "127.0.0.1", port: server.port, ssl: false) }

    after { server.stop }

    context "with the default format" do
      subject(:response) { provider.audio.create_speech(input: "A dog on a rocket to the moon") }

      it "returns the audio as WAV" do
        expect(response).to be_instance_of(LLM::Response)
        expect(response.audio).to be_instance_of(LLM::URIData)
        expect(response.audio.content_type).to eq("audio/wav")
        wav = response.audio.decoded.string
        expect(wav.byteslice(0, 4)).to eq("RIFF")
        expect(wav.byteslice(8, 8)).to eq("WAVEfmt ")
        expect(wav.byteslice(24, 4).unpack1("V")).to eq(24_000)
        expect(wav.byteslice(40, 4).unpack1("V")).to eq(pcm.bytesize)
        expect(wav.byteslice(44..)).to eq(pcm)
      end

      it "asks a Realtime model to read the input aloud" do
        response
        server.stop
        expect(server.request_line).to eq("GET /v1/realtime?model=gpt-realtime-2.1-mini HTTP/1.1")
        expect(server.headers).to include("authorization" => "Bearer TOKEN", "upgrade" => "websocket")
        expect(server.messages.map { it["type"] }).to eq(["session.update", "conversation.item.create", "response.create"])
        session = server.messages[0]["session"]
        expect(session).to include("type" => "realtime", "model" => "gpt-realtime-2.1-mini", "output_modalities" => ["audio"])
        expect(session["audio"]["output"]).to eq("format" => {"type" => "audio/pcm", "rate" => 24_000}, "voice" => "alloy")
        expect(server.messages[1]["item"]["content"]).to eq([{"type" => "input_text", "text" => "A dog on a rocket to the moon"}])
      end

      it "answers the server's ping" do
        response
        server.stop
        expect(server.pongs).to eq(["hi"])
      end
    end

    context "with the pcm format" do
      subject(:response) { provider.audio.create_speech(input: "Hello", voice: "marin", response_format: "pcm") }

      it "returns the raw PCM" do
        expect(response.audio.content_type).to eq("audio/L16")
        expect(response.audio.decoded.string).to eq(pcm)
        server.stop
        expect(server.messages[0]["session"]["audio"]["output"]["voice"]).to eq("marin")
      end
    end

    context "when the server sends an error event" do
      let(:events) do
        [{type: "error", error: {type: "invalid_request_error", code: "invalid_value", message: "Invalid voice"}}]
      end

      it "raises the error" do
        expect { provider.audio.create_speech(input: "Hello", voice: "fable") }
          .to raise_error(LLM::InvalidRequestError, /\AInvalid voice\n/)
      end
    end

    context "when the response is not completed" do
      let(:events) do
        [{type: "response.done", response: {status: "incomplete", status_details: {reason: "max_output_tokens"}}}]
      end

      it "raises an error" do
        expect { provider.audio.create_speech(input: "Hello") }
          .to raise_error(LLM::Error, /\ARealtime response incomplete: max_output_tokens\n/)
      end
    end

    context "when the handshake is refused" do
      let(:server) { LLM::RealtimeServer.new(reject: [401, {error: {message: "Incorrect API key provided"}}]) }

      it "raises an authentication error" do
        expect { provider.audio.create_speech(input: "Hello") }.to raise_error(LLM::UnauthorizedError)
      end
    end

    context "when the server closes before the response is done" do
      let(:events) { [:close] }

      it "raises an error" do
        expect { provider.audio.create_speech(input: "Hello") }
          .to raise_error(LLM::Error, /\ARealtime connection closed before the response was done\n/)
      end
    end

    context "when the handshake answers with the wrong accept key" do
      let(:server) { LLM::RealtimeServer.new(events:, accept: "bm90IHRoZSByaWdodCBrZXk=") }

      it "raises an error" do
        expect { provider.audio.create_speech(input: "Hello") }
          .to raise_error(LLM::Error, "WebSocket handshake failed: unexpected Sec-WebSocket-Accept")
      end
    end

    context "when the handshake is refused with a chunked body on a kept-alive connection" do
      let(:server) { LLM::RealtimeServer.new(reject: [401, {error: {message: "Incorrect API key provided"}}, {chunked: true}]) }
      let(:provider) { LLM.openai(key: "TOKEN", host: "127.0.0.1", port: server.port, ssl: false, timeout: 3) }

      it "raises an authentication error without waiting for the connection to close" do
        expect { provider.audio.create_speech(input: "Hello") }.to raise_error(LLM::UnauthorizedError, /Incorrect API key provided/)
      end
    end

    context "when a header contains CR or LF" do
      let(:provider) { LLM.openai(key: "TOKEN\r\nX-Injected: 1", host: "127.0.0.1", port: server.port, ssl: false) }

      it "raises before connecting" do
        expect { provider.audio.create_speech(input: "Hello") }.to raise_error(ArgumentError, "header field cannot include CR/LF")
        server.stop
        expect(server.request_line).to be_nil
      end
    end

    context "with a tracer" do
      let(:tracer) { recorder.new(provider) }
      let(:recorder) do
        Class.new(LLM::Tracer) do
          attr_reader :calls

          def initialize(...)
            super
            @calls = []
          end

          def on_request_start(operation:, model: nil, inputs: nil, request_id: nil)
            @calls << [:start, model, request_id]
            nil
          end

          def on_request_finish(operation:, res:, model: nil, span: nil, outputs: nil, metadata: nil, request_id: nil)
            @calls << [:finish, model, request_id]
            nil
          end

          def on_request_error(ex:, span:, request_id: nil)
            @calls << [:error, ex.class, request_id]
            nil
          end
        end
      end

      before { provider.tracer = tracer }

      it "reports the start and the finish of the request" do
        provider.audio.create_speech(input: "Hello")
        expect(tracer.calls.map(&:first)).to eq([:start, :finish])
        expect(tracer.calls.map { it[1] }).to eq(["gpt-realtime-2.1-mini", "gpt-realtime-2.1-mini"])
        expect(tracer.calls.map(&:last).uniq.size).to eq(1)
      end

      context "when the server sends an error event" do
        let(:events) { [{type: "error", error: {type: "invalid_request_error", message: "Invalid voice"}}] }

        it "reports the error once" do
          expect { provider.audio.create_speech(input: "Hello") }.to raise_error(LLM::InvalidRequestError)
          expect(tracer.calls.map { it[0, 2] }).to eq([[:start, "gpt-realtime-2.1-mini"], [:error, LLM::InvalidRequestError]])
        end
      end
    end

    context "with an unsupported format" do
      it "raises before connecting" do
        expect { provider.audio.create_speech(input: "Hello", response_format: "mp3") }
          .to raise_error(ArgumentError, "response_format must be one of: wav, pcm")
      end
    end
  end

  context "when given a successful transcription operation",
        vcr: {cassette_name: "openai/audio/successful_transcription"} do
    subject(:response) do
      provider.audio.create_transcription(
        file: "spec/fixtures/audio/rocket.mp3"
      )
    rescue => ex
      puts ex.response.body
    end

    it "is successful" do
      expect(response).to be_instance_of(LLM::Response)
    end

    it "returns a transcription" do
      expect(response.text).to eq("A dog on a rocket to the moon.")
    end
  end

  context "when given a successful translation operation",
        vcr: {cassette_name: "openai/audio/successful_translation"} do
    subject(:response) do
      provider.audio.create_translation(
        file: "spec/fixtures/audio/bismillah.mp3"
      )
    end

    it "is successful" do
      expect(response).to be_instance_of(LLM::Response)
    end

    it "returns a translation (Arabic => English)" do
      expect(response.text).to eq("In the name of Allah, the Beneficent, the Merciful.")
    end
  end
end
