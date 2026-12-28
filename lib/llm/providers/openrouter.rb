# frozen_string_literal: true


module LLM
  ##
  # The OpenRouter class implements a provider for
  # [OpenRouter](https://openrouter.ai) through its OpenAI-compatible API.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.openrouter(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  class OpenRouter < Provider
    HOST = "openrouter.ai"
    BASE_PATH = "/api/v1"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::OpenRouter]
    def initialize(host: HOST, base_path: BASE_PATH, **)
      super
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :openrouter
    end

    ##
    # @raise [NotImplementedError]
    def files
      raise NotImplementedError
    end

    ##
    # Returns the default model for chat completions
    # @see https://openrouter.ai/docs/guides/routing/routers/auto-router OpenRouter Auto Router
    # @return [String]
    def default_model
      "openrouter/auto"
    end

  end
end
