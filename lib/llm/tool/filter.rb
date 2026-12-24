# frozen_string_literal: true

class LLM::Tool
  ##
  # Selects a subset of tools by name.
  #
  # It is mixed into the array {LLM::Tool.subclasses}
  # and {LLM::Tool.registry} return, and into every
  # namespace below it - {LLM::Tool.unix},
  # {LLM::Tool.git} and the rest - so a toolset can
  # name the tools it wants instead of spelling out
  # their classes.
  #
  # A select returns an array that can be selected
  # again, so selects chain.
  #
  # @example Two tools out of everything
  #   LLM::Tool.subclasses.only("read-file", "edit-file")
  #
  # @example Everything except the unix tools
  #   LLM::Tool.subclasses.except(/^unix-/)
  #
  # @example The file tools, minus one
  #   LLM::Tool.subclasses.only(/-file/).except("write-file")
  module Filter
    ##
    # Returns the tools whose name matches.
    #
    # A name is a tool name, or a Regexp to match
    # against one. The tools come back in the order
    # they were defined, and a tool that matches more
    # than one name comes back once for each match.
    #
    # @example
    #   LLM::Tool.subclasses.only("read-file", /^edit-/)
    # @param [String, Symbol, Regexp] names
    #  One or more tool names, or patterns
    # @return [Array<Class<LLM::Tool>>]
    def only(*names)
      tools = []
      each do |tool|
        target = (Class === tool ? tool.name : tool.class.name).to_s
        names.each do |name|
          matched = target == name.to_s
          matched |= Regexp === name && target =~ name
          matched ? tools << tool : nil
        end
      end
      tools.extend(Filter)
    end

    ##
    # Returns the tools whose name does not match.
    #
    # A name is a tool name, or a Regexp to match
    # against one. The tools come back in the order
    # they were defined.
    #
    # @example
    #   LLM::Tool.subclasses.except("exec", /^unix-/)
    # @param [String, Symbol, Regexp] names
    #  One or more tool names, or patterns
    # @return [Array<Class<LLM::Tool>>]
    def except(*names)
      tools = []
      each do |tool|
        matched = false
        target = (Class === tool ? tool.name : tool.class.name).to_s
        names.each do |name|
          matched |= target == name.to_s
          matched |= Regexp === name && target =~ name
        end
        matched ? nil : tools << tool
      end
      tools.extend(Filter)
    end
  end
end
