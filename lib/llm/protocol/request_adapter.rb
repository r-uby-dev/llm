# frozen_string_literal: true

class LLM::Protocol
  ##
  # @private
  module RequestAdapter
    private

    ##
    # @return [LLM::Provider]
    #  The provider messages are adapted for
    def llm
      @llm || self
    end

    ##
    # @param [Hash] params
    # @return [Hash]
    def adapt_schema(params)
      return {} unless params and params[:schema]
      schema = params.delete(:schema)
      schema = schema.respond_to?(:object) ? schema.object : schema
      {
        response_format: {
          type: "json_schema",
          json_schema: {name: "JSONSchema", schema: LLM::Schema::Utils.close(schema)}
        }
      }
    end

    ##
    # @param [LLM::Function, LLM::Tool, Hash] tool
    # @return [Hash]
    def adapt_tool(tool)
      if tool.respond_to?(:server?) and tool.server?
        {"type" => tool.name}
      elsif tool.respond_to?(:adapt)
        tool.adapt(self)
      else
        tool
      end
    end

    def adapt_tools(tools)
      if tools.nil? || tools.empty?
        {}
      else
        {tools: tools.map { adapt_tool(_1) }}
      end
    end
  end
end
