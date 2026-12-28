# frozen_string_literal: true


module LLM
  ##
  # The DeepInfra class implements a provider for
  # [DeepInfra](https://deepinfra.com)
  # through its OpenAI-compatible API.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.deepinfra(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class DeepInfra < Provider
    HOST = "api.deepinfra.com"
    BASE_PATH = "/v1/openai"
    require_relative "deepinfra/response_adapter"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::DeepInfra]
    def initialize(host: HOST, base_path: BASE_PATH, **)
      super
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :deepinfra
    end

    ##
    # @raise [NotImplementedError]
    def responses
      raise NotImplementedError
    end

    ##
    # @raise [NotImplementedError]
    def files
      raise NotImplementedError
    end

    ##
    # Returns the default model for chat completions
    # @see https://deepinfra.com/models/zai-org/GLM-5.2 zai-org/GLM-5.2
    # @return [String]
    def default_model
      "zai-org/GLM-5.2"
    end

  end
end
