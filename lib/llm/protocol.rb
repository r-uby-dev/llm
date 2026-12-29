# frozen_string_literal: true

##
# The {LLM::Protocol LLM::Protocol} namespace holds the protocols a
# provider can speak: chat completions, responses, and later messages.
#
# A protocol is built from a provider and owns the dialect: the request
# body, the roles, the response shape. A provider says which one it
# speaks by default with {LLM::Provider#default_protocol}, and a context
# or agent can ask for another with `protocol(:responses)`.
class LLM::Protocol
  ##
  # Generic utils
  require_relative "protocol/request_adapter"
  require_relative "protocol/response_adapter"

  ##
  # Protocols
  require_relative "protocol/completions"
  require_relative "protocol/google"
  require_relative "protocol/ollama"
  require_relative "protocol/responses"
end
