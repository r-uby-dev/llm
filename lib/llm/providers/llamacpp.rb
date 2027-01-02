# frozen_string_literal: true


module LLM
  ##
  # The LlamaCpp class implements a provider for
  # [llama.cpp](https://github.com/ggml-org/llama.cpp)
  # through the OpenAI-compatible API provided by the
  # llama-server binary. Similar to the ollama provider,
  # this provider supports a wide range of models and
  # is straightforward to run on your own hardware.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.llamacpp(key: nil)
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk ["Tell me about this photo", ctx.local_file("/images/photo.png")]
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class LlamaCpp < Provider
    ##
    # @param [Integer, nil] context_window
    #  The context window the llama-server
    #  was started with (`-c` / `--ctx-size`).
    #  Optional but recommended. Defaults to
    #  nil.
    # @param (see LLM::Provider#initialize)
    # @return [LLM::LlamaCpp]
    def initialize(
      host: "localhost",
      base_path: "/v1",
      port: 8013,
      ssl: false,
      context_window: nil,
      **
    )
      @context_window = context_window
      super(host:, base_path:, port:, ssl:, **)
    end

    ##
    # @return [LLM::OpenAI::Models]
    def models
      LLM::OpenAI::Models.new(self)
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :llamacpp
    end

    ##
    # @raise [NotImplementedError]
    def files
      raise NotImplementedError
    end

    ##
    # @raise [NotImplementedError]
    def responses
      raise NotImplementedError
    end

    ##
    # Returns nil.
    # Whatever model is served by llamacpp acts as the default.
    # @return [nil]
    def default_model
      nil
    end

  end
end
