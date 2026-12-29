# frozen_string_literal: true

class LLM::Console
  ##
  # The {LLM::Console::Node LLM::Console::Node} class
  # wraps a piece of text and optional curses
  # attributes.
  # @api private
  class Node
    extend Unicode

    ##
    # @return [String]
    attr_reader :text

    ##
    # @return [Integer, nil]
    attr_reader :attrs

    ##
    # @param [String] text
    # @param [Integer, nil] attrs
    # @return [LLM::Console::Node]
    def initialize(text, attrs = nil)
      @text = text.to_s
      @attrs = attrs
    end

    ##
    # Returns the display width of the text
    # @return [Integer]
    def size
      self.class.width(@text)
    end
    alias_method :length, :size

    ##
    # Hash-like lookup.
    # @param [Symbol] key
    # @return [String, Integer, nil]
    def [](key)
      case key
      when :text then @text
      when :attrs then @attrs
      end
    end
  end
end
