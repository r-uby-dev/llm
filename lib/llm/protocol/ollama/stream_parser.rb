# frozen_string_literal: true

class LLM::Protocol::Ollama
  ##
  # @private
  class StreamParser
    ##
    # Returns the fully constructed response body
    # @return [Hash]
    attr_reader :body

    ##
    # @param [LLM::Stream] stream
    # @return [LLM::Protocol::Ollama::StreamParser]
    def initialize(stream)
      @body = {}
      @stream = stream
    end

    ##
    # @param [Hash] chunk
    # @return [LLM::OpenAI::Chunk]
    def parse!(chunk)
      tap { merge!(chunk) }
    end

    ##
    # Frees internal parser state used during
    # streaming.
    # @return [void]
    def free
    end

    private

    def merge!(chunk)
      chunk.each do |key, value|
        if key == "message"
          if @body[key]
            merge_message!(@body[key], value)
          else
            @body[key] = value
          end
          @stream.on_content(value["content"])
          emit_tools(value["tool_calls"])
        else
          @body[key] = value
        end
      end
    end

    def merge_message!(message, delta)
      message["content"] << delta["content"]
      if thinking = delta["thinking"]
        (message["thinking"] ||= +"") << thinking
      end
      if tool_calls = delta["tool_calls"]
        (message["tool_calls"] ||= []).concat(tool_calls)
      end
    end

    def emit_tools(tool_calls)
      tool_calls&.each do |tool|
        next unless function = tool["function"]
        @stream.on_tool_call(resolve_tool(function))
      end
    end

    def resolve_tool(function)
      registered = @stream.__find__(function["name"])
      (registered || LLM::Function.new(function["name"])).dup.tap do |fn|
        fn.id = function["id"]
        fn.arguments = function["arguments"]
        fn.tracer = @stream.extra[:tracer]
        fn.model = @stream.extra[:model]
        fn.intercept = @stream.extra[:intercept]
      end
    end
  end
end
