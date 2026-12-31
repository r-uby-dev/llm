# frozen_string_literal: true

class LLM::Console
  ##
  # This class is designed to represent a markdown
  # string (typically from a model's response) as a
  # tree of objects where each object contains a piece
  # of text, and also optional style information for
  # that text (eg bold, underscore, ...)
  #
  # It is a small markdown implementation of our own -
  # enough for what a model writes - and it treats
  # HTML, smart quotes and typographic symbols as
  # literal text.
  class Markdown
    ##
    # @api private
    Node  = LLM::Console::Node

    ##
    # @api private
    Color = LLM::Console::Color
    private_constant :Node, :Color

    ##
    # @api private
    BOLD = Curses::A_BOLD | Color.white

    ##
    # @api private
    LINK = Curses::A_UNDERLINE | Color.green

    ##
    # @api private
    ENTITIES = {
      "amp" => "&", "lt" => "<", "gt" => ">",
      "quot" => "\"", "apos" => "'", "nbsp" => "\u00A0"
    }.freeze

    private_constant :BOLD, :LINK, :ENTITIES

    ##
    # @param [String, Array<String>] text
    # @param [Integer] width
    # @return [LLM::Console::Markdown]
    def initialize(text, width)
      @text = [*text].flatten.join("\n")
      @width = width
      @ast = nil
    end

    ##
    # @return [Array<Node>]
    def ast
      @ast ||= begin
        nodes = []
        blocks(nodes, @text.split("\n", -1))
        ##
        # The AST collects empty nodes towards the end
        # of the tree. If we don't pop them we end up
        # with an excessive amount of newlines between
        # turns.
        while nodes.last and
              nodes.last[:text].to_s.strip.empty?
          nodes.pop
        end
        nodes
      end
    end

    private

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @return [void]
    def blocks(nodes, lines)
      i = 0
      while i < lines.length
        line = lines[i]
        if line.strip.empty?
          i += 1
        elsif (fence = fence_at(line))
          i = code_block(nodes, lines, i, fence)
        elsif (text = header_at(line))
          header(nodes, text)
          i += 1
        elsif hr?(line)
          hr(nodes)
          i += 1
        elsif table_start?(lines, i)
          i = table(nodes, lines, i)
        elsif quote_at(line)
          i = blockquote(nodes, lines, i)
        elsif ul_at(line) or ol_at(line)
          i = list(nodes, lines, i)
        else
          i = paragraph(nodes, lines, i)
        end
      end
    end

    ##
    # @param [String] line
    # @return [String]
    # The line without up to three leading whitespace
    # characters
    def unindent(line)
      i = 0
      i += 1 while i < 3 and (line[i] == " " or line[i] == "\t")
      line[i..].to_s
    end

    ##
    # @param [String] line
    # @return [Hash, nil]
    # The fence marker and its language, when the line
    # opens a code block
    def fence_at(line)
      s = unindent(line)
      marker = s[0, 3]
      return nil unless marker == "```" or marker == "~~~"
      rest = s[3..].to_s.strip
      return nil if rest.match?(/[[:space:]]/)
      {fence: marker, lang: rest}
    end

    ##
    # @param [String] line
    # @return [String, nil]
    # The header text, when the line is a header
    def header_at(line)
      s = unindent(line)
      return nil unless s.start_with?("#")
      level = 0
      level += 1 while s[level] == "#"
      return nil if level > 6
      rest = s[level..].to_s
      return nil unless rest[0] == " " or rest[0] == "\t"
      text = rest.strip
      if text.end_with?("#")
        text = text.dup
        text.chop! while text.end_with?("#") or text.end_with?(" ", "\t")
        text = text.rstrip
      end
      text
    end

    ##
    # @param [String] line
    # @return [Boolean]
    def hr?(line)
      s = unindent(line).strip
      return false if s.length < 3
      mark = nil
      count = 0
      s.each_char do |char|
        if char == " " or char == "\t"
          next
        elsif mark.nil?
          mark = char
        elsif char != mark
          return false
        end
        count += 1 if char == mark
      end
      return false unless mark == "*" or mark == "-" or mark == "_"
      count >= 3
    end

    ##
    # @param [String] line
    # @return [String, nil]
    # The quoted text, without the `>` marker
    def quote_at(line)
      s = unindent(line)
      return nil unless s.start_with?(">")
      rest = s[1..].to_s
      return rest unless rest[0] == " " or rest[0] == "\t"
      rest[1..].to_s
    end

    ##
    # @param [String] line
    # @return [String, nil]
    # The item text, when the line is an unordered list
    # item
    def ul_at(line)
      s = unindent(line)
      return nil unless s[0] == "-" or s[0] == "*" or s[0] == "+"
      return nil unless s[1] == " " or s[1] == "\t"
      s[2..].to_s.lstrip
    end

    ##
    # @param [String] line
    # @return [String, nil]
    # The item text, when the line is an ordered list
    # item
    def ol_at(line)
      s = unindent(line)
      i = 0
      i += 1 while s[i] and s[i] >= "0" and s[i] <= "9"
      return nil if i.zero?
      return nil unless s[i] == "." or s[i] == ")"
      return nil unless s[i + 1] == " " or s[i + 1] == "\t"
      s[(i + 2)..].to_s.lstrip
    end

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @param [Integer] i
    # @param [Hash] fence
    # The fence marker, and the language the block
    # names
    # @return [Integer]
    def code_block(nodes, lines, i, fence)
      marker, lang = fence[:fence], fence[:lang].to_s
      body = []
      i += 1
      while i < lines.length and not lines[i].start_with?(marker)
        body << lines[i]
        i += 1
      end
      i += 1 if i < lines.length
      emit(nodes, "#{lang}\n", BOLD) unless lang.empty?
      emit(nodes, body.empty? ? "" : "#{body.join("\n")}\n", Color.green)
      emit(nodes, "\n\n")
      i
    end

    ##
    # @param [Array<Node>] nodes
    # @param [String] text
    # @return [void]
    def header(nodes, text)
      emit(nodes, "\n")
      nodes.concat(inline(text, BOLD))
      emit(nodes, "\n")
    end

    ##
    # @param [Array<Node>] nodes
    # @return [void]
    def hr(nodes)
      emit(nodes, "─" * @width)
      emit(nodes, "\n\n")
    end

    ##
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Boolean]
    def table_start?(lines, i)
      return false unless lines[i].to_s.include?("|")
      sep = lines[i + 1].to_s
      return false unless sep.include?("|") and sep.include?("--")
      sep.each_char.all? do |char|
        char == "|" or char == "-" or char == ":" or char == " " or char == "\t"
      end
    end

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Integer]
    def table(nodes, lines, i)
      rows = [split_row(lines[i]).map { inline(_1) }]
      i += 2
      while i < lines.length and not lines[i].strip.empty? and lines[i].include?("|")
        rows << split_row(lines[i]).map { inline(_1) }
        i += 1
      end
      ##
      # A row shorter than the header is missing cells
      # rather than wrong, and a row longer than it has
      # cells markdown ignores. Both are ordinary in what
      # a model writes, and neither should reach the width
      # arithmetic below as a nil.
      width = rows.first.size
      rows.each do |row|
        row.pop while row.size > width
        row << [] while row.size < width
      end
      widths = (0...width).map do |col|
        rows.map { |row| Node.width(row[col].map { _1[:text] }.join) }.max
      end
      rows.each do |row|
        emit(nodes, "| ")
        row.each_with_index do |chunks, col|
          chunks.each do |chunk|
            text = chunk[:text].to_s
            emit(nodes, text + (" " * (widths[col] - Node.width(text))), chunk[:attrs])
          end
          emit(nodes, " | ") unless col == row.size - 1
        end
        emit(nodes, " |")
        emit(nodes, "\n")
      end
      emit(nodes, "\n")
      i
    end

    ##
    # @param [String] line
    # @return [Array<String>]
    def split_row(line)
      line.strip.sub(/\A\|/, "").sub(/\|\z/, "").split("|", -1).map(&:strip)
    end

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Integer]
    def blockquote(nodes, lines, i)
      body = []
      while i < lines.length and (text = quote_at(lines[i]))
        body << text
        i += 1
      end
      emit(nodes, "> ")
      nodes.concat(inline(body.join("\n")))
      emit(nodes, "\n\n")
      i
    end

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Integer]
    def list(nodes, lines, i)
      while i < lines.length and (text = ul_at(lines[i]) || ol_at(lines[i]))
        nodes.concat(inline(text))
        emit(nodes, "\n\n")
        i += 1
      end
      i
    end

    ##
    # @param [Array<Node>] nodes
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Integer]
    def paragraph(nodes, lines, i)
      body = []
      while i < lines.length and not lines[i].strip.empty? and not block_start?(lines, i)
        body << lines[i]
        i += 1
      end
      nodes.concat(inline(body.join("\n")))
      emit(nodes, "\n\n")
      i
    end

    ##
    # @param [Array<String>] lines
    # @param [Integer] i
    # @return [Boolean]
    def block_start?(lines, i)
      line = lines[i]
      fence_at(line) || header_at(line) || hr?(line) ||
        quote_at(line) || ul_at(line) || ol_at(line) ||
        table_start?(lines, i)
    end

    ##
    # @param [Array<Node>] nodes
    # @param [String] text
    # @param [Integer, nil] attrs
    # @return [void]
    def emit(nodes, text, attrs = nil)
      nodes << Node.new(text.to_s, attrs)
    end

    ##
    # Turns text into nodes, applying inline styles
    # along the way.
    #
    # The text is walked as an array of characters so
    # that an index is constant time even when the text
    # is not ASCII.
    # @param [String] text
    # @param [Integer, nil] attrs
    # @return [Array<Node>]
    def inline(text, attrs = nil)
      chars = text.chars
      out = []
      buf = +""
      i = 0
      n = chars.length
      flush = lambda do
        unless buf.empty?
          out << Node.new(buf, attrs)
          buf = +""
        end
      end
      while i < n
        char = chars[i]
        if char == "\\" and i + 1 < n
          buf << chars[i + 1]
          i += 2
        elsif (char == "*" or char == "_") and chars[i + 1] == char
          close = find_close(chars, i + 2, char, 2, wordy: char == "_")
          if close
            flush.()
            out.concat(inline(chars[(i + 2)...close].join, BOLD))
            i = close + 2
          else
            buf << char
            i += 1
          end
        elsif char == "*" or char == "_"
          close = find_close(chars, i + 1, char, 1, wordy: char == "_")
          if close
            flush.()
            out.concat(inline(chars[(i + 1)...close].join, Curses::A_UNDERLINE))
            i = close + 1
          else
            buf << char
            i += 1
          end
        elsif char == "`" and (close = index_of(chars, "`", i + 1))
          flush.()
          out << Node.new(chars[(i + 1)...close].join, Color.green)
          i = close + 1
        elsif char == "!" and chars[i + 1] == "[" and (match = bracket(chars, i + 1))
          flush.()
          out << Node.new("[image: #{match[:label]}]", attrs)
          i = match[:after]
        elsif char == "[" and (match = bracket(chars, i))
          flush.()
          out.concat(inline(match[:label], LINK))
          i = match[:after]
        elsif char == "&" and (found = entity_at(chars, i))
          buf << entity(found[0])
          i += found[1]
        else
          buf << char
          i += 1
        end
      end

      flush.()
      out
    end

    ##
    # Parses `[label](url)` starting at the given
    # index.
    # @param [Array<String>] chars
    # @param [Integer] i
    # @return [Hash, nil]
    def bracket(chars, i)
      close = index_of(chars, "]", i + 1) or return nil
      return nil unless chars[close + 1] == "("
      paren = index_of(chars, ")", close + 2) or return nil
      {label: chars[(i + 1)...close].join, after: paren + 1}
    end

    ##
    # Finds a character at or after an index.
    # @param [Array<String>] chars
    # @param [String] char
    # @param [Integer] from
    # @return [Integer, nil]
    def index_of(chars, char, from)
      i = from
      n = chars.length
      while i < n
        return i if chars[i] == char
        i += 1
      end
      nil
    end

    ##
    # Finds the closing delimiter of an inline span, if
    # there is one.
    # @param [Array<String>] chars
    # @param [Integer] start
    # @param [String] mark
    # @param [Integer] mark_len
    # @param [Boolean] wordy
    # @return [Integer, nil]
    def find_close(chars, start, mark, mark_len, wordy: false)
      if wordy and start - mark_len - 1 >= 0
        before = chars[start - mark_len - 1]
        return nil if before =~ /[[:alnum:]]/
      end
      n = chars.length
      return nil if start >= n or chars[start] =~ /[[:space:]]/
      i = start
      while i < n
        if chars[i] == mark and (mark_len == 1 or chars[i + 1] == mark)
          ok = i > start && chars[i - 1] !~ /[[:space:]]/
          if ok && wordy
            after = chars[i + mark_len]
            ok = after.nil? || after !~ /[[:alnum:]]/
          end
          return i if ok
          i += mark_len
        else
          i += 1
        end
      end
      nil
    end

    ##
    # Reads an HTML entity at the given index, if there
    # is one.
    # @param [Array<String>] chars
    # @param [Integer] i
    # @return [Array(String, Integer), nil]
    # The entity name, and how many characters it spans
    def entity_at(chars, i)
      j = i + 1
      limit = [i + 12, chars.length].min
      while j < limit
        char = chars[j]
        if char == ";"
          return [chars[(i + 1)...j].join, j - i + 1]
        end
        return nil unless char =~ /[[:alnum:]#]/
        j += 1
      end
      nil
    end

    ##
    # @param [String] name
    # @return [String]
    def entity(name)
      return ENTITIES[name] if ENTITIES.key?(name)
      if name.start_with?("#x", "#X")
        [name[2..].to_i(16)].pack("U")
      elsif name.start_with?("#")
        [name[1..].to_i].pack("U")
      else
        "&#{name};"
      end
    rescue RangeError
      "&#{name};"
    end
  end
end
