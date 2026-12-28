# frozen_string_literal: true


module LLM
  ##
  # The DeepSeek class implements a provider for
  # [DeepSeek](https://deepseek.com)
  # through its OpenAI-compatible API available via
  # their [web platform](https://platform.deepseek.com).
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.deepseek(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class DeepSeek < Provider
    require_relative "deepseek/response_adapter"
    require_relative "deepseek/files"

    ##
    # @param (see LLM::Provider#initialize)
    # @return [LLM::DeepSeek]
    def initialize(host: "api.deepseek.com", base_path: "/v1", port: 443, ssl: true, **)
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
      :deepseek
    end

    ##
    # Provides an interface to DeepSeek's files API
    # @see https://api-docs.deepseek.com/guides/files_api DeepSeek docs
    # @return [LLM::DeepSeek::Files]
    def files
      LLM::DeepSeek::Files.new(self)
    end

    ##
    # @return [LLM::Protocol::Completions]
    def completions
      @completions ||= LLM::Protocol::Completions.new(self).extend(LLM::Protocol::Completions::DeepSeek)
    end

    ##
    # Returns the default model for chat completions
    # @see https://api-docs.deepseek.com/quick_start/pricing deepseek-v4-flash
    # @return [String]
    def default_model
      "deepseek-flash"
    end

    ##
    # @note
    #  This method extends the default errors
    #  that are retried to include LLM::ServerError -
    #  a common error that DeepSeek returns when
    #  it is overloaded.
    # @return [Array<Exception>]
    def retry_errors
      super.concat [LLM::ServerError]
    end
  end
end
