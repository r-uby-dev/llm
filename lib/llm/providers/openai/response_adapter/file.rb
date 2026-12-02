# frozen_string_literal: true

module LLM::OpenAI::ResponseAdapter
  module File
    ##
    # @return [Boolean]
    def file?
      true
    end
  end
end
