# frozen_string_literal: true

class LLM::Google
  ##
  # @private
  module ResponseAdapter
    require_relative "response_adapter/file"
    require_relative "response_adapter/files"
    require_relative "response_adapter/models"

    module_function

    ##
    # @param [LLM::Response, Net::HTTPResponse] res
    # @param [Symbol] type
    # @return [LLM::Response]
    def adapt(res, type:)
      response = (LLM::Response === res) ? res : LLM::Response.new(res)
      response.extend(select(type))
    end

    ##
    # @api private
    def select(type)
      case type
      when :file then LLM::Google::ResponseAdapter::File
      when :files then LLM::Google::ResponseAdapter::Files
      when :models then LLM::Google::ResponseAdapter::Models
      else
        raise ArgumentError, "Unknown response adapter type: #{type.inspect}"
      end
    end
  end
end
