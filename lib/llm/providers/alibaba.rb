# frozen_string_literal: true


module LLM
  ##
  # The Alibaba class implements a provider for
  # [Alibaba Cloud Model Studio](https://www.alibabacloud.com/help/en/model-studio/models)
  # through its OpenAI-compatible API, including the Qwen3
  # family of models.
  #
  # The default host is the pay-as-you-go DashScope
  # international endpoint (`dashscope-intl.aliyuncs.com`). Configure
  # a different host either globally through the `DASHSCOPE_API_HOST`
  # environment variable, or per instance through
  # `LLM.alibaba(host: "token-plan.ap-southeast-1.maas.aliyuncs.com")`
  # (for example Alibaba's Token Plan).
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.alibaba(key: ENV["DASHSCOPE_API_KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  class Alibaba < Provider
    require_relative "alibaba/error_handler"

    HOST = "dashscope-intl.aliyuncs.com"
    BASE_PATH = "/compatible-mode/v1"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::Alibaba]
    def initialize(host: ENV.fetch("DASHSCOPE_API_HOST", HOST), base_path: BASE_PATH, **)
      super
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :alibaba
    end

    ##
    # @return [Class]
    #  Returns the class that handles unsuccessful responses
    def error_handler
      LLM::Alibaba::ErrorHandler
    end

    ##
    # @raise [NotImplementedError]
    def responses
      raise NotImplementedError
    end

    ##
    # Returns the default model for chat completions
    # @see https://www.alibabacloud.com/help/en/model-studio/models Qwen models
    # @return [String]
    def default_model
      "deepseek-v4-flash-0731"
    end

    ##
    # Returns the number of times a rate-limited
    # request is retried.
    #
    # Alibaba (token plan) will frequently issue
    # rate limits or time outs that it recovers from.
    # The higher retry count is to account for scenarios
    # where it takes longer than expected to recover.
    #
    # @see LLM::Provider#retry_budget
    # @return [Integer]
    def retry_budget
      8
    end

  end
end
