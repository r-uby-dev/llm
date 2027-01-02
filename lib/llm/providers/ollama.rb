# frozen_string_literal: true

module LLM
  ##
  # The Ollama class implements a provider for [Ollama](https://ollama.ai/) &ndash;
  # and the provider supports a wide range of models. It is straight forward
  # to run on your own hardware, and there are a number of multi-modal models
  # that can process both images and text.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.ollama(key: nil)
  #   ctx = LLM::Context.new(llm, model: "llava")
  #   ctx.talk ["Tell me about this image", ctx.local_file("/images/photo.png")]
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class Ollama < Provider
    require_relative "ollama/error_handler"
    require_relative "ollama/response_adapter"
    require_relative "ollama/models"

    HOST = "localhost"

    ##
    # @param [Integer, nil] context_window
    #  The context window the ollama server
    #  was started with (`num_ctx`).
    #  Optional but recommended. Defaults to
    #  nil.
    # @param (see LLM::Provider#initialize)
    # @return [LLM::Ollama]
    def initialize(context_window: nil, **)
      @context_window = context_window
      super(host: HOST, port: 11434, ssl: false, **)
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :ollama
    end

    ##
    # @return [Symbol]
    #  Ollama talks its own chat protocol
    def default_protocol
      :ollama
    end

    ##
    # @return [LLM::Protocol::Ollama]
    def ollama
      @ollama ||= LLM::Protocol::Ollama.new(self)
    end

    ##
    # @param prompt (see LLM::Provider#complete)
    # @param params (see LLM::Provider#complete)
    # @return [LLM::Response]
    def complete(prompt, params = {})
      ollama.create(prompt, params)
    end

    ##
    # Provides an interface to Ollama's models API
    # @see https://github.com/ollama/ollama/blob/main/docs/api.md#list-local-models Ollama docs
    # @return [LLM::Ollama::Models]
    def models
      LLM::Ollama::Models.new(self)
    end

    ##
    # @return (see LLM::Provider#assistant_role)
    def assistant_role
      "assistant"
    end

    ##
    # Returns the default model for chat completions
    # @see https://ollama.com/library/qwen3 qwen3
    # @return [String]
    def default_model
      "qwen3:latest"
    end

    private

    def headers
      lock do
        (@headers || {})
        .merge(temporary_headers)
        .merge(
          "Content-Type" => "application/json",
          "Authorization" => "Bearer #{@key}"
        )
      end
    end

    def stream_parser
      LLM::Protocol::Ollama::StreamParser
    end

    def error_handler
      LLM::Ollama::ErrorHandler
    end

  end
end
