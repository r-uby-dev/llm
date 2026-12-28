# frozen_string_literal: true


module LLM
  ##
  # The Mistral class implements a provider for
  # [Mistral](https://mistral.ai) through its
  # OpenAI-compatible API.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.mistral(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm)
  #   ctx.talk "Hello"
  #   ctx.messages.select(&:assistant?).each { print "[#{_1.role}]", _1.content, "\n" }
  class Mistral < Provider

    ##
    # @return [LLM::Protocol::Completions]
    def completions
      @completions ||= LLM::Protocol::Completions.new(self).extend(LLM::Protocol::Completions::Mistral)
    end

    HOST = "api.mistral.ai"
    BASE_PATH = "/v1/"

    ##
    # @param key (see LLM::Provider#initialize)
    # @param host (see LLM::Provider#initialize)
    # @param base_path (see LLM::Provider#initialize)
    # @return [LLM::Mistral]
    def initialize(host: HOST, base_path: BASE_PATH, **)
      super
    end

    ##
    # @return [Symbol]
    #  Returns the provider's name
    def name
      :mistral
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
    # @return [String]
    def default_model
      "mistral-large-latest"
    end

    ##
    # @param [LLM::Function] fn
    # @return [Hash]
    def adapt_function(fn)
      params = fn.params.to_h
      {
        type: "function",
        function: {name: fn.name, description: fn.description, parameters: params}
      }.compact
    end

    private

    ##
    # @api private
    def headers
      lock do
        (@headers || {})
        .merge(temporary_headers)
        .merge(
          "Authorization" => "Bearer #{@key}",
          "Content-Type" => "application/json"
        )
      end
    end

    ##
    # @api private
    def parse_document(image_url, document_url)
      if image_url
        {type: "image_url", image_url:}
      elsif document_url
        {type: "document_url", document_url:}
      end
    end

  end
end
