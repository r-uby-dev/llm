# frozen_string_literal: true

##
# The {LLM::Protocol::Completions LLM::Protocol::Completions}
# class is the chat completions protocol, and it is the same
# object for every provider that speaks it.
#
# It owns the dialect: the request body, the roles, the
# response shape. It is built from a provider, so a caller
# does not have to know whose chat completions API it is
# talking to:
#
#   llm = LLM.openai(key: ENV["KEY"])
#   llm.completions.create("5 + 5 = X ?")
class LLM::Protocol::Completions
  require_relative "completions/request_adapter"
  require_relative "completions/response_adapter"
  require_relative "completions/schema"
  require_relative "completions/stream_parser"
  require_relative "completions/deepseek"
  require_relative "completions/mistral"

  include RequestAdapter

  ##
  # @return [LLM::Provider]
  #  The provider this protocol talks to
  attr_reader :llm

  ##
  # @param [LLM::Provider] llm
  # @return [LLM::Protocol::Completions]
  def initialize(llm)
    @llm = llm
  end

  ##
  # @param [LLM::Function] fn
  # @return [Hash]
  #  The chat completions shape of a tool
  def adapt_function(fn)
    params = LLM::Schema::Utils.close(fn.params)
    {
      type: "function",
      function: {name: fn.name, description: fn.description, parameters: params, strict: false}
    }.compact
  end

  ##
  # @param [String, Symbol] effort
  # @return [Hash]
  #  The request parameters that ask for this effort
  def effort_params(effort)
    {reasoning_effort: effort.to_s}
  end

  ##
  # Create a completion
  # @param prompt (see LLM::Provider#complete)
  # @param params (see LLM::Provider#complete)
  # @raise (see LLM::Provider#complete)
  # @return [LLM::Response]
  def create(prompt, params = {})
    params, stream, tools, role = normalize_params(params)
    req, messages = build_request(prompt, params, role)
    @llm.tracer.set_request_metadata(user_input: extract_user_input(messages, fallback: prompt))
    res, span, tracer, request_id = @llm.send(
      :execute, request: req, stream:, operation: "chat", model: params[:model]
    )
    res = ResponseAdapter.adapt(res).extend(Module.new { define_method(:__tools__) { tools } })
    tracer.on_request_finish(operation: "chat", model: params[:model], res:, span:, request_id:)
    res
  end

  ##
  # @return [Hash]
  #  The parameters a context starts from when it talks
  #  through this protocol
  def default_params
    {}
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
    params = {role: :user, model: params.delete(:model) || @llm.default_model}.merge!(params)
    tools = @llm.send(:resolve_tools, params.delete(:tools))
    params = [params, adapt_schema(params), adapt_tools(tools)].inject({}, &:merge!).compact
    role, stream = params.delete(:role), LLM::Stream.try(params.delete(:stream))
    if stream.enabled?
      params[:stream_options] = {include_usage: true}.merge!(params[:stream_options] || {})
    end
    [params.merge!(stream: stream.enabled?), stream, tools, role]
  end

  ##
  # @param [Array<LLM::Message>, String] prompt
  # @param [Hash] params
  # @param [Symbol, String] role
  # @return [Array]
  def build_request(prompt, params, role)
    messages = @llm.build_messages(prompt, params, role)
    messages = [*params.delete(:messages), *messages] if params[:messages]
    body = LLM.json.dump({messages: adapt(messages).flatten}.merge!(params))
    req = LLM::Transport::Request.post(@llm.send(:completions_path), @llm.send(:headers))
    @llm.send(:transport).set_body_stream(req, StringIO.new(body))
    [req, messages]
  end

  ##
  # @param [Array<LLM::Message>] messages
  # @param [Object] fallback
  # @return [String]
  def extract_user_input(messages, fallback:)
    message = messages.reverse.find(&:user?) || messages.last
    value = message&.content || fallback
    String === value ? value : LLM.json.dump(value)
  end
end
