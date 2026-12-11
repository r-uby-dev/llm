# frozen_string_literal: true

module LLM
  ##
  # {LLM::Context LLM::Context} is the low-level stateful execution
  # boundary in llm.rb. Most users should start with {LLM::Agent}, which
  # wraps Context and manages tool loops automatically. Use Context
  # directly when you need manual control over tool execution.
  #
  # It holds the evolving runtime state for an LLM workflow:
  # conversation history, tool calls and returns, schema and streaming
  # configuration, accumulated usage, and request ownership for
  # interruption.
  #
  # This is broader than prompt context alone. A context is the object
  # that lets one-off prompts, streaming turns, tool execution,
  # persistence, retries, and serialized long-lived workflows all run
  # through the same model.
  #
  # A context can drive the chat completions API that all providers
  # support or the Responses API on providers that expose it.
  #
  # @example
  #   #!/usr/bin/env ruby
  #   require "llm"
  #
  #   llm = LLM.deepseek(key: ENV["KEY"])
  #   ctx = LLM::Context.new(llm, stream: $stdout)
  #   ctx.talk "If a train goes 60 mph for 1.5 hours, how far does it travel?"
  #   ctx.messages.each { |m| puts "[#{m.role}] #{m.content}" }
  #
  # @see LLM::Agent The recommended high-level interface
  # @see LLM::Buffer Message history (ctx.messages)
  # @see LLM::Message Individual messages in the conversation
  # @see LLM::Response Response returned by each turn
  class Context
    require_relative "context/serializer"
    require_relative "context/deserializer"

    include Serializer
    include Deserializer

    ##
    # The longest one retry waits for a server-supplied delay, in
    # seconds. A Retry-After is untrusted input from the endpoint, so
    # it can shorten the library's own backoff but never stretch one
    # wait past this.
    # @return [Integer]
    MAX_RETRY_WAIT = 45

    ##
    # Returns the newest payload version this runtime can
    # restore, and the version it writes.
    #
    # A payload written by a newer runtime is refused, because
    # a field this runtime does not know about would be
    # dropped silently.
    # @return [Integer]
    def self.schema_version
      2
    end

    ##
    # Asserts that a payload can be restored by this runtime.
    #
    # A payload is readable when it carries a version no newer
    # than this runtime writes, so a payload from version 1 is
    # still readable. A payload written by a newer runtime is
    # refused, and one that carries no version at all is
    # refused too.
    # @param [Integer, nil] version
    #  The version a payload carries
    # @raise [LLM::Error]
    #  When the payload cannot be restored
    # @return [void]
    def self.validate_schema!(version:)
      return if version and version <= schema_version
      raise LLM::Error, "the payload was written by another version of " \
                        "llm.rb (schema_version #{version.inspect}, this " \
                        "runtime reads up to #{schema_version})"
    end

    ##
    # Returns the set of runtime parameters that
    # configure this context and must never be forwarded
    # to a provider request body.
    # @api private
    # @return [Array<Symbol>]
    def self.params
      %w[intercept intercept_options retry_budget concurrency filter filter_options compactor compactor_options record id]
    end

    ##
    # Returns the accumulated message history for this context
    # @return [LLM::Buffer<LLM::Message>]
    attr_reader :messages

    ##
    # Returns a provider
    # @return [LLM::Provider]
    attr_reader :llm

    ##
    # Returns the context mode
    # @return [Symbol]
    attr_reader :mode

    ##
    # Returns the ORM record this context is bound to, or nil.
    # @return [Object, nil]
    attr_reader :record

    ##
    # Returns a stable id for this context. It is generated once
    # on creation and restored with the runtime state on load - a
    # context bound to a record takes the record's id instead, when
    # that id is a UUIDv7 string - and it is always a UUIDv7 string.
    # @return [String]
    attr_reader :id

    ##
    # @param [LLM::Provider] llm
    #  A provider
    # @param [Hash] params
    #  The parameters to maintain throughout the conversation.
    #  Any parameter the provider supports can be included and
    #  not only those listed here.
    # @option params [Symbol] :mode
    #   Defaults to `:responses` for OpenAI, otherwise it defaults
    #   to `:completions`.
    # @option params [String] :model Defaults to the provider's default model
    # @option params [String] :id
    #   A stable id for the context. It must be a UUIDv7 string, and
    #   anything else raises {LLM::Error}. Defaults to the record's id
    #   when the context is bound to a record whose id is a UUIDv7, and
    #   to a generated UUIDv7 otherwise.
    # @option params [Class<LLM::Compactor>, nil] :compactor
    #   A compactor class to use for context compaction. Defaults to
    #   {LLM::Compactor::Null}.
    # @option params [Hash] :compactor_options
    #   Options passed to the compactor's `call` method. Defaults to `{}`.
    # @option params [Class<LLM::MessageFilter>, nil] :filter
    #   A filter class to use for message filtering. Defaults to
    #   {LLM::MessageFilter::Null}.
    # @option params [Hash] :filter_options
    #   Options passed to the filter's `call` method. Defaults to `{}`.
    # @option params [Class<LLM::Intercept>, nil] :intercept
    #   Defaults to {LLM::Intercept::Null LLM::Intercept::Null}.
    # @option params [Hash] :intercept_options
    #   Options passed to the intercept's `call` method. Defaults to `{}`.
    # @option params [Array<LLM::Function>, nil] :tools Defaults to nil
    def initialize(llm, params = {})
      params = {}.merge!(params)
      @llm = llm
      @record = params.delete(:record)
      @id = params.delete(:id) || makeid
      raise LLM::Error, "an id must be a UUIDv7 string" unless LLM::Utils.uuidv7?(@id)
      @mode = params.delete(:mode) || (llm.name == :openai ? :responses : :completions)
      tools = [*params.delete(:tools)]
      @params = {model: llm.default_model, schema: nil}.compact.merge!(params)
      @params[:tools] = tools unless tools.empty?
      @params[:store] ||= false if @mode == :responses
      @messages = LLM::Buffer.new(llm)
      extra = @params.slice(:model, :tools).merge!(ctx: self, tracer:)
      @params[:stream] = LLM::Stream.try(@params[:stream], extra:)
      @compactor = {
        klass: params.delete(:compactor) || LLM::Compactor::Null,
        options: params.delete(:compactor_options) || {}
      }
      @filter = {
        klass: params.delete(:filter) || LLM::MessageFilter::Null,
        options: params.delete(:filter_options) || {}
      }
      @intercept = {
        klass: params.delete(:intercept) || LLM::Intercept::Null,
        options: params.delete(:intercept_options) || {}
      }
      @retry_budget = params.delete(:retry_budget) || 0
    end

    ##
    # Returns the retry budget for rate-limited requests.
    # @return [Integer]
    def retry_budget
      @retry_budget
    end

    ##
    # Returns the default params for this context
    # @return [Hash]
    def params
      @params.dup
    end

    ##
    # Returns a context compactor
    # @return [LLM::Compactor]
    def compactor
      @compactor[:klass]
    end

    ##
    # Returns the options given to the context compactor
    # @return [Hash]
    def compactor_options
      @compactor[:options].dup
    end

    ##
    # Returns whether the context has been compacted and no later model
    # response has cleared that state.
    # @return [Boolean]
    # @api private
    attr_accessor :compacted
    alias_method :compacted?, :compacted

    ##
    # @see LLM::Intercept
    # @return [LLM::Intercept]
    def intercept
      klass = @intercept[:klass]
      intercept = Class === klass ? klass.new(llm) : klass
      intercept.tap do
        it.instance_variable_set(:@context, self)
        it.instance_variable_set(:@options, @intercept[:options])
      end
    end

    ##
    # Returns the options given to the context intercept
    # @return [Hash]
    def intercept_options
      @intercept[:options].dup
    end

    ##
    # Returns the configured filter class.
    #
    # Filters rewrite the most recent message before it is sent to the
    # provider.
    #
    # @return [Class<LLM::MessageFilter>]
    def filter
      @filter[:klass]
    end

    # Interact with the context via the chat completions API.
    # This method immediately sends a request to the LLM and returns the response.
    #
    # @param prompt (see LLM::Provider#complete)
    # @param params The params, including optional :role (defaults to :user), :stream, :tools, :schema etc.
    # @return [LLM::Response] Returns the LLM's response for this turn.
    # @example
    #   llm = LLM.openai(key: ENV["KEY"])
    #   ctx = LLM::Context.new(llm)
    #   res = ctx.talk("Hello, what is your name?")
    #   puts res.messages[0].content
    def talk(prompt, params = {})
      @owner = @llm.request_owner
      @compactor[:klass].new(self).call(**@compactor[:options])
      repair!(@messages, prompt)
      prompt, params, res = try { mode == :responses ? respond(prompt, params) : complete(prompt, params) }
      self.compacted = false
      if prompt.all?(&:tool_return?)
        @messages.concat prompt.map { LLM::Message.new(@llm.tool_role, _1.content, _1.extra) }
      else
        @messages.concat(prompt)
      end
      @messages.concat([res.choices[-1]].compact.map { pin_role(_1) })
      stream.on_step(self, res)
      res
    ensure
      @owner = nil
    end

    ##
    # Ask a question and return the content string directly.
    # Accepts `with:` for file attachments and a block for streaming,
    # the way {#talk} does.
    #
    # @param [String] prompt
    # @param [Hash] options
    # @option options [String, Array<String>, nil] :with
    #  File path(s) to attach
    # @option options [#<<, LLM::Stream, nil] :stream
    #  A stream target
    # @yield [String] content chunks when streaming
    # @return [LLM::Response]
    def ask(prompt, options = {}, &block)
      options = {with: nil, stream: nil}.merge!(options || {})
      with, stream = options.values_at(:with, :stream)
      prompt = with ? [prompt, [*with].map { local_file(_1) }] : prompt
      target = if block
        blk = block.dup
        blk.singleton_class.alias_method(:<<, :call)
        blk
      else
        stream
      end
      target ? talk(prompt, stream: target) : talk(prompt)
    end

    ##
    # @return [String]
    def inspect
      "#<#{LLM::Utils.object_id(self)} " \
      "@llm=#{@llm.class}, @mode=#{@mode.inspect}, @params=#{@params.inspect}, " \
      "@messages=#{@messages.inspect}>"
    end

    ##
    # Returns an array of functions that can be called
    # @return [Array<LLM::Function>]
    def pending_functions
      return_ids = returns.map(&:id)
      @messages
        .select(&:assistant?)
        .flat_map do |msg|
          fns = msg.functions.select { _1.pending? and !return_ids.include?(_1.id) }
          fns.each do |fn|
            fn.tracer = tracer
            fn.model  = msg.model
            fn.intercept  = intercept
          end
        end.extend(LLM::Function::Array)
    end

    ##
    # Returns whether there is pending tool work in this context.
    # This prefers queued streamed tool work when present, and otherwise
    # falls back to unresolved functions derived from the message history.
    # @return [Boolean]
    def pending_functions?
      pending = queue
      (pending && !pending.empty?) || pending_functions.any?
    end

    ##
    # Spawns a function through the context.
    #
    # @param [LLM::Function] function
    # @param [Symbol] strategy
    # @return [LLM::Function::Task]
    def spawn(function, strategy)
      function.task(strategy)
    end

    ##
    # Returns tool returns accumulated in this context
    # @return [Array<LLM::Function::Return>]
    def returns
      @messages
        .select(&:tool_return?)
        .flat_map do |msg|
          LLM::Function::Return === msg.content ?
            [msg.content] :
            [*msg.content].grep(LLM::Function::Return)
        end
    end

    ##
    # Waits for queued tool work to finish.
    #
    # This prefers queued streamed tool work when the configured stream
    # exposes a non-empty queue. Otherwise it falls back to waiting on
    # the context's pending functions directly.
    #
    # @param [Symbol, Array<Symbol>] strategy
    #  If the stream queue already has tool work, `wait` will drain it
    #  without using this argument.
    #  Otherwise, this controls how pending functions are resolved directly.
    #  Use `:sequential` for sequential execution without spawning.
    # @param [Array<LLM::Function>] except
    #  A list of functions to exclude from the wait
    # @return [Array<LLM::Function::Return>]
    def wait(strategy, except: [])
      if stream.queue.empty?
        ##
        # Every pending function is spawned as a task that checks its own
        # intercept (stamped on the function) before running. Blocked tasks
        # yield their intercept's return, so all pending calls still close.
        tools = except.empty? ? pending_functions : pending_functions - except
        @queue = tools.task(strategy)
        returns = @queue.wait
        emit_tool_returns(tools, returns)
        returns
      else
        @queue = stream.queue
        @queue.wait
      end
    rescue LLM::Interrupt
      ##
      # Once, not once per tool. A cancel reaches every tool that is
      # running, and the caller hears one exception, so the phase is
      # announced here - the frame every strategy's interrupt unwinds
      # through - and before the caller is given it.
      tracer.on_interrupt(scope: :tool)
      raise
    ensure
      @queue = nil
      @stream = nil
    end

    ##
    # Interrupt a turn: the request in flight, the tools that are
    # running, and - when it is neither of those - the caller the turn is
    # running under.
    #
    # This is inspired by Go's context cancellation model, and the three
    # are the whole of what a turn is doing. A request is closed at the
    # socket, which is `llm.interrupt!(owner)`: the transport keys its
    # live requests by the owner the request was made on, and answers
    # that it has nothing to close when there is no request registered
    # under it. A tool is a task, and every task that is running is
    # raised into. Between the two there is nothing: the loop is between
    # two requests, or waiting out a retry, or building the next one -
    # and until {LLM::Agent#run_loop} recorded the caller it is running
    # under, an interrupt there was a cancel that did nothing at all.
    #
    # The caller is the last resort rather than the first: the two precise
    # interrupts are what close a socket and stop a tool, and what is left
    # over is a turn that is running with nothing to point at. Ending that
    # is what the caller is asked to do - it answers `interrupt!`, announces
    # the phase to the tracer, and which of the thread, the fiber and the
    # scheduler it holds receives the raise is its own business. See
    # {LLM::Agent::Interrupt}.
    # @return [nil]
    def interrupt!
      llm.interrupt!(@owner)
      queue&.interrupt!
      pending_functions.each(&:interrupt!)
      @queue = nil
      @owner = nil
      @caller&.interrupt!
      nil
    end
    alias_method :cancel!, :interrupt!

    ##
    # Returns token usage accumulated in this context
    # @return [LLM::Usage]
    def token_usage
      @messages
        .select(&:assistant?)
        .map(&:token_usage)
        .compact
        .reduce(LLM::Usage.zero, :+)
    end
    alias_method :usage, :token_usage

    ##
    # @return [Integer, nil]
    #  Returns the live context size (in tokens) of the most
    #  recent assistant message.
    def context_used
      @messages
        .find(&:assistant?)
        &.token_usage
        &.total_tokens
    end

    ##
    # @return [Rational, nil]
    #  Returns the fraction of the context window currently used.
    #  For example: Rational(100, 10_000), or nil when unknown
    def context_usage
      return nil if @messages.size < 2
      used = context_used
      return nil if used.nil?
      total = context_window
      total.nil? || total <= 0 ? nil : Rational(used, total)
    rescue LLM::NoSuchModelError, LLM::NoSuchRegistryError
      nil
    end

    ##
    # Returns the model's context window.
    # The context window is the maximum amount of input and output
    # tokens a model can consider in a single request.
    # @note
    #  This method returns nil when the context window size
    #  is not known to the runtime
    # @return [Integer, nil]
    def context_window
      registry
        .limit(model:)
        .context
    rescue LLM::NoSuchModelError, LLM::NoSuchRegistryError
      nil
    end

    ##
    # Build a role-aware prompt for a single request.
    #
    # Prefer this method over {#build_prompt}. The older
    # method name is kept for backward compatibility.
    # @example
    #   prompt = ctx.prompt do
    #     system "Your task is to assist the user"
    #     user "Hello, can you assist me?"
    #   end
    #   ctx.talk(prompt)
    # @param [Proc] b
    #  A block that composes messages. If it takes one argument,
    #  it receives the prompt object. Otherwise it runs in prompt context.
    # @return [LLM::Prompt]
    def prompt(&b)
      LLM::Prompt.new(@llm, &b)
    end
    alias_method :build_prompt, :prompt

    ##
    # Recongize an object as a URL to an image
    # @param [String] url
    #  The URL
    # @return [LLM::Object]
    #  Returns a tagged object
    def image_url(url)
      LLM::Object.from(value: url, kind: :image_url)
    end

    ##
    # Recongize an object as a local file
    # @param [String] path
    #  The path
    # @return [LLM::Object]
    #  Returns a tagged object
    def local_file(path)
      LLM::Object.from(value: LLM.File(path), kind: :local_file)
    end

    ##
    # Reconginize an object as a remote file
    # @param [LLM::Response] res
    #  The response
    # @return [LLM::Object]
    #  Returns a tagged object
    def remote_file(res)
      LLM::Object.from(value: res, kind: :remote_file)
    end

    ##
    # @return [LLM::Tracer]
    #  Returns an LLM tracer
    def tracer
      @llm.tracer
    end

    ##
    # @param [LLM::Tracer, nil] other
    #  A tracer, or nil.
    # @return [void]
    def tracer=(other)
      @llm.tracer = other || LLM::Tracer::Null.new(@llm)
    end

    ##
    # @return [LLM::Stream, #<<, nil]
    #  Returns a stream object, or nil
    def stream
      @stream || @params[:stream]
    end

    ##
    # Returns the model a Context is actively using
    # @return [String]
    def model
      messages.find(&:assistant?)&.model || @params[:model] || @llm.default_model
    end

    ##
    # Returns the time this context was created, derived from the
    # timestamp embedded in its UUIDv7 id, or nil when it is not.
    # @return [Time, nil]
    def created_at
      @created_at ||= LLM::Utils.timestamp(@id)
    end

    ##
    # Returns the runtime state as a Hash.
    #
    # `context_used` and `context_window` are projections written for
    # queryability, so that saved state can be inspected at rest
    # without loading it. They are never read back; the runtime
    # always derives them from the messages and the registry.
    #
    # Version 2 saves tool calls in the abstract form only. A
    # version 1 payload carried the provider's wire form beside
    # it, and that field is dropped on the way in - an adapter
    # rebuilds its own blocks from the abstract form anyway.
    # @return [Hash]
    def to_h
      {
        schema_version: LLM::Context.schema_version,
        id: @id,
        model:,
        compacted:,
        context_used:,
        context_window:,
        token_usage: token_usage.to_h,
        messages: @messages.map { serialize_message(_1) }
      }
    end

    ##
    # @return [String]
    def to_json(...)
      LLM.json.dump(to_h, ...)
    end

    ##
    # Save the current context state
    # @example
    #  llm = LLM.openai(key: ENV["KEY"])
    #  ctx = LLM::Context.new(llm)
    #  ctx.talk "Hello"
    #  ctx.save(path: "context.json")
    # @raise [SystemCallError]
    #  Might raise a number of SystemCallError subclasses
    # @return [void]
    def serialize(path:)
      ::File.binwrite path, LLM.json.dump(to_h)
    end
    alias_method :save, :serialize

    ##
    # @return [LLM::Cost]
    #  Returns an _approximate_ cost for a given context
    #  based on both the provider, and model
    def cost
      LLM::Cost.from(self)
    end

    ##
    # @see LLM::Provider#registry
    # @return [LLM::Registry]
    def registry
      llm.registry
    end

    private

    ##
    # Returns the bound stream queue, if available.
    # @api private
    def queue
      [@queue, stream.queue].compact.first
    end

    ##
    # The id a context is born with.
    #
    # The record's id when the context is bound to a record and that id
    # is a UUIDv7, so that an agent and the row it came from answer the
    # same name - and a generated UUIDv7 otherwise, which is every
    # context with no record, every record whose id is an integer or a
    # slug, and every row that is not saved yet.
    #
    # The check is {LLM::Utils.uuidv7?}, which is what
    # {LLM::Utils.timestamp} reads a time out of as well - rather than a
    # second opinion about what a UUIDv7 looks like, an id this accepts
    # is an id `created_at` can answer for.
    # @api private
    # @return [Object]
    def makeid
      if record
        LLM::Utils.uuidv7?(record.id) ? record.id : SecureRandom.uuid_v7
      else
        SecureRandom.uuid_v7
      end
    end

    ##
    # Filters a prompt and params through the configured message filter.
    # @api private
    def filter_messages(prompt, params, key: :messages)
      filter = LLM::MessageFilter.multi(
        llm,
        *(LLM::MessageFilter::Multi === @filter[:klass] ?
                                      @filter[:klass].filters :
                                      @filter[:klass].new(self))
      )
      stream = params[:stream]
      stream.on_filter(filter)
      role = params[:role] || @llm.user_role
      messages = @llm.build_messages(prompt, params, role, key:)
      messages[-1] = filter.call(message: messages[-1], **@filter[:options])
      messages
    ensure
      stream.on_filter_finish(filter)
    end

    ##
    #
    # Runs a network call, retrying it when the request is rate limited
    # ({LLM::RateLimitError}) or times out (`Timeout::Error`, which covers
    # `Net::OpenTimeout` and `Net::ReadTimeout`), up to the retry budget.
    # Each retry notifies the stream and sleeps a growing interval
    # (2s, 4s, 6s, ...) when the server names no wait. A server-supplied
    # `retry_after` is honored only up to {MAX_RETRY_WAIT}. A 429 is
    # refused before any content streams, so retrying the same request
    # loses nothing. The bare `retry` below re-runs the method body
    # while `attempts ||= 0` keeps the count across attempts.
    #
    # The sleep is interruptible, which is the reason it needs nothing
    # else: a cancel that arrives here has no request in flight to close
    # and no tool to raise into, so it is the caller that is raised into -
    # and a thread or fiber that is sleeping receives it the way it would
    # receive it anywhere else. A turn cancelled between two attempts
    # does not make the next one.
    # @api private
    # @return [Object]
    def try
      attempts ||= 0
      yield
    rescue *llm.retry_errors => ex
      raise if attempts >= retry_budget
      attempts += 1
      stream.on_retry(ex, attempts)
      wait = (ex.respond_to?(:retry_after) && ex.retry_after) || 2.0 * attempts
      wait = wait.clamp(0, MAX_RETRY_WAIT)
      sleep(wait)
      retry
    end

    # Executes a turn through the Responses API.
    # @api private
    def respond(prompt, params)
      @llm.with(**headers) do
        history = @messages.to_a
        params = @params.merge(params).reject { self.class.params.include?(_1.to_s) }
        extra = params.slice(:model, :tools).merge!(ctx: self, tracer:, intercept:)
        params[:stream] = LLM::Stream.try(params[:stream], extra:)
        res_id = params[:store] == false ? nil : @messages.find(&:assistant?)&.response&.response_id
        input = res_id ? [] : history
        params[:input] = input
        messages = filter_messages(prompt, params, key: :input)
        @stream = params[:stream]
        new_messages = messages[input.size..]
        params = params.merge(previous_response_id: res_id, input:).compact
        [new_messages, params, @llm.responses.create(messages, params)]
      end
    end

    ##
    # Executes a turn through the chat completions API.
    # @api private
    def complete(prompt, params)
      @llm.with(**headers) do
        history = @messages.to_a
        params = params.merge(messages: history)
        params = @params.merge(params).reject { self.class.params.include?(_1.to_s) }
        extra = params.slice(:model, :tools).merge!(ctx: self, tracer:, intercept:)
        params[:stream] = LLM::Stream.try(params[:stream], extra:)
        messages = filter_messages(prompt, params)
        @stream = params[:stream]
        new_messages = messages[history.size..]
        [new_messages, params, @llm.complete(messages, params)]
      end
    end

    ##
    # Emits tool return callbacks for directly waited function work.
    # @api private
    def emit_tool_returns(tools, returns)
      returns.each_with_index { |result, index| stream.on_tool_return(tools[index], result) }
    end

    ##
    # Closes assistant tool-call messages that do not have matching tool
    # responses. This can happen when a turn is interrupted while a tool
    # call is streaming or waiting for user confirmation.
    # @param [Array<LLM::Message>] messages
    # @param [Object] prompt
    # @return [void]
    def repair!(messages, prompt)
      message = messages.last
      return unless message&.tool_call?
      returns = [self.returns, prompt].flatten.grep(LLM::Function::Return)
      cancelled = []
      [*message.extra.tool_calls].each do |tool|
        next if returns.any? { _1.id == tool[:id] }
        attrs = {cancelled: true, reason: "function call cancelled"}
        cancelled << LLM::Function::Return.new(tool[:id], tool[:name], attrs)
      end
      messages << LLM::Message.new(@llm.tool_role, cancelled) unless cancelled.empty?
    end

    ##
    # @return [Hash]
    def headers
      if @llm.name == :openrouter
        {"x-session-id" => @id}
      else
        {}
      end
    end

    ##
    # Pins the role of a message the endpoint answered with.
    #
    # A response is the model's turn, so it is an assistant message
    # whatever role the wire claims: an endpoint that answers with
    # the tool role would otherwise store a tool message with no
    # tool_call_id and no preceding assistant tool_calls, a shape no
    # provider accepts - and the message lives in the history, so
    # every later turn replays it and the conversation is bricked
    # from the next turn on, even after save and restore. The one
    # exception is a message that answers a tool call this context
    # is still waiting for, which keeps the tool role.
    # @api private
    # @param [LLM::Message] message
    # @return [LLM::Message]
    def pin_role(message)
      role = LLM::Message.role(@llm, message.role)
      if role == @llm.tool_role.to_s && !answers_outstanding_tool_call?(message, @messages)
        role = @llm.assistant_role.to_s
      end
      LLM::Message.new(role, message.content, message.extra)
    end

    ##
    # Whether a tool-role message answers a tool call the given
    # history is still waiting for.
    #
    # A message answers a call only when it names the call - by a
    # tool_call_id in its extra, or by the id of the tool return it
    # carries - and that call is still outstanding: asked for by
    # an assistant message in the history and not yet answered by
    # a tool message after it.
    # @param [LLM::Message] message
    # @param [Array<LLM::Message>] prior_messages
    # @return [Boolean]
    def answers_outstanding_tool_call?(message, prior_messages)
      id = tool_call_id(message)
      !id.nil? && outstanding_tool_calls(prior_messages).include?(id)
    end

    ##
    # Whether a stored tool-role message earns the role back on
    # restore. It must name the call it answers, and the history
    # restored before it must not show that call as already
    # answered. A call the history never recorded is not proof
    # against it: some providers (Gemini) do not record tool
    # calls on the assistant message, so a saved conversation
    # can hold a genuine tool return whose call appears nowhere
    # in the history - demoting it would corrupt the abstract
    # roles the conversation was saved with. A stored message
    # that names no call at all (plain text claiming the tool
    # role) never earns it.
    # @param [LLM::Message] message
    # @param [Array<LLM::Message>] prior_messages
    # @return [Boolean]
    def restores_as_tool?(message, prior_messages)
      id = tool_call_id(message)
      return false if id.nil?
      return true if outstanding_tool_calls(prior_messages).include?(id)
      recorded = prior_messages.flat_map do |prior|
        prior.tool_call? ? [*prior.extra.tool_calls].map { it[:id] || it["id"] } : []
      end
      !recorded.include?(id)
    end

    ##
    # The id of the tool call a message answers, if it names one.
    # @param [LLM::Message] message
    # @return [String, nil]
    def tool_call_id(message)
      message.extra[:tool_call_id] || message.extra["tool_call_id"] ||
        message.returns.map(&:id).first
    end

    ##
    # The ids of the tool calls the given history is still waiting
    # for: asked for by an assistant message and not yet answered
    # by a tool message after it.
    # @param [Array<LLM::Message>] messages
    # @return [Array<String>]
    def outstanding_tool_calls(messages)
      pending = []
      messages.each do |message|
        if message.tool_call?
          [*message.extra.tool_calls].each { pending << (it[:id] || it["id"]) }
        elsif message.role == @llm.tool_role.to_s
          pending -= message.returns.map(&:id)
          pending.delete(tool_call_id(message))
        end
      end
      pending.compact
    end
  end
end
