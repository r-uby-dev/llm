# frozen_string_literal: true

class LLM::Google
  ##
  # @private
  class ErrorHandler
    ##
    # @return [LLM::Transport::Response]
    #  Non-2XX response from the server
    attr_reader :res

    ##
    # @return [Object, nil]
    #  The span
    attr_reader :span

    ##
    # @param [LLM::Tracer] tracer
    #  The tracer
    # @param [Object, nil] span
    #  The span
    # @param [LLM::Transport::Response, Net::HTTPResponse] res
    #  The response from the server
    # @param [String] request_id
    #  The id of the request that failed
    # @return [LLM::Google::ErrorHandler]
    def initialize(tracer, span, res, request_id)
      @tracer = tracer
      @span = span
      @request_id = request_id
      @res = LLM::Transport::Response.from(res)
    end

    ##
    # @raise [LLM::Error]
    #  Raises a subclass of {LLM::Error LLM::Error}
    def raise_error!
      ex = error
      @tracer.on_request_error(ex:, span:, request_id: @request_id)
    ensure
      raise(ex) if ex
    end

    private

    ##
    # @return [String, LLM::Object]
    def body
      @body ||= parse_body!
    end

    ##
    # @return [LLM::Error]
    def error
      if res.server_error?
        error = body["error"] || {}
        if error["status"] == "UNAVAILABLE"
          LLM::TemporaryServerError.new("Server error").tap { _1.response = res }
        else
          LLM::ServerError.new("Server error").tap { _1.response = res }
        end
      elsif res.bad_request?
        reason = body.dig("error", "details", 0, "reason")
        if reason == "API_KEY_INVALID"
          LLM::UnauthorizedError.new("Authentication error").tap { _1.response = res }
        else
          LLM::Error.new("Unexpected response").tap { _1.response = res }
        end
      elsif res.rate_limited?
        LLM::RateLimitError.new("Too many requests").tap do
          it.response = res
          it.retry_after = retry_after
        end
      elsif res.not_found?
        LLM::NotFoundError.new("Server response: not found (404)").tap { _1.response = res }
      else
        LLM::Error.new("Unexpected response").tap { _1.response = res }
      end
    end

    ##
    # @api private
    # @return [Integer, nil]
    def retry_after
      details = body.respond_to?(:dig) ? body.dig("error", "details") : nil
      details = [] unless details.is_a?(Array)
      detail = details.find { hash_like?(it) && it["@type"].to_s.end_with?("RetryInfo") } ||
        details.find { hash_like?(it) && it["retryDelay"] }
      delay = detail && detail["retryDelay"]
      delay.to_s[/\A(\d+(?:\.\d+)?)s\z/, 1]&.to_f&.ceil
    end

    ##
    # A parsed body nests Hashes as LLM::Objects, so both count here.
    # Anything else (a String body, a non-object detail) carries no hint.
    # @return [Boolean]
    def hash_like?(value)
      value.is_a?(Hash) || value.is_a?(LLM::Object)
    end

    ##
    # Tries to parse the response body as a LLM::Object
    # @return [String, LLM::Object]
    def parse_body!
      if String === res.body
        LLM::Object.from LLM.json.load(res.body)
      elsif Hash === res.body
        LLM::Object.from(res.body)
      else
        res.body
      end
    rescue
      res.body
    end
  end
end
