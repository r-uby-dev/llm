# frozen_string_literal: true

class LLM::Context
  ##
  # The {LLM::Context::Validator LLM::Context::Validator} module
  # holds the checks a context makes before it talks to a provider,
  # and before it restores a payload: the payload has to be one this
  # runtime can read, and the effort has to be one the model takes.
  module Validator
    ##
    # @param [Class<LLM::Context>] context
    # @return [void]
    def self.included(context)
      context.extend(ClassMethods)
      context.include(InstanceMethods)
    end
  end

  ##
  # @api private
  module Validator::ClassMethods
    ##
    # Asserts that a payload can be restored by this runtime.
    #
    # A payload is readable when it carries a version no newer
    # than this runtime writes, so a payload from version 1 is
    # still readable. A payload written by a newer runtime is
    # refused, and one that carries no version at all is
    # refused too.
    #
    # @param [Integer, nil] version
    #  The version a payload carries
    # @raise [LLM::Error]
    #  When the payload cannot be restored
    # @return [void]
    def validate_schema!(version:)
      return if version and version <= schema_version
      raise LLM::Error, "the payload was written by another version of "   \
                        "llm.rb (schema_version #{version.inspect}, this " \
                        "runtime reads up to #{schema_version})"
    end
  end

  ##
  # @api private
  module Validator::InstanceMethods
    private

    ##
    # @api private
    # @param [Hash] params
    # @raise [LLM::Error]
    #  When the model does not reason, or the effort is not one
    #  the registry says the model takes
    # @return [void]
    def validate_effort!(params)
      effort, model = params[:effort], find_model(params[:model])
      if effort.nil? or model.nil?
        # do nothing
      elsif not model.reasoning?
        raise LLM::Error, "#{params[:model]} is not a reasoning model"
      else
        values = model.reasoning_options
        valid_effort = values.include?(effort.to_s)
        valid_effort ? nil : raise(LLM::Error, "effort must be one of: #{values.join(', ')}")
      end
    end

    ##
    # @api private
    def find_model(model)
      registry.models.find { _1.id == model.to_s }
    rescue LLM::NoSuchRegistryError
      nil
    end
  end
end
