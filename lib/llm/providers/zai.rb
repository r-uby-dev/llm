# frozen_string_literal: true


module LLM
  ##
  # The ZAI class implements a provider for [zAI](https://docs.z.ai/guides/overview/quick-start).
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.zai(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm, stream: $stdout)
  #   ctx.talk "Hello"
  class ZAI < Provider
    ##
    # @param [String] host A regional host or the default ("api.z.ai")
    # @param key (see LLM::Provider#initialize)
    def initialize(host: "api.z.ai", base_path: "", **)
      super
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :zai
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
    # Returns the default model for chat completions
    # #see https://docs.z.ai/guides/llm/glm-4.5#glm-4-5-flash glm-4.5-flash
    # @return [String]
    def default_model
      "glm-4.5-flash"
    end

    private

    def completions_path
      "/api/paas/v4/chat/completions"
    end
  end
end
