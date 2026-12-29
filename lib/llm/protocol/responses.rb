# frozen_string_literal: true

##
# The {LLM::Protocol::Responses LLM::Protocol::Responses} class provides
# an interface for [OpenAI's response API](https://platform.openai.com/docs/guides/conversation-state?api-mode=responses).
#
# @example example #1
#   #!/usr/bin/env ruby
#   require "llm"
#
#   llm = LLM.openai(key: ENV["KEY"])
#   res1 = llm.responses.create "Your task is to answer the user's questions", role: :developer
#   res2 = llm.responses.create "5 + 5 = X ?", role: :user, previous_response_id: res1.id
#   [res1, res2].each { llm.responses.delete(_1) }
class LLM::Protocol::Responses
  require_relative "responses/request_adapter"
  require_relative "responses/response_adapter"
  require_relative "responses/stream_parser"

  include RequestAdapter

  ##
  # @return [LLM::Provider]
  #  The provider this dialect talks to
  attr_reader :llm

  ##
  # Returns a new Responses object
  # @param [LLM::Provider] llm
  # @return [LLM::Protocol::Responses]
  def initialize(llm)
    @llm = llm
  end

  ##
  # @param [String, Symbol] effort
  # @return [Hash]
  #  The request parameters that ask for this effort
  def effort_params(effort)
    {reasoning: {effort: effort.to_s}}
  end

  ##
  # Create a response
  # @see https://platform.openai.com/docs/api-reference/responses/create OpenAI docs
  # @param prompt (see LLM::Provider#complete)
  # @param params (see LLM::Provider#complete)
  # @raise (see LLM::Provider#request)
  # @raise [LLM::PromptError]
  #  When given an object a provider does not understand
  # @return [LLM::Response]
  def create(prompt, params = {})
    params = {}.merge!(params)
    params = {role: :user, model: params.delete(:model) || @llm.default_model}.merge!(params)
    role, stream = params.delete(:role), LLM::Stream.try(params.delete(:stream))
    tools  = resolve_tools(params.delete(:tools))
    params = [
      params.merge!(stream: stream.enabled?),
      adapt_schema(params),
      adapt_tools(tools)
    ].inject({}, &:merge!).compact
    req = LLM::Transport::Request.post(path("/responses"), headers)
    messages = @llm.build_messages(prompt, params, role, key: :input)
    @llm.tracer.set_request_metadata(user_input: extract_user_input(messages, fallback: prompt))
    ##
    # The input is derived from `prompt`/`messages` above; a
    # stale `:input` passed in params (eg by LLM::Context) must
    # not overwrite it in the request body.
    params.delete(:input)
    body = LLM.json.dump({input: [adapt(messages)].flatten}.merge!(params))
    transport.set_body_stream(req, StringIO.new(body))
    res, span, tracer, request_id = execute(request: req, stream:, stream_parser:, operation: "chat", model: params[:model])
    res = ResponseAdapter.adapt(res)
      .extend(Module.new { define_method(:__tools__) { tools } })
    tracer.on_request_finish(operation: "chat", model: params[:model], res:, span:, request_id:)
    res
  end

  ##
  # Get a response
  # @see https://platform.openai.com/docs/api-reference/responses/get OpenAI docs
  # @param [#id, #to_s] response Response ID
  # @raise (see LLM::Provider#request)
  # @return [LLM::Response]
  def get(response, **params)
    response_id = response.respond_to?(:id) ? response.id : response
    query = URI.encode_www_form(params)
    req = LLM::Transport::Request.get(path("/responses/#{response_id}?#{query}"), headers)
    res, span, tracer, request_id = execute(request: req, operation: "request")
    res = ResponseAdapter.adapt(res)
    tracer.on_request_finish(operation: "request", res:, span:, request_id:)
    res
  end

  ##
  # Deletes a response
  # @see https://platform.openai.com/docs/api-reference/responses/delete OpenAI docs
  # @param [#id, #to_s] response Response ID
  # @raise (see LLM::Provider#request)
  # @return [LLM::Object] Response body
  def delete(response)
    response_id = response.respond_to?(:id) ? response.id : response
    req = LLM::Transport::Request.delete(path("/responses/#{response_id}"), headers)
    res, span, tracer, request_id = execute(request: req, operation: "request")
    res = LLM::Response.new(res)
    tracer.on_request_finish(operation: "request", res:, span:, request_id:)
    res
  end

  ##
  # @param [LLM::Function] fn
  # @return [Hash]
  def adapt_function(fn)
    {
      type: "function", name: fn.name, description: fn.description,
      parameters: LLM::Schema::Utils.close(fn.params), strict: false
    }.compact
  end

  ##
  # @return [Hash]
  #  The parameters a context starts from when it talks
  #  through this protocol
  def default_params
    {store: false}
  end

  private

  [:path, :headers, :execute, :transport, :resolve_tools].each do |m|
    define_method(m) { |*args, **kwargs, &b| @llm.send(m, *args, **kwargs, &b) }
  end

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
    res_id = params[:store] == false ? nil : history.find(&:assistant?)&.response&.response_id
    input = res_id ? [] : history
    params = params.merge(input:)
    messages = context.send(:filter_messages, prompt, params, key: :input)
    new_messages = messages[input.size..]
    params = params.merge(previous_response_id: res_id, input:).compact
    [new_messages, params, create(messages, params)]
  end

  ##
  # @api private
  def adapt_schema(params)
    return {} unless params && params[:schema]
    schema = params.delete(:schema)
    schema = schema.respond_to?(:object) ? schema.object : schema
    schema = LLM::Schema::Utils.close(schema)
    name = "JSONSchema"
    {text: {format: {type: "json_schema", name:, schema:}}}
  end

  ##
  # @api private
  def stream_parser
    StreamParser
  end

  ##
  # @api private
  def extract_user_input(messages, fallback:)
    message = messages.reverse.find(&:user?) || messages.last
    value = message&.content || fallback
    String === value ? value : LLM.json.dump(value)
  end
end
