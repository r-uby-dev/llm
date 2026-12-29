# frozen_string_literal: true

##
# The {LLM::Protocol::Google LLM::Protocol::Google} class is the
# generateContent protocol, the dialect Google speaks.
#
# It is built from a provider, the same way {LLM::Protocol::Completions}
# is, and answers the same interface: {#create}, {#call}, {#default_params}
# and {#adapt_function}.
class LLM::Protocol::Google
  require_relative "google/request_adapter"
  require_relative "google/response_adapter"
  require_relative "google/stream_parser"
  require_relative "google/utils"

  include LLM::Protocol::Google::RequestAdapter
  extend LLM::Protocol::Google::Utils

  ##
  # @return [LLM::Provider]
  #  The provider this protocol talks to
  attr_reader :llm

  ##
  # @param [LLM::Provider] llm
  # @return [LLM::Protocol::Google]
  def initialize(llm)
    @llm = llm
  end

  ##
  # @return [Hash]
  #  The parameters a context starts from when it talks
  #  through this protocol
  def default_params
    {}
  end

  ##
  # @param [String, Symbol] effort
  # @return [Hash]
  #  The request parameters that ask for this effort - this
  #  protocol does not take one yet
  def effort_params(effort)
    {}
  end

  ##
  # Create a response
  # @param prompt (see LLM::Provider#complete)
  # @param params (see LLM::Provider#complete)
  # @raise (see LLM::Provider#complete)
  # @return [LLM::Response]
  def create(prompt, params = {})
    params, stream, tools, role, model = normalize_params(params)
    req = build_request(prompt, params, role, model, stream)
    res, span, tracer, request_id = llm.send(
      :execute, request: req, stream:, operation: "chat", model:
    )
    res = LLM::Protocol::Google::ResponseAdapter.adapt(res)
      .extend(Module.new { define_method(:__tools__) { tools } })
    tracer.on_request_finish(operation: "chat", model:, res:, span:, request_id:)
    res
  end

  ##
  # @param [LLM::Function] fn
  # @return [Hash]
  #  The generateContent shape of a tool
  def adapt_function(fn)
    {name: fn.name, description: fn.description, parameters: fn.params}.compact
  end

  private

  ##
  # Delivers a prompt to the provider and answers with the
  # messages that are new, the parameters that were sent, and
  # the response.
  # @param [Array<LLM::Message>, String] prompt
  # @param [Hash] params
  # @param [Array<LLM::Message>] history
  # @param [LLM::Context] context
  # @return [Array]
  def call(prompt, params, history, context)
    params = params.merge(messages: history)
    messages = context.send(:filter_messages, prompt, params)
    new_messages = messages[history.size..]
    [new_messages, params, create(messages, params)]
  end

  ##
  # @param [Hash] params
  # @return [Array]
  def normalize_params(params)
    except = %i[role model messages stream]
    params = {role: :user, model: params.delete(:model) || llm.default_model}.merge!(params)
    tools  = llm.send(:resolve_tools, params.delete(:tools))
    config = adapt_generation_config(params.except(*except))
    params = [params.except(:schema), config, adapt_tools(tools)].inject({}, &:merge!).compact
    role, model, stream = params.delete(:role),
                          params.delete(:model),
                          LLM::Stream.try(params.delete(:stream))
    [params, stream, tools, role, model]
  end

  ##
  # @param [Array<LLM::Message>, String] prompt
  # @param [Hash] params
  # @param [Symbol, String] role
  # @param [String] model
  # @param [LLM::Stream] stream
  # @return [LLM::Transport::Request]
  def build_request(prompt, params, role, model, stream)
    key = llm.send(:key)
    action = stream.enabled? ? "streamGenerateContent?key=#{key}&alt=sse" : "generateContent?key=#{key}"
    path = [ "/v1beta/models/#{model}", action ].join(":")
    req  = LLM::Transport::Request.post(path, llm.send(:headers))
    messages = llm.build_messages(prompt, params, role)
    body = LLM.json.dump({contents: adapt(messages)}.merge!(params))
    llm.send(:transport).set_body_stream(req, StringIO.new(body))
    req
  end
end
