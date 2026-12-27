# frozen_string_literal: true

##
# The bits every libexec script needs and none of them
# should duplicate twice - printing an error, wrapping
# a line, printing a version, etc.

##
# @param [String] text
# @param [Integer] width
# @return [Array<String>]
def wrap(text, width)
  text.split.each_with_object([+""]) do |word, lines|
    line_length = lines.last.length
    word_length = word.length
    if line_length.positive? and line_length + word_length + 1 > width
      lines << +""
    end
    lines.last << (line_length.zero? ? word : " #{word}")
  end
end

##
# @param [String] text
# @param [String] prefix
# @return [void]
def wrapped(text, prefix)
  line = "#{prefix}#{text}"
  line.length <= 58 ? warn(line) : wrap(text, 51).each { |chunk| warn "#{prefix}#{chunk}" }
end

##
# @param [String] title
# @return [void]
def warn!(title)
  wrap(title, 51)
  .each_with_index do |chunk, i|
    warn(i.zero? ? "  ✖  #{chunk}" : "     #{chunk}")
  end
end

##
# @return [void]
def version
  warn "llm.rb v#{LLM::VERSION}"
end

##
# The short one: a class name, a message, a backtrace.
# @param [Exception] ex
# @return [void]
def crash(ex)
  abort <<~ERROR
  #{LLM::Paint[ex.class.to_s, :red, :bold]}
  #{ex.message}
  #{ex.backtrace.take(7).join("\n")}
  ERROR
end

##
# The long one: the same, inside the llm.rb box, and
# with a pointer to the issue tracker.
# @param [Exception] ex
# @return [void]
def fatal(ex)
  title  = ex.message.lines.first.to_s.strip
  detail = ex.message.lines.drop(1).map(&:strip).reject(&:empty?).first
  warn ""
  warn "  ── llm.rb ──────────────────────────────────────────────"
  warn ""
  warn! "#{ex.class}: #{title}"
  if detail
    warn ""
    wrapped detail, "     "
  end
  warn ""
  warn "     Backtrace:"
  ex.backtrace.drop(1).first(3).each { wrapped it, "       " }
  warn ""
  warn "     This is an unexpected error. If it keeps happening,"
  warn "     consider opening an issue at"
  warn "     https://github.com/r-uby-dev/llm/issues"
  warn ""
  warn "  ───────────────────────────────────────────────────────"
  warn ""
  exit 1
end
