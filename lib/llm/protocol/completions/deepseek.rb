# frozen_string_literal: true

class LLM::Protocol::Completions
  ##
  # DeepSeek speaks the chat completions protocol, with
  # a couple of differences: it echoes the reasoning
  # content back on a tool call message, and its models
  # read text and images only.
  module DeepSeek
    include Schema

    ##
    # @param [Array<LLM::Message>] messages
    # The messages to adapt
    # @return [Array<Hash>]
    def adapt(messages)
      messages.filter_map do |message|
        reject_unsupported_file!(message)
        payload = Completion.new(llm, message, self).adapt
        payload && deepseek_shape(payload, message)
      end
    end

    ##
    # DeepSeek takes a remote file as a file id
    # @param [LLM::Response] file
    # @return [Array<Hash>]
    def adapt_remote_file(file)
      if file.file?
        [{type: :file, file_id: file.id}]
      else
        prompt_error!(file)
      end
    end

    ##
    # @param [Object] content
    # @raise [LLM::PromptError]
    # @return [void]
    def prompt_error!(content)
      label = "DeepSeek API"
      if LLM::Object === content
        raise LLM::PromptError, "The given LLM::Object with kind '#{content.kind}' is not " \
                                "supported by the #{label}."
      else
        raise LLM::PromptError, "The given object (an instance of #{content.class}) " \
                                "is not supported by the #{label}."
      end
    end

    private

    ##
    # DeepSeek echoes the reasoning content back, and
    # takes an image url as a string
    # @param [Hash] payload
    # @param [LLM::Message] message
    # @return [Hash]
    def deepseek_shape(payload, message)
      return payload unless Hash === payload
      if message.reasoning_content
        payload = payload.merge(reasoning_content: message.reasoning_content)
      end
      if Array === payload[:content]
        payload = payload.merge(content: deepseek_content(payload[:content]))
      end
      payload
    end

    ##
    # @param [Array<Hash>] content
    # @return [Array<Hash>]
    def deepseek_content(content)
      content.map do |item|
        if Hash === item and
           item[:type].to_s == "image_url" and
           Hash === item[:image_url]
          item.merge(image_url: item[:image_url].merge(url: item[:image_url][:url].to_s))
        else
          item
        end
      end
    end

    ##
    # DeepSeek's models read text and images only
    # @param [LLM::Message] message
    # @raise [LLM::PromptError]
    # @return [void]
    def reject_unsupported_file!(message)
      content = message.content
      items = Array === content ? content : [content]
      items.each do |item|
        next unless LLM::Object === item and item.kind == :local_file
        file = item.value
        next if file.image?
        raise LLM::PromptError, "The given local file (an instance of #{file.class}) is not " \
                                "an image, and therefore not supported by the DeepSeek " \
                                "chat completions API"
      end
    end
  end
end
