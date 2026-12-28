# frozen_string_literal: true

class LLM::Protocol
  ##
  # @private
  module ResponseAdapter
    require_relative "response_adapter/enumerable"
    require_relative "response_adapter/file"
    require_relative "response_adapter/models"

    module_function

    ##
    # @param [LLM::Response, Net::HTTPResponse] res
    # @param [Symbol] type
    # @return [LLM::Response]
    def adapt(res, type:)
      response = (LLM::Response === res) ? res : LLM::Response.new(res)
      adapter = select(type)
      response.extend(adapter)
    end

    ##
    # @api private
    def select(type)
      case type
      when :enumerable then LLM::Protocol::ResponseAdapter::Enumerable
      when :file then LLM::Protocol::ResponseAdapter::File
      when :models then LLM::Protocol::ResponseAdapter::Models
      else
        raise ArgumentError, "Unknown response adapter type: #{type.inspect}"
      end
    end
  end
end
