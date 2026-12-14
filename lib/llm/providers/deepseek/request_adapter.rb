# frozen_string_literal: true

class LLM::DeepSeek
  ##
  # @private
  module RequestAdapter
    require_relative "request_adapter/completion"
    require_relative "../openai/schema"
    include LLM::OpenAI::Schema

    ##
    # @param [Array<LLM::Message>] messages
    #  The messages to adapt
    # @return [Array<Hash>]
    def adapt(messages, mode: nil)
      messages.filter_map do |message|
        Completion.new(self, message).adapt
      end
    end

    ##
    # @param [Array<LLM::Function>] tools
    # @return [Hash]
    def adapt_tools(tools)
      return {} if tools.nil? || tools.empty?
      {tools: tools.map do |tool|
        if tool.respond_to?(:server?) and tool.server?
          {"type" => tool.name}
        else
          tool.adapt(self)
        end
      end}
    end
  end
end
