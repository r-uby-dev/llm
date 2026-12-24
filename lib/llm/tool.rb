# frozen_string_literal: true

##
# The {LLM::Tool LLM::Tool} class represents a local tool
# that can be called by an LLM. Under the hood, it is a wrapper
# around {LLM::Function LLM::Function} but allows the definition
# of a function (also known as a tool) as a class.
#
# @example Declarative form (preferred)
#   class ReadFile < LLM::Tool
#     name "read-file"
#     description "Read a file from disk"
#     parameter :path, String, "The filename or path"
#     required %i[path]
#
#     def call(path:)
#       {contents: File.read(path)}
#     end
#   end
#
# @example Block-form DSL (also supported)
#   class RunCommand < LLM::Tool
#     name "run-command"
#     description "Runs a shell command"
#     params do |schema|
#       schema.object(command: schema.string.required)
#     end
#
#     def call(command:)
#       {success: Kernel.system(command)}
#     end
#   end
#
# @see LLM::Agent Tools are attached to agents
# @see LLM::Function The function object that Tool wraps
class LLM::Tool
  ##
  # @api private
  UNDEFINED = ::Object.new.freeze
  private_constant :UNDEFINED

  require_relative "tool/filter"
  require_relative "tool/param"
  extend LLM::Tool::Param
  extend LLM::Function::Registry

  types = [
    :Leaf, :String, :Enum,
    :AllOf, :AnyOf, :OneOf,
    :Object, :Integer, :Number,
    :Array, :Boolean, :Null
  ]
  types.each do |constant|
    const_set constant, LLM::Schema.const_get(constant)
  end

  ##
  # @return [Array<Class<LLM::Tool>>]
  def self.subclasses
    super.reject { _1.abstract? || _1.dynamic? }.extend(Filter)
  end

  ##
  # Returns all BSD-related tools
  # @return [Array<Class<LLM::Tool::FreeBSD>>]
  def self.freebsd
    require_relative "tools/freebsd" unless defined?(LLM::Tool::FreeBSD)
    LLM::Tool::FreeBSD.subclasses.extend(Filter)
  end

  ##
  # Returns all git-related tools
  # @return [LLM::Tool<LLM::Tool::Git>]
  def self.git
    require_relative "tools/git" unless defined?(LLM::Tool::Git)
    LLM::Tool::Git.subclasses.extend(Filter)
  end

  ##
  # Returns all ruby-lang.org tools
  # @return [Array<Class<LLM::Tool::RubyLang>>]
  def self.rubylang
    require_relative "tools/ruby-lang" unless defined?(LLM::Tool::RubyLang)
    LLM::Tool::RubyLang.subclasses.extend(Filter)
  end

  ##
  # Returns all unix-related tools
  # @return [Array<Class<LLM::Tool::Unix>>]
  def self.unix
    require_relative "tools/unix" unless defined?(LLM::Tool::Unix)
    LLM::Tool::Unix.subclasses.extend(Filter)
  end

  ##
  # Returns (or sets) the tool name
  # @param [String, nil] name The tool name
  # @return [String]
  def self.name(name = nil)
    lock do
      name ? function.name(name) : function.name
    end
  end

  ##
  # Returns (or sets) the tool description
  # @param [String, nil] desc The tool description
  # @return [String]
  def self.description(desc = nil)
    lock do
      desc ? function.description(desc) : function.description
    end
  end

  ##
  # Returns (or sets) tool parameters
  # @param [Hash, nil] p
  #  Optional set of params to set
  # @yieldparam [LLM::Schema] schema
  #  The schema object to define parameters
  # @return [LLM::Schema]
  def self.params(p = nil, &)
    lock do
      function.tap { _1.params(p, &) }
    end
  end

  ##
  # @example
  #   class LLM::Tool::Git < LLM::Tool
  #     abstract!
  #   end
  # @return [void]
  def self.abstract!
    @abstract = true
  end

  ##
  # Returns true when the tool is abstract
  # @return [Boolean]
  def self.abstract?
    !!@abstract
  end

  ##
  # Builds a tool the provider runs, not the
  # runtime.
  #
  # A server tool has a name and nothing the
  # runtime can execute: the provider decides
  # what it does and answers it. It is
  # dynamic, so it is not part of the builtin
  # toolset.
  # @param [String, Symbol] name
  # @return [Class<LLM::Tool>]
  def self.server(name)
    Class.new(self).tap do |klass|
      klass.name(name)
      klass.server!
      klass.dynamic!
      unregister(klass)
      klass.class_eval <<~STR, __FILE__, 1
        def call(**)
          raise LLM::Error, "#{name.to_s.dump[1..-2]} is run by the provider"
        end
      STR
    end
  end

  ##
  # Marks a tool the provider runs rather
  # than the runtime.
  # @api private
  # @return [void]
  def self.server!
    @server = true
  end

  ##
  # @return [Boolean]
  def self.server?
    !!@server
  end

  ##
  # Marks a tool that is built at runtime,
  # for an MCP server, an A2A card or a name
  # a model invented. It is never part of the
  # builtin toolset.
  # @api private
  # @return [void]
  def self.dynamic!
    @dynamic = true
  end

  ##
  # @return [Boolean]
  def self.dynamic?
    !!@dynamic
  end

  ##
  # The characters a tool name may contain.
  #
  # A name arrives from a remote server, an
  # MCP tool list or an A2A agent card, so it
  # is data and never source. Letters and
  # digits are any script, not only ASCII: a
  # server names its tools in its own
  # language. A space is not one of them,
  # because a provider turns a tool name into
  # a function name, and that has no room
  # for one.
  # @api private
  NAME = /\A[\p{Alnum}\p{M}._-]+\z/

  ##
  # @api private
  # @param [Object] name
  # @param [Class<Exception>] error
  # @raise [Exception]
  #  When a tool cannot carry the name
  # @return [String]
  def self.restrict_name!(name, error)
    name = name.to_s
    raise error, "invalid tool name: #{name.inspect}" unless NAME.match?(name)
    name
  end
  private_class_method :restrict_name!

  ##
  # @param [LLM::MCP] mcp
  #  The MCP client that will execute the tool call
  # @param [Hash] tool
  #  A tool (as a raw Hash)
  # @return [Class<LLM::Tool>]
  #  Returns a subclass of LLM::Tool
  def self.mcp(mcp, tool)
    name   = restrict_name!(tool["name"], LLM::MCP::Error)
    klass  = Class.new(LLM::Tool)
    client = Ractor.make_shareable(mcp.to_h)
    klass.class_eval <<~STR, __FILE__, 1
      def self.inspect
        "<#{LLM::Utils.object_id(self)} name=#{name.dump[1..-2]} (mcp)>"
      end
      singleton_class.alias_method :to_s, :inspect

      def self.mcp?
        true
      end
    STR
    klass.instance_variable_set(:"@mcp", mcp)
    Ractor.make_shareable(klass)
    Ractor.make_shareable(tool)
    call = Ractor.shareable_proc do |**args|
      if Ractor.main?
        klass.instance_variable_get(:@mcp).call_tool(tool["name"], args)
      else
        LLM::MCP.new(**client).call_tool(tool["name"], args)
      end
    end
    tool_class = ractorize(klass, tool, call)
    unregister(tool_class)
    tool_class.dynamic!
    tool_class
  end

  ##
  # @param [LLM::A2A] a2a
  #  The A2A client that will execute the tool call
  # @param [LLM::A2A::Card::Skill] skill
  #  An A2A tool
  # @return [Class<LLM::Tool>]
  #  Returns a subclass of LLM::Tool
  def self.a2a(a2a, skill)
    name   = restrict_name!(skill.name.gsub(" ", "-"), LLM::A2A::Error)
    client = Ractor.make_shareable(a2a.to_h)
    klass  = Ractor.make_shareable(Class.new(LLM::Tool))
    klass.class_eval <<~STR, __FILE__, 1
      def self.inspect
        "<#{LLM::Utils.object_id(self)} name=#{name.dump[1..-2]} (a2a)>"
      end
      singleton_class.alias_method :to_s, :inspect

      def self.a2a?
        true
      end
    STR
    klass.instance_variable_set(:"@a2a", a2a)
    schema = LLM::Schema.new
    inputs = schema.object(input: schema.string.description("The input string").required).to_h
    tool = LLM.share!({
      "name" => name,
      "description" => skill.description,
      "inputSchema" => inputs
    })
    call = Ractor.shareable_proc do |**args|
      res = if Ractor.main?
        klass.instance_variable_get(:@a2a).send_message(args[:input])
      else
        LLM::A2A.new(**client).send_message(args[:input])
      end
      {task: res}
    end
    tool_class = ractorize(klass, tool, call)
    unregister(tool_class)
    tool_class.dynamic!
    tool_class
  end

  ##
  # Clear the registry
  # @return [void]
  def self.clear_registry!
    lock do
      @__registry.each_value { LLM::Function.unregister(_1.function) }
      super
    end
  end

  ##
  # Registers a tool and its function.
  # @param [LLM::Tool] tool
  # @api private
  def self.register(tool)
    super
    LLM::Function.register(tool.function)
  end

  ##
  # Unregister a tool from the registry
  # @param [LLM::Tool] tool
  # @api private
  def self.unregister(tool)
    lock do
      LLM::Function.unregister(tool.function)
      super
      tool
    end
  end

  ##
  # Registers the tool as a function when inherited
  # @param [Class] tool The subclass
  # @return [void]
  def self.inherited(tool)
    LLM.lock(:inherited) do
      tool.instance_eval { @__monitor ||= Monitor.new }
      tool.function.define(tool)
      LLM::Tool.register(tool) unless tool.mcp? || tool.a2a?
    end
  end

  ##
  # Assign multiple tool properties at once.
  # @example
  #   class Tool < LLM::Tool
  #     set name: "my-tool",
  #         description: "my tool does this and that",
  #         parameters: [
  #           [:name, String , "this and that"],
  #           [:age , Integer, "this and that"]
  #         ],
  #         required: %i[name],
  #         defaults: {age: 42}
  #   end
  # @param [Hash] properties
  # @return [void]
  def self.set(properties)
    properties.each do
      if _1.to_s == "parameters"
        _2.each { |attributes| parameter(*attributes) }
      elsif respond_to?(_1)
        public_send(_1, _2)
      else
        raise KeyError, "key not found: #{_1}"
      end
    end
  end

  ##
  # Returns all registered tool classes with definitions.
  # @return [Array<Class<LLM::Tool>>]
  def self.registry
    super.select(&:name).reject(&:abstract?).extend(Filter)
  end

  ##
  # @api private
  def self.function
    lock do
      @function ||= LLM::Function.new(nil)
    end
  end

  ##
  # Returns true if the tool is an MCP tool
  # @return [Boolean]
  def self.mcp?
    false
  end

  ##
  # Returns true if the tool is an A2A tool
  # @return [Boolean]
  def self.a2a?
    false
  end

  ##
  # @param [Class<LLM::Tool>] klass
  # @param [Hash] tool
  # @param [Proc] call
  # @return [Class<LLM::Tool>]
  # @api private
  def self.ractorize(klass, tool, call)
    body = Ractor.shareable_proc { define_method(:call, &call) }
    klass.name tool["name"]
    klass.description tool["description"]
    klass.params tool["inputSchema"] || {type: "object", properties: {}}
    klass.tap { it.class_eval(&body) }
  end
  private_class_method :ractorize

  ##
  # Returns a function bound to this tool instance.
  # @return [LLM::Function]
  def function
    @function ||= self.class.function.dup.tap { _1.define(self) }
  end

  ##
  # Returns true if the tool is an MCP tool
  # @return [Boolean]
  def mcp?
    self.class.mcp?
  end

  ##
  # Returns true when the provider runs the
  # tool.
  # @return [Boolean]
  def server?
    self.class.server?
  end

  ##
  # Returns true when the tool stands in for
  # a name the request did not carry.
  # @return [Boolean]
  def not_found?
    false
  end

  ##
  # Returns true if the tool is an A2A tool
  # @return [Boolean]
  def a2a?
    self.class.a2a?
  end

  ##
  # Called when an in-flight tool run is interrupted.
  # Tools can override this to implement cooperative cleanup.
  # @return [nil]
  def on_interrupt
  end

  ##
  # Called when an in-flight tool run is cancelled.
  # @return [nil]
  def on_cancel
    on_interrupt
  end
end
