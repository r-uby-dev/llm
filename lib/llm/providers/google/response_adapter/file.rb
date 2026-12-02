# frozen_string_literal: true

module LLM::Google::ResponseAdapter
  module File
    ##
    # @return [String]
    def name
      respond_to?(:file) ? file.name : body.name
    end
    alias_method :id, :name

    ##
    # @return [String]
    def display_name
      respond_to?(:file) ? file.displayName : body.displayName
    end

    ##
    # @return [String]
    def mime_type
      respond_to?(:file) ? file.mimeType : body.mimeType
    end

    ##
    # @return [String]
    def uri
      respond_to?(:file) ? file.uri : body.uri
    end

    ##
    # @return [Boolean]
    def file?
      true
    end
  end
end
