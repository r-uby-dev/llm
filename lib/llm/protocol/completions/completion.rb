# frozen_string_literal: true

class LLM::Protocol::Completions
  ##
  # @private
  class Completion
    include LLM::RequestAdapter::Role
    include LLM::RequestAdapter::Tool

    ##
    # @param [LLM::Provider] llm
    #  The provider the message is adapted for
    # @param [LLM::Message, Hash] message
    #  The message to format
    # @param [LLM::Protocol::Completions] dialect
    #  The dialect this message is adapted in. It is the protocol
    #  object a provider answers with - {LLM::Protocol::Completions}
    #  itself, or that object extended by a provider's dialect module
    #  ({LLM::Protocol::Completions::DeepSeek},
    #  {LLM::Protocol::Completions::Mistral}) - and it answers the
    #  few decisions that differ between them: {#adapt_return},
    #  {#adapt_local_file}, {#adapt_remote_file} and {#prompt_error!}
    def initialize(llm, message, dialect)
      @llm = llm
      @message = message
      @dialect = dialect
    end

    ##
    # Adapts the message for the OpenAI chat completions API
    # @return [Hash]
    def adapt
      catch(:abort) do
        if Hash === message
          {role: adapt_message_role(message), content: adapt_content(message[:content])}
        elsif message.tool_call?
          {role: adapt_message_role(message), content: nil, tool_calls: adapt_tool_calls}
        else
          adapt_message
        end
      end
    end

    private

    def adapt_message
      case content
      when Array
        adapt_array
      else
        {role: adapt_message_role(message), content: adapt_content(content)}
      end
    end

    def adapt_array
      if content.empty?
        nil
      elsif returns.any?
        returns.map { adapt_return(_1) }
      else
        {role: adapt_message_role(message), content: content.flat_map { adapt_content(_1) }}
      end
    end

    def adapt_content(content)
      case content
      when LLM::Object
        adapt_object(content)
      when String
        [{type: :text, text: content.to_s}]
      when LLM::Response
        adapt_remote_file(content)
      when LLM::Message
        adapt_content(content.content)
      when LLM::Function::Return
        throw(:abort, adapt_return(content))
      else
        prompt_error!(content)
      end
    end

    ##
    # @param [LLM::Function::Return] result
    # @return [Hash]
    def adapt_return(result)
      dialect.adapt_return(result)
    end

    def adapt_object(object)
      case object.kind
      when :image_url
        [{type: :image_url, image_url: {url: object.value}}]
      when :local_file
        adapt_local_file(object.value)
      when :remote_file
        adapt_remote_file(object.value)
      else
        prompt_error!(object)
      end
    end

    def adapt_local_file(file)
      dialect.adapt_local_file(file)
    end

    def adapt_remote_file(file)
      dialect.adapt_remote_file(file)
    end

    def prompt_error!(content)
      dialect.prompt_error!(content)
    end

    def message
      @message
    end

    def dialect
      @dialect
    end

    def content
      message.content
    end

    def returns
      content.grep(LLM::Function::Return)
    end
  end
end
