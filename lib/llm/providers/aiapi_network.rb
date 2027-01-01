# frozen_string_literal: true

require_relative "openai" unless defined?(LLM::OpenAI)

module LLM
  ##
  # The AIAPINetwork class implements a provider for
  # [AI API](https://aiapi.network) through its OpenAI-compatible API.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.aiapi_network(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  class AIAPINetwork < Provider
    HOST = "api.aiapi.network"
    BASE_PATH = "/v1"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::AIAPINetwork]
    def initialize(host: HOST, base_path: BASE_PATH, **)
      super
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
      :aiapi_network
    end

    ##
    # @raise [NotImplementedError]
    def files
      raise NotImplementedError
    end

    ##
    # Returns the default model for chat completions
    # @see https://aiapi.network/models AI API models
    # @return [String]
    def default_model
      "deepseek-v4.1-flash"
    end
  end
end
