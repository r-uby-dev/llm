# frozen_string_literal: true

class LLM::Tool
  class Now < self
    name "now"
    description "returns the current date and time"
    parameter? :local, Boolean, "use local time (otherwise UTC)"
    defaults local: false

    def call(local: false)
      {now: local ? Time.now : Time.now.utc}
    end
  end
end
