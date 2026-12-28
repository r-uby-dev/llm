# frozen_string_literal: true

class LLM::Protocol::Completions
  ##
  # @private
  module RequestAdapter
    include LLM::Protocol::RequestAdapter

    require_relative "completion"

    ##
    # @param [Array<LLM::Message>] messages
    #  The messages to adapt
    # @return [Array<Hash>]
    def adapt(messages)
      messages.filter_map { Completion.new(llm, _1, self).adapt }
    end

    ##
    # @param [LLM::Function::Return] result
    # @return [Hash]
    def adapt_return(result)
      {role: llm.tool_role.to_s, tool_call_id: result.id, content: LLM.json.dump(result.value)}
    end

    ##
    # @param [LLM::File] file
    # @return [Array<Hash>]
    def adapt_local_file(file)
      if file.image?
        [{type: :image_url, image_url: {url: file.to_data_uri}}]
      else
        [{type: :file, file: {filename: file.basename, file_data: file.to_data_uri}}]
      end
    end

    ##
    # @param [LLM::Response] file
    # @return [Array<Hash>]
    def adapt_remote_file(file)
      if file.file?
        [{type: :file, file: {file_id: file.id}}]
      else
        prompt_error!(file)
      end
    end

    ##
    # @param [Object] content
    # @raise [LLM::PromptError]
    # @return [void]
    def prompt_error!(content)
      label = "OpenAI chat completions API"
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
