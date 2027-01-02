#!/usr/bin/env ruby
# frozen_string_literal: true

require "llm"
require "json"
require File.join(__dir__, "..", "libexec", "utils")

def help
  prog = "llm.rb"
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
  warn "  -H HOST                   The host ollama or llamacpp listens on"
  warn "  -P PORT                   The port ollama or llamacpp listens on"
  warn "  -C CONTEXT_WINDOW         The context window ollama or llamacpp serves"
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
  when "update-data"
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
