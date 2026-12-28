# frozen_string_literal: true

class LLM::Protocol::Responses
  ##
  # @private
  module ResponseAdapter
    require_relative "response_adapter/responds"

    module_function

    ##
    # @param [LLM::Response, Net::HTTPResponse] res
    # @return [LLM::Response]
    def adapt(res)
      response = (LLM::Response === res) ? res : LLM::Response.new(res)
      response.extend(Responds)
    end
  end
end
