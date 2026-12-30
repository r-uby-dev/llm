# frozen_string_literal: true

class LLM::Tool::Git
  ##
  # The {LLM::Tool::Git::Log} class implements
  # a tool that lists commits.
  class Log < self
    name "git-log"
    description "List commits"
    parameter? :rev, String, "a revision, defaults to HEAD"
    parameter? :path, String, "only commits that touch this path"
    parameter? :max_count, Integer, "how many commits to return"
    parameter? :timeout, Integer, "the maximum allowed time for git to run (in seconds)"
    parameter? :max_bytes, Integer, "max number of bytes to emit"
    defaults rev: "HEAD", path: nil, max_count: 10, timeout: DEFAULT_TIMEOUT,
             max_bytes: -> { max_bytes }

    ##
    # @param [String] rev
    #  A revision
    # @param [String, nil] path
    #  An optional path
    # @param [Integer] max_count
    #  The maximum number of commits to return
    # @param [Integer] timeout
    #  The maximum time to allow git to run, in seconds
    # @param [Integer] max_bytes
    #  The max number of bytes to emit
    # @param [String, nil] cwd
    #  The directory git runs in
    # @return [Hash]
    def call(rev: "HEAD", path: nil, max_count: 10, timeout: DEFAULT_TIMEOUT, cwd: nil,
             max_bytes: self.class.max_bytes)
      exec(
        command: "git",
        arguments: [*chdir(cwd), *parse!(rev:, path:, max_count:)],
        env:,
        timeout:,
        max_bytes:
      )
    end

    private

    ##
    # @api private
    def parse!(rev:, path:, max_count:)
      arguments = ["log", "--oneline", "--max-count=#{max_count}", operand!(rev, "revision")]
      arguments += ["--", path] if path
      arguments
    end
  end
end
