# frozen_string_literal: true

class LLM::Protocol::Responses
  ##
  # @private
  module RequestAdapter
    include LLM::Protocol::RequestAdapter

    require_relative "request_adapter/respond"

    ##
    # @param [Array<LLM::Message>] messages
    #  The messages to adapt
    # @return [Array<Hash>]
    def adapt(messages)
      messages.filter_map { Respond.new(llm, _1).adapt }
    end
  end
end
