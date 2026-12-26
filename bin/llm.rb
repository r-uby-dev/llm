#!/usr/bin/env ruby
# frozen_string_literal: true

require "llm"
require "json"

##
# utils

def warn!(title)
  wrap(title, 51)
  .each_with_index do |chunk, i|
    warn(i.zero? ? "  ✖  #{chunk}" : "     #{chunk}")
  end
end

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

def wrapped(text, prefix)
  line = "#{prefix}#{text}"
  line.length <= 58 ? warn(line) : wrap(text, 51).each { |chunk| warn "#{prefix}#{chunk}" }
end

def version
  warn "llm.rb v#{LLM::VERSION}"
end

def help
  prog = File.basename($PROGRAM_NAME)
  warn ""
  warn "Usage: #{prog} [options] [command] [...options]"
  warn ""
  warn "Commands:"
  warn "console                     Talk to an agent (default)"
  warn "eval                        Run an eval"
  warn "update-data                 Update the models.dev registry"
  warn ""
  warn "Options:"
  warn "  -p PROVIDER               Choose a provider"
  warn "  -m MODEL                  Choose a model"
  warn "  -c STRATEGY               Concurrency strategy for tool calls (eg thread, async, fork)"
  warn "  -n TRANSPORT              HTTP transports - net-http (default), and net-http-persistent"
  warn "  -x TIMEOUT                The default read timeout (in seconds)"
  warn "  -f PATH                   The file where the session is stored (default: ~/.llm.rb)"
  warn "  -t                        Temporary session that doesn't persist to disk"
  warn "  -v                        Print version information"
  warn "  -h                        Show this help"
  warn ""
  warn "Examples:"
  warn "  #{prog}                         # auto-detect provider from $PROVIDER_API_KEY"
  warn "  #{prog} -p openai               # use OpenAI"
  warn "  #{prog} -m gpt-5.6              # use a model other than the provider default"
  warn "  #{prog} -n net-http-persistent  # pool HTTP connections"
  warn "  #{prog} -c thread               # run tool calls on a separate thread"
  warn "  #{prog} -x 900                  # read timeout of 15mins"
  warn "  #{prog} -f session.json         # store the session in session.json"
  warn "  #{prog} -h                      # this help"
  warn ""
end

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

##
# @param [String] name
#  The script name
# @param [Array<String>] argv
#  The arguments
# @return [void]
def spawn(name, argv)
  require "rbconfig"
  Process.spawn RbConfig.ruby, File.join(__dir__, "..", "libexec", name), *argv
  Process.wait
  exit $?.exitstatus
rescue Interrupt
  Process.wait
  exit 0
end

##
# main

def main(argv)
  case argv[0]
  when "console"
    spawn("llm-console", argv[1..])
  when "eval"
    spawn("llm-eval", argv[1..])
  when "update-data", "models.dev:download"
    spawn("update-data", argv[1..])
  when "-h", "--help"
    help
    exit 0
  when "-v", "--version"
    version
    exit 0
  else
    spawn("llm-console", argv)
  end
end

begin
  main(ARGV.dup)
rescue SystemExit
  raise $!
rescue
  fatal($!)
end
