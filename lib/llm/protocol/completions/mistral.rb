# frozen_string_literal: true

class LLM::Protocol::Completions
  ##
  # Mistral speaks the chat completions protocol, with a couple of
  # differences: a tool return carries the name of the tool, and it
  # spells its own errors.
  module Mistral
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

    ##
    # @param [LLM::Function::Return] result
    # @return [Hash]
    def adapt_return(result)
      {
        role: llm.tool_role.to_s,
        name: result.name,
        tool_call_id: result.id,
        content: LLM.json.dump(result.value)
      }
    end

    ##
    # @param [Object] content
    # @raise [LLM::PromptError]
    # @return [void]
    def prompt_error!(content)
      label = "Mistral chat completions API"
      if LLM::Object === content
        raise LLM::PromptError, "The given LLM::Object with kind '#{content.kind}' is not " \
                                "supported by the #{label}."
      else
        raise LLM::PromptError, "The given object (an instance of #{content.class}) " \
                                "is not supported by the #{label}."
      end
    end
  end
end
