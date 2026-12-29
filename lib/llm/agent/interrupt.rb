# frozen_string_literal: true

class LLM::Agent
  ##
  # Stop an agent in its tracks.
  #
  # The {LLM::Agent::Interrupt} module extends
  # the instance variable `@caller` (an instance
  # of {LLM::Object}) that belongs to an agent
  # and its context.
  #
  # The `@caller` instance variable captures the
  # agent's thread, fiber, and scheduler. The
  # variable is in scope for as long as an agent
  # is running and it provides other threads and
  # fibers with access to the agent's thread,
  # fiber and scheduler.
  #
  # A different thread or fiber can use this module
  # and the object it extends (`@caller`) to stop
  # an agent in its tracks via the raise of
  # {LLM::Interrupt LLM::Interrupt} on the
  # agent's thread, or fiber.
  #
  # @note
  #  The method provided by this module is
  #  not called directly, and the `@caller`
  #  instance variable is private. The
  #  {LLM::Agent#interrupt!} and {LLM::Context#interrupt!}
  #  methods call it on your behalf.
  #
  # @see LLM::Agent#run_loop
  # @see LLM::Context#interrupt!
  module Interrupt
    ##
    # Stops an agent in its tracks.
    #
    # Under a scheduler the interrupt is delivered to
    # the agent's fiber, whoever asks - a scheduler
    # interrupts a Fiber, and the fiber is what is
    # waiting on the socket. Without one it falls back
    # to raising on the agent's thread.
    #
    # @return [void]
    def interrupt!
      if fiber
        ##
        # The owner is an Async::Task when the agent runs
        # under a scheduler, and a scheduler interrupts a
        # Fiber - from any thread, which is why this comes
        # before the thread is asked anything.
        target = fiber.respond_to?(:fiber) ? fiber.fiber : fiber
        if scheduler
          scheduler.fiber_interrupt(target, LLM::Interrupt.new("agent interrupted"))
        elsif thread.nil? || thread.equal?(Thread.current)
          target.raise(LLM::Interrupt, "agent interrupted")
        elsif thread
          thread.raise(LLM::Interrupt, "agent interrupted")
        end
      elsif thread
        thread.raise(LLM::Interrupt, "agent interrupted")
      end
      nil
    rescue ThreadError, FiberError
      nil
    end
  end
end
