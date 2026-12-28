# frozen_string_literal: true

module LLM
  ##
  # The Google class implements a provider for
  # [Gemini](https://ai.google.dev/). The Google provider
  # can accept multiple inputs (text, images, audio, and video).
  # The inputs can be provided inline via the prompt for files
  # under 20MB or via the Gemini Files API for files
  # that are over 20MB.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.google(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk ["Tell me about this photo", ctx.local_file("/images/photo.png")]
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class Google < Provider
    require_relative "google/error_handler"
    require_relative "google/response_adapter"
    require_relative "google/models"
    require_relative "google/files"


    HOST = "generativelanguage.googleapis.com"

    ##
    # @param key (see LLM::Provider#initialize)
    def initialize(**)
      super(host: HOST, **)
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :google
    end

    ##
    # @return [Symbol]
    #  Google talks the generateContent protocol
    def default_protocol
      :google
    end

    ##
    # @return [LLM::Protocol::Google]
    def google
      @google ||= LLM::Protocol::Google.new(self)
    end

    ##
    # @param prompt (see LLM::Provider#complete)
    # @param params (see LLM::Provider#complete)
    # @return [LLM::Response]
    def complete(prompt, params = {})
      google.create(prompt, params)
    end

    ##
    # Provides an interface to Gemini's file management API
    # @see https://ai.google.dev/gemini-api/docs/files Gemini docs
    # @return [LLM::Google::Files]
    def files
      LLM::Google::Files.new(self)
    end

    ##
    # Provides an interface to Gemini's models API
    # @see https://ai.google.dev/gemini-api/docs/models Gemini docs
    # @return [LLM::Google::Models]
    def models
      LLM::Google::Models.new(self)
    end

    ##
    # Returns the default model for chat completions
    # @see https://ai.google.dev/gemini-api/docs/models#gemini-31-flash-lite gemini-3.1-flash-lite
    # @return [String]
    def default_model
      "gemini-3.8-flash"
    end

    ##
    # @return [Symbol]
    #  Returns the providers user role
    def user_role
      :user
    end

    ##
    # @return [Symbol]
    #  Returns the providers system role
    def system_role
      :user
    end

    ##
    # @return [Symbol]
    # Returns the providers developer role
    def developer_role
      :user
    end

    ##
    # @return (see LLM::Provider#assistant_role)
    def assistant_role
      :model
    end

    ##
    # @return (see LLM::Provider#tool_role)
    def tool_role
      :user
    end

    ##
    # Returns the number of times a rate-limited
    # request is retried. Google's tier 1 plan will
    # frequently rate limit requests, hence the higher
    # default.
    #
    # @see LLM::Provider#retry_budget
    # @return [Integer]
    def retry_budget
      8
    end

    private

    def headers
      lock do
        (@headers || {})
        .merge(temporary_headers)
        .merge("Content-Type" => "application/json")
      end
    end

    def stream_parser
      LLM::Protocol::Google::StreamParser
    end

    def error_handler
      LLM::Google::ErrorHandler
    end

  end
end
