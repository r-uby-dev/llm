# frozen_string_literal: true

class LLM::Agent
  ##
  # {LLM::Agent::Registry LLM::Agent::Registry} holds the agents that are
  # running a turn in this process, so that a cancel can find one.
  #
  # Delivery is not the problem it solves. `LLM::Agent#interrupt!` can be
  # called from any thread, and {LLM::Agent::Interrupt LLM::Agent::Interrupt}
  # decides what receives the raise - but a canceller has to hold the agent,
  # and in an application the agent is built inside the job that runs the
  # turn and stays a local variable for as long as the turn lasts. A cancel
  # button has nothing to reach.
  #
  # So a turn registers itself for as long as it runs, and a canceller names
  # it by the agent, or by the id it already has: the record's id when the
  # agent was built around one, the agent's own otherwise.
  #
  # ## What it does not promise
  #
  # It is **one process**, and it holds the agents *that process* is running.
  # A cancel that lands elsewhere - a second worker, a deploy that leaves two
  # up for a minute - finds nothing, and `false` must not be read as "the turn
  # is over". An application that needs a guarantee keeps one of its own; this
  # is the fast path.
  #
  # @api private
  class Registry
    ##
    # @return [LLM::Agent::Registry]
    def initialize
      @agents = []
      @mutex  = Mutex.new
    end

    ##
    # Records that an agent is running a turn.
    #
    # Strongly, and that is the point: an entry has to reach an agent that
    # is blocked inside `talk`, so a weak reference would let a turn that is
    # running be collected. The lifetime is the caller's `ensure`.
    #
    # Every agent keeps its own entry, even when another agent answers to
    # the same id: two records of different classes that share an id -
    # a Chat and a Project that are both 1 - are two turns, not one slot,
    # so registering the second must not evict the first.
    # @param [LLM::Agent] agent
    # @return [LLM::Agent]
    #  Returns the agent
    def enter(agent)
      @mutex.synchronize { @agents << agent unless @agents.any? { it.equal?(agent) } }
      agent
    end

    ##
    # Records that an agent's turn is over.
    #
    # Removed only if it is still the agent that registered. Two turns under
    # one identity - a second attempt alongside one that is finishing - are
    # not the same turn, and the one that finishes first must not take the
    # other one's registration with it.
    # @param [LLM::Agent] agent
    # @return [void]
    def exit(agent)
      @mutex.synchronize { @agents.delete_if { it.equal?(agent) } }
    end

    ##
    # The agent running a turn under this identity, or nil.
    #
    # Named by the agent or by the id, and not by both: the two are the same
    # question asked with different things in hand. An id is compared with
    # `==`, so a host may pass a string, a number, or whatever it holds that
    # equals the id a turn registered under - and a string is compared
    # against the id's string form too, so the `"1"` a route param always
    # is finds a turn registered under the Integer `1`.
    #
    # A bare id names every turn whose record shares it, so when two
    # records of different classes share an id the first turn registered
    # answers. Name the turn by its agent when the id alone is ambiguous.
    #
    # Looked up under the lock and answered outside it, because the interrupt
    # that follows is not this class's to make: a caller holding the lock
    # while raising into another thread's turn would be holding it against
    # that turn's own `exit`.
    # @param [LLM::Agent, nil] agent
    # @param [String, Integer, nil] id
    # @raise [ArgumentError]
    #  When neither is given, or when both are
    # @return [LLM::Agent, nil]
    def find(agent: nil, id: nil)
      if (agent.nil? and id.nil?) or (!agent.nil? and !id.nil?)
        raise ArgumentError, "provide an agent or an id, and not both"
      elsif agent
        @mutex.synchronize { @agents.find { it.equal?(agent) } }
      else
        @mutex.synchronize { @agents.find { same_id?(identity(it), id) } }
      end
    end

    private

    ##
    # The identity an agent registers under.
    #
    # The record's id when the agent was built around a record, because that
    # is what a host already has - a row it can name from a route - and the
    # agent's own otherwise. One value, not two: an agent with a record
    # answers to the record's id and not also to its own.
    # @param [LLM::Agent] agent
    # @return [String, Integer]
    def identity(agent)
      agent.record&.id || agent.id
    end

    ##
    # Whether two ids name the same turn.
    #
    # Compared with `==` first, and then by string form, because a host
    # holds its id as a string more often than as the record's own type:
    # a route param is always `"1"`, and it has to find the Integer `1`
    # the turn registered under.
    # @param [Object] first
    # @param [Object] second
    # @return [Boolean]
    def same_id?(first, second)
      first == second || first.to_s == second.to_s
    end
  end
end
