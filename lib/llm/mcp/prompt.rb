# frozen_string_literal: true

class LLM::MCP
  ##
  # The {LLM::MCP::Prompt} class is the
  # answer to a `prompts/get` call.
  #
  # It keeps the result the server sent as it
  # is. A server chooses the roles a prompt
  # carries, and only the provider knows what
  # its own roles are called - Google spells
  # the assistant role `model` - so a prompt
  # is turned into messages where a provider
  # is in hand, through {LLM::Message.role}.
  class Prompt
    ##
    # @return [LLM::Object]
    #  The result of a `prompts/get` call
    attr_reader :res

    ##
    # @param [LLM::Object] res
    # @return [LLM::MCP::Prompt]
    def initialize(res)
      @res = res
    end

    ##
    # @return [String, nil]
    def description
      res["description"]
    end

    ##
    # @return [Array<Hash>]
    #  The messages the server sent, as data
    def messages
      [*res["messages"]].map do |message|
        {
          "role" => message["role"],
          "content" => adapt_content(message["content"]),
          "original_content" => message["content"]
        }
      end
    end

    ##
    # Builds the messages this prompt stands
    # for.
    #
    # Every role is pinned with
    # {LLM::Message.role}, so a server that
    # names a role of its own - `system`, or
    # anything else - cannot put its text in
    # the channel the operator's instructions
    # live in.
    # @param [LLM::Provider] llm
    # @return [Array<LLM::Message>]
    def to_messages(llm)
      messages.map do |message|
        LLM::Message.new(
          LLM::Message.role(llm, message["role"], llm.user_role),
          message["content"],
          {original_content: message["original_content"]}
        )
      end
    end

    private

    ##
    # @param [Object] content
    # @return [Object]
    def adapt_content(content)
      case content
      when String
        content
      when Hash
        content["type"] == "text" ? content["text"].to_s : LLM::Object.from(content)
      when Array
        content.map { adapt_content(_1) }
      else
        content
      end
    end
  end
end
