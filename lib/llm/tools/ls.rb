# frozen_string_literal: true

class LLM::Tool
  ##
  # The {LLM::Tool::Ls LLM::Tool::Ls} class implements
  # a tool that can list files and directories, with an
  # optional glob pattern to filter results.
  class Ls < self
    ##
    # The most entries a listing returns.
    # A glob that matches more is cut short.
    # @return [Integer]
    LIMIT = 10_000

    name "ls"
    description "list files and directories, optionally matching a glob pattern"
    parameter? :path, String, "the directory to list (default is cwd)"
    parameter? :glob, String, "an optional glob pattern (e.g. '*.rb', '**/*.md')"

    ##
    # @param [String] path
    # @param [String, nil] glob
    # @return [Hash]
    def call(path: Dir.getwd, glob: "*")
      validate!(path:, glob:)
      entries = []
      Dir.glob(File.join(path, glob)) do |entry|
        entries << entry
        break if entries.size >= LIMIT
      end
      {ok: true, entries:, count: entries.size, truncated: entries.size >= LIMIT}
    end

    private

    ##
    # A brace group is expanded into the product of its
    # alternatives, so a few hundred bytes can name billions
    # of paths for a directory that holds a handful. A glob
    # that carries one is refused before any of it is walked.
    # @api private
    def validate!(path:, glob:)
      raise "path does not exist: #{path}" unless Dir.exist?(path)
      if glob.to_s.include?("{") || glob.to_s.include?("}")
        raise "a glob can't contain a brace group, eg '*.rb' not '{a,b}*.rb'"
      end
    end
  end
end
