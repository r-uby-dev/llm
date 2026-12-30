# frozen_string_literal: true

require_relative "../freebsd"

class LLM::Tool::FreeBSD
  ##
  # The {LLM::Tool::FreeBSD::Service LLM::Tool::FreeBSD::Service}
  # class implements a tool that drives the
  # rc.d system.
  #
  # It is the interface to the scripts in
  # /etc/rc.d and /usr/local/etc/rc.d, and it
  # answers the two questions that come
  # before any of them run: which services
  # are there, and which of them are enabled.
  # `list:` (`-l`) prints the scripts,
  # `enabled:` (`-e`) the ones rc(8) would
  # start, and `order:` (`-r`) the order it
  # would start them in, which `rcorder` -
  # and a dependency that does not hold - is
  # the reason to ask.
  #
  # With a `name:` it runs one script, and
  # the `command:` is what it asks of it.
  # `start:`, `stop:`, `restart:` and
  # `status:` are the ones that matter,
  # `onestart:` runs a service that is not
  # enabled without enabling it, and
  # `enabled:` asks whether it is.
  # `restart_all:` (`-R`) restarts every
  # enabled local service, which is a large
  # hammer and usually the wrong one.
  #
  # It changes the running system, unlike the
  # other tools here: a service that is
  # stopped stays stopped. The result of
  # {LLM::Tool::Utils::Process#exec} is
  # returned as it is, so `status:` reports
  # itself through `:ok`, and `-q` (`quiet:`)
  # discards the output of the script that
  # wrote it.
  class Service < self
    ##
    # The variables `-E` may carry. They are
    # the rc.conf(5) ones that rc.subr reads,
    # and nothing the loader or a shell
    # reads: LD_PRELOAD, PATH, BASH_ENV, ENV
    # and IFS are not here, and a name that
    # is not here is refused.
    # @return [Array<String>]
    ENVIRONMENT = %w[rc_conf_files rc_fast
                     rc_quiet rc_verbose].freeze

    ##
    # The commands an rc.d script answers.
    # The ones prefixed with `one` act on a
    # service without enabling it.
    # @return [Array<String>]
    COMMANDS = %w[
      start stop restart reload status poll rcvar enabled
      enable disable onestart onestop onerestart onereload
    ].freeze

    name "freebsd-service"
    description "Control or list system services with service (FreeBSD)\n" \
                "This command (service) is spawned without a shell"
    parameter? :name, String, "the rc.d script to act on, eg sshd"
    parameter? :command, Enum[*COMMANDS], "what to ask of the script, eg status or restart"
    parameter? :jail, String, "act under the named jail or jail id (-j)"
    parameter? :list, Boolean, "list the rc.d scripts (-l)"
    parameter? :enabled, Boolean, "list the services that are enabled (-e)"
    parameter? :order, Boolean, "list every script in rcorder order (-r)"
    parameter? :restart_all, Boolean, "restart every enabled local service (-R)"
    parameter? :env, Array[String], "one or more var=value pairs, eg rc_conf_files=/etc/rc.conf (-E)"
    parameter? :quiet, Boolean, "discard the output of the script (-q)"
    parameter? :verbose, Boolean, "print more about what is done (-v)"
    parameter? :debug, Boolean, "enable debugging (-d)"
    parameter? :timeout, Integer, "the maximum allowed time for the command to run (in seconds)"
    parameter? :max_bytes, Integer, "max number of bytes to emit"
    defaults name: nil, command: nil, jail: nil, list: false, enabled: false, order: false,
             restart_all: false, env: [], quiet: false, verbose: false, debug: false,
             timeout: 60, max_bytes: -> { max_bytes }

    ##
    # @param [String, nil] name
    #  The rc.d script to act on, eg `sshd`
    # @param [String, nil] command
    #  What to ask of the script, one of
    #  {COMMANDS}
    # @param [String, nil] jail
    #  Act under the named jail or jail id
    # @param [Boolean] list
    #  List the rc.d scripts
    # @param [Boolean] enabled
    #  List the services that are enabled
    # @param [Boolean] order
    #  List every script in rcorder order
    # @param [Boolean] restart_all
    #  Restart every enabled local service
    # @param [Array<String>] env
    #  One or more var=value pairs to set before
    #  the script runs, named in {ENVIRONMENT}
    # @param [Boolean] quiet
    #  Discard the output of the script
    # @param [Boolean] verbose
    #  Print more about what is done
    # @param [Boolean] debug
    #  Enable debugging
    # @param [Integer] timeout
    #  The maximum allowed time for service
    #  to run, in seconds
    # @param [Integer] max_bytes
    #  The max number of bytes to emit
    # @return [Hash]
    def call(name: nil, command: nil, jail: nil, list: false, enabled: false, order: false,
             restart_all: false, env: [], quiet: false, verbose: false, debug: false,
             timeout: 60, max_bytes: self.class.max_bytes)
      validate!(name:, command:, jail:, list:, enabled:, order:, restart_all:, env:)
      exec(
        command: "service",
        arguments: arguments(
          name:, command:, jail:, list:, enabled:, order:, restart_all:,
          env:, quiet:, verbose:, debug:
        ),
        timeout:,
        max_bytes:
      )
    end

    private

    ##
    # Builds the argument vector service is
    # given: the flags, the jail, the
    # environment, then the script and the
    # command it is asked for.
    # @return [Array<String>]
    def arguments(name:, command:, jail:, list:, enabled:, order:, restart_all:,
                  env:, quiet:, verbose:, debug:)
      [
        *(restart_all ? ["-R"] : []),
        *(list ? ["-l"] : []),
        *(enabled ? ["-e"] : []),
        *(order ? ["-r"] : []),
        *(jail ? ["-j", jail] : []),
        *(debug ? ["-d"] : []),
        *(quiet ? ["-q"] : []),
        *(verbose ? ["-v"] : []),
        *Array(env).flat_map { |pair| ["-E", pair] },
        *(name ? [name] : []),
        *(command ? [command] : [])
      ]
    end

    ##
    # @api private
    def validate!(name:, command:, jail:, list:, enabled:, order:, restart_all:, env:)
      modes = [list, enabled, order, restart_all].count { _1 }
      if name && !command
        raise RuntimeError, "a script needs a command, eg status or restart"
      elsif command && !name
        raise RuntimeError, "a command needs a script, eg sshd"
      elsif name.nil? && modes.zero?
        raise RuntimeError, "a script, list, enabled, order or restart_all is required"
      elsif modes > 1
        raise RuntimeError, "list, enabled, order and restart_all are exclusive"
      elsif name && modes.positive?
        raise RuntimeError, "a script can't be given with list, enabled, order or restart_all"
      elsif name && name.to_s.empty?
        raise RuntimeError, "name can't be empty"
      elsif name && name.to_s.start_with?("-")
        raise RuntimeError, "a name can't begin with '-'"
      elsif name && name.to_s.include?("/")
        raise RuntimeError, "a name is an rc.d script, not a path"
      elsif command && !COMMANDS.include?(command.to_s)
        raise RuntimeError, "command must be one of: #{COMMANDS.join(', ')}"
      elsif jail && jail.to_s.empty?
        raise RuntimeError, "jail can't be empty"
      elsif jail && jail.to_s.start_with?("-")
        raise RuntimeError, "a jail can't begin with '-'"
      elsif Array(env).any? { _1.to_s !~ /\A[A-Za-z_]\w*=/ }
        raise RuntimeError, "an env pair must be var=value, eg rc_conf_files=/etc/rc.conf"
      elsif Array(env).any? { !ENVIRONMENT.include?(_1.to_s.split("=", 2).first) }
        raise RuntimeError, "an env name must be one of: #{ENVIRONMENT.join(', ')}"
      elsif Array(env).any? && name.nil?
        raise RuntimeError, "env needs a script to run"
      end
    end
  end
end
