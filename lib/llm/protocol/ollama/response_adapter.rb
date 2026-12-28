# frozen_string_literal: true

class LLM::Protocol::Ollama
  ##
  # @private
  module ResponseAdapter
    require_relative "response_adapter/completion"

    module_function

    ##
    # @param [LLM::Response, Net::HTTPResponse] res
    # @return [LLM::Response]
    def adapt(res)
      response = (LLM::Response === res) ? res : LLM::Response.new(res)
      response.extend(LLM::Protocol::Ollama::ResponseAdapter::Completion)
    end
  end
end
