# frozen_string_literal: true

module LLM::Protocol::ResponseAdapter
  module File
    ##
    # @return [Boolean]
    def file?
      true
    end
  end
end
