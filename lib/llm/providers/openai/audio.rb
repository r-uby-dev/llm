# frozen_string_literal: true

class LLM::OpenAI
  ##
  # The {LLM::OpenAI::Audio LLM::OpenAI::Audio} class provides an audio
  # object for interacting with [OpenAI's audio API](https://platform.openai.com/docs/api-reference/audio/createSpeech).
  # @example
  #   llm = LLM.openai(key: ENV["KEY"])
  #   res = llm.audio.create_speech(input: "A dog on a rocket to the moon")
  #   IO.copy_stream res.audio.decoded, "rocket.wav"
  class Audio
    ##
    # The formats {#create_speech} can return for a Realtime model
    SPEECH_FORMATS = %w[wav pcm].freeze

    ##
    # The instructions that make a Realtime model read the input aloud
    SPEECH_INSTRUCTIONS = "Read the user's text aloud without adding commentary."

    ##
    # Returns a new Audio object
    # @param llm [LLM::Provider]
    # @return [LLM::OpenAI::Responses]
    def initialize(llm)
      @llm = llm
    end

    ##
    # Create an audio track.
    #
    # A Realtime model (any model whose name contains "realtime", such
    # as the default) speaks over the Realtime API and returns "wav" or
    # "pcm": OpenAI shuts down `tts-1`, `tts-1-hd` and `gpt-4o-mini-tts`
    # on 2027-01-06, and their replacement, `gpt-realtime-2.1-mini`, is
    # not served by `/v1/audio/speech`. Any other model is sent to
    # `/v1/audio/speech` as before, with "mp3" as its default format.
    # @example
    #   llm = LLM.openai(key: ENV["KEY"])
    #   res = llm.audio.create_speech(input: "A dog on a rocket to the moon")
    #   IO.copy_stream res.audio.decoded, "rocket.wav"
    # @see https://developers.openai.com/api/docs/guides/realtime-websocket OpenAI docs (Realtime API)
    # @see https://platform.openai.com/docs/api-reference/audio/createSpeech OpenAI docs (/v1/audio/speech)
    # @param [String] input The text input
    # @param [String] voice The voice to use
    # @param [String] model The model to use
    # @param [String, nil] response_format The response format
    #  ("wav" or "pcm" for a Realtime model; "mp3" by default otherwise)
    # @param [Hash] params Other parameters: session parameters for a
    #  Realtime model, request parameters otherwise (see OpenAI docs)
    # @raise [ArgumentError] When a Realtime model is asked for another format
    # @raise (see LLM::Provider#request)
    # @return [LLM::Response]
    def create_speech(input:, voice: "alloy", model: "gpt-realtime-2.1-mini", response_format: nil, **params)
      return realtime_speech(input:, voice:, model:, response_format: response_format || "wav", params:) if model.to_s.include?("realtime")
      response_format ||= "mp3"
      req = LLM::Transport::Request.post(path("/audio/speech"), headers)
      req.body = LLM.json.dump({input:, voice:, model:, response_format:}.merge!(params))
      io = StringIO.new("".b)
      res, span, tracer, request_id = execute(request: req, operation: "request") { _1.read_body { |chunk| io << chunk } }
      content_type = res["content-type"].to_s.split(";").first
      content_type = content_type.empty? ? LLM::Mime[".#{response_format}"] : content_type
      data = "data:#{content_type};base64,#{[io.string].pack("m0")}"
      res.body = LLM::Object.from(audio: data)
      res = ResponseAdapter.adapt(LLM::Response.new(res), type: :audio)
      tracer.on_request_finish(operation: "request", model:, res:, span:, request_id:)
      res
    end

    ##
    # Create an audio transcription
    # @example
    #   llm = LLM.openai(key: ENV["KEY"])
    #   res = llm.audio.create_transcription(file: "/audio/rocket.mp3")
    #   res.text # => "A dog on a rocket to the moon"
    # @see https://platform.openai.com/docs/api-reference/audio/createTranscription OpenAI docs
    # @param [String, LLM::File] file The input audio
    # @param [String] model The model to use
    # @param [Hash] params Other parameters (see OpenAI docs)
    # @raise (see LLM::Provider#request)
    # @return [LLM::Response]
    def create_transcription(file:, model: "whisper-1", **params)
      multi = LLM::Multipart.new(params.merge!(file: LLM.File(file), model:))
      req = LLM::Transport::Request.post(path("/audio/transcriptions"), headers)
      req["content-type"] = multi.content_type
      transport.set_body_stream(req, multi.body)
      res, span, tracer, request_id = execute(request: req, operation: "request")
      res = LLM::Response.new(res)
      tracer.on_request_finish(operation: "request", model:, res:, span:, request_id:)
      res
    end

    ##
    # Create an audio translation (in English)
    # @example
    #   # Arabic => English
    #   llm = LLM.openai(key: ENV["KEY"])
    #   res = llm.audio.create_translation(file: "/audio/bismillah.mp3")
    #   res.text # => "In the name of Allah, the Beneficent, the Merciful."
    # @see https://platform.openai.com/docs/api-reference/audio/createTranslation OpenAI docs
    # @param [LLM::File] file The input audio
    # @param [String] model The model to use
    # @param [Hash] params Other parameters (see OpenAI docs)
    # @raise (see LLM::Provider#request)
    # @return [LLM::Response]
    def create_translation(file:, model: "whisper-1", **params)
      multi = LLM::Multipart.new(params.merge!(file: LLM.File(file), model:))
      req = LLM::Transport::Request.post(path("/audio/translations"), headers)
      req["content-type"] = multi.content_type
      transport.set_body_stream(req, multi.body)
      res, span, tracer, request_id = execute(request: req, operation: "request")
      res = LLM::Response.new(res)
      tracer.on_request_finish(operation: "request", model:, res:, span:, request_id:)
      res
    end

    private

    ##
    # Creates an audio track with a Realtime model over a WebSocket
    # @return [LLM::Response]
    def realtime_speech(input:, voice:, model:, response_format:, params:)
      raise ArgumentError, "response_format must be one of: #{SPEECH_FORMATS.join(", ")}" unless SPEECH_FORMATS.include?(response_format)
      tracer = self.tracer
      request_id = SecureRandom.uuid_v7
      span = tracer.on_request_start(operation: "request", model:, inputs: nil, request_id:)
      begin
        ws = LLM::Transport::WebSocket.new(host:, port:, ssl:, timeout: read_timeout, connect_timeout:)
        res = ws.open(path("/realtime?model=#{URI.encode_www_form_component(model)}"), headers)
        audio, error = speak(ws, input:, voice:, model:, params:) if res.success?
      rescue => ex
        tracer.on_request_error(ex:, span:, request_id:)
        raise
      end
      error_handler.new(tracer, span, res, request_id).raise_error! unless res.success?
      error_handler.new(tracer, span, res.tap { it.body = error }, request_id).raise_error! if error
      audio = wav(audio) if response_format == "wav"
      res.body = LLM::Object.from(audio: "data:#{LLM::Mime[".#{response_format}"]};base64,#{[audio].pack("m0")}")
      res = ResponseAdapter.adapt(LLM::Response.new(res), type: :audio)
      tracer.on_request_finish(operation: "request", model:, res:, span:, request_id:)
      res
    ensure
      ws&.close
    end

    ##
    # Runs one Realtime response that reads the input aloud
    # @return [Array(String, nil), Array(nil, Hash)]
    #  The PCM audio, or an error body (a Hash with an "error" key)
    #  for the error handler
    def speak(ws, input:, voice:, model:, params:)
      session = {
        type: "realtime", model:, output_modalities: ["audio"], instructions: SPEECH_INSTRUCTIONS,
        audio: {output: {format: {type: "audio/pcm", rate: 24_000}, voice:}}
      }.merge!(params)
      ws.write LLM.json.dump({type: "session.update", session:})
      ws.write LLM.json.dump({type: "conversation.item.create", item: {type: "message", role: "user", content: [{type: "input_text", text: input}]}})
      ws.write LLM.json.dump({type: "response.create"})
      audio = +"".b
      while (message = ws.read)
        event = LLM.json.load(message)
        case event["type"]
        when "response.output_audio.delta" then audio << event["delta"].unpack1("m0")
        when "error" then return [nil, event]
        when "response.done"
          response = event["response"] || {}
          return [audio, nil] if response["status"] == "completed"
          details = response["status_details"] || {}
          return [nil, {"error" => details["error"] || {"message" => "Realtime response #{response["status"]}: #{details["reason"]}"}}]
        end
      end
      [nil, {"error" => {"message" => "Realtime connection closed before the response was done"}}]
    end

    ##
    # Wraps 16-bit, 24 kHz, mono PCM in a WAV (RIFF) header
    # @param [String] pcm
    # @return [String]
    def wav(pcm)
      rate, channels, bits = 24_000, 1, 16
      header = ["RIFF", 36 + pcm.bytesize, "WAVE", "fmt ", 16, 1, channels, rate,
        rate * channels * bits / 8, channels * bits / 8, bits, "data", pcm.bytesize]
      header.pack("a4Va4a4VvvVVvva4V") + pcm
    end

    [:path, :headers, :execute, :transport, :tracer, :error_handler, :host, :port, :ssl, :read_timeout, :connect_timeout].each do |m|
      define_method(m) { |*args, **kwargs, &b| @llm.send(m, *args, **kwargs, &b) }
    end
  end
end
