# frozen_string_literal: true

##
# The {LLM::Protocol::Ollama LLM::Protocol::Ollama} class is the
# chat protocol Ollama speaks.
#
# It is built from a provider, the same way {LLM::Protocol::Completions}
# is, and answers the same interface: {#create}, {#call}, {#default_params}
# and {#adapt_function}.
class LLM::Protocol::Ollama
  require_relative "ollama/request_adapter"
  require_relative "ollama/response_adapter"
  require_relative "ollama/stream_parser"

  include LLM::Protocol::Ollama::RequestAdapter

  ##
  # @return [LLM::Provider]
  #  The provider this protocol talks to
  attr_reader :llm

  ##
  # @param [LLM::Provider] llm
  # @return [LLM::Protocol::Ollama]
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
    params, stream, tools, role = normalize_params(params)
    req = build_request(prompt, params, role)
    res, span, tracer, request_id = llm.send(
      :execute, request: req, stream:, operation: "chat", model: params[:model]
    )
    res = LLM::Protocol::Ollama::ResponseAdapter.adapt(res)
      .extend(Module.new { define_method(:__tools__) { tools } })
    tracer.on_request_finish(operation: "chat", model: params[:model], res:, span:, request_id:)
    res
  end

  ##
  # @param [LLM::Function] fn
  # @return [Hash]
  #  The chat shape of a tool Ollama takes
  def adapt_function(fn)
    params = fn.params.to_h
    {
      type: "function", name: fn.name,
      function: {name: fn.name, description: fn.description, parameters: params}
    }.compact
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
    params = {role: :user, model: params.delete(:model) || llm.default_model, stream: true}.merge!(params)
    tools  = llm.send(:resolve_tools, params.delete(:tools))
    params = [params, {format: params[:schema]}, adapt_tools(tools)].inject({}, &:merge!).compact
    role, stream = params.delete(:role), LLM::Stream.try(params.delete(:stream))
    [params.merge!(stream: stream.enabled?), stream, tools, role]
  end

  ##
  # @param [Array<LLM::Message>, String] prompt
  # @param [Hash] params
  # @param [Symbol, String] role
  # @return [LLM::Transport::Request]
  def build_request(prompt, params, role)
    messages = llm.build_messages(prompt, params, role)
    body = LLM.json.dump({messages: [adapt(messages)].flatten}.merge!(params))
    req = LLM::Transport::Request.post("/api/chat", llm.send(:headers))
    llm.send(:transport).set_body_stream(req, StringIO.new(body))
    req
  end
end
