# frozen_string_literal: true


module LLM
  ##
  # The TrustedRouter class implements a provider for
  # [TrustedRouter](https://trustedrouter.com) through its OpenAI-compatible API.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.trustedrouter(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  class TrustedRouter < Provider
    HOST = "api.trustedrouter.com"
    BASE_PATH = "/v1"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::TrustedRouter]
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
      :trustedrouter
    end

    ##
    # @raise [NotImplementedError]
    def files
      raise NotImplementedError
    end

    ##
    # Returns the default model for chat completions
    # @see https://api.trustedrouter.com/v1/models TrustedRouter models
    # @return [String]
    def default_model
      "trustedrouter/auto"
    end

  end
end
