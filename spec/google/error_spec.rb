# frozen_string_literal: true

require "setup"
require "llm/providers/google"

RSpec.describe LLM::Google::ErrorHandler do
  subject(:handler) { described_class.new(tracer, span, response, request_id) }

  let(:tracer) { LLM::Tracer::Null.new(nil) }
  let(:span) { nil }
  let(:request_id) { SecureRandom.uuid_v7 }

  context "when response is a server error" do
    let(:response) { Net::HTTPServerError.new("1.1", "500", "Internal Server Error") }

    before { allow(response).to receive(:body).and_return("{}") }

    it "raises LLM::ServerError" do
      expect { handler.raise_error! }.to raise_error(LLM::ServerError)
    end
  end

  context "when response is a server error the model calls temporary" do
    let(:response) { Net::HTTPServiceUnavailable.new("1.1", "503", "Service Unavailable") }
    let(:body) do
      LLM.json.dump({"error" => {"code" => 503, "status" => "UNAVAILABLE",
                                 "message" => "This model is currently experiencing high demand."}})
    end

    before { allow(response).to receive(:body).and_return(body) }

    it "raises LLM::TemporaryServerError" do
      expect { handler.raise_error! }.to raise_error(LLM::TemporaryServerError)
    end
  end

  context "when response is a server error the model does not call temporary" do
    let(:response) { Net::HTTPServerError.new("1.1", "500", "Internal Server Error") }
    let(:body) { LLM.json.dump({"error" => {"code" => 500, "status" => "INTERNAL"}}) }

    before { allow(response).to receive(:body).and_return(body) }

    it "raises LLM::ServerError" do
      expect { handler.raise_error! }.to raise_error(LLM::ServerError)
    end
  end

  context "when response is rate limited" do
    let(:response) { Net::HTTPTooManyRequests.new("1.1", "429", "Too Many Requests") }

    before { allow(response).to receive(:body).and_return("{}") }

    it "raises LLM::RateLimitError" do
      expect { handler.raise_error! }.to raise_error(LLM::RateLimitError)
    end
  end

  context "when a rate limited response names a retryDelay" do
    let(:response) { Net::HTTPTooManyRequests.new("1.1", "429", "Too Many Requests") }
    let(:details) { [{"retryDelay" => "17s"}] }
    let(:body) { LLM.json.dump({"error" => {"details" => details}}) }

    before { allow(response).to receive(:body).and_return(body) }

    it "keeps the wait on the error" do
      error = begin
        handler.raise_error!
      rescue LLM::RateLimitError => ex
        ex
      end
      expect(error.retry_after).to eq(17)
    end

    context "when the RetryInfo detail is not the first one" do
      let(:details) do
        [
          {"@type" => "type.googleapis.com/google.rpc.ErrorInfo", "reason" => "RATE_LIMIT"},
          {"@type" => "type.googleapis.com/google.rpc.RetryInfo", "retryDelay" => "17s"}
        ]
      end

      it "still finds it" do
        error = begin
          handler.raise_error!
        rescue LLM::RateLimitError => ex
          ex
        end
        expect(error.retry_after).to eq(17)
      end
    end

    context "when the wait is fractional" do
      let(:details) do
        [{"@type" => "type.googleapis.com/google.rpc.RetryInfo", "retryDelay" => "0.250s"}]
      end

      it "rounds it up to the next second" do
        error = begin
          handler.raise_error!
        rescue LLM::RateLimitError => ex
          ex
        end
        expect(error.retry_after).to eq(1)
      end
    end

    context "when the body is HTML" do
      before { allow(response).to receive(:body).and_return("<html><body>rate limited</body></html>") }

      it "still raises LLM::RateLimitError with no retry hint" do
        error = begin
          handler.raise_error!
        rescue LLM::RateLimitError => ex
          ex
        end
        expect(error.retry_after).to be_nil
      end
    end

    context "when error.details holds non-objects" do
      let(:body) { LLM.json.dump({"error" => {"details" => [1, 2]}}) }

      before { allow(response).to receive(:body).and_return(body) }

      it "still raises LLM::RateLimitError with no retry hint" do
        error = begin
          handler.raise_error!
        rescue LLM::RateLimitError => ex
          ex
        end
        expect(error.retry_after).to be_nil
      end
    end
  end

  context "when response is a bad request with an invalid API key" do
    let(:response) { Net::HTTPBadRequest.new("1.1", "400", "Bad Request") }
    let(:body) do
      LLM::Object.from(
        "error" => {
          "details" => [
            {"reason" => "API_KEY_INVALID"}
          ]
        }
      )
    end

    before { allow(response).to receive(:body).and_return(body) }

    it "raises LLM::UnauthorizedError" do
      expect { handler.raise_error! }.to raise_error(LLM::UnauthorizedError)
    end
  end

  context "when response is a bad request with another error" do
    let(:response) { Net::HTTPBadRequest.new("1.1", "400", "Bad Request") }

    before { allow(response).to receive(:body).and_return('{"error":{"details":[{"reason":"OTHER"}]}}') }

    it "raises LLM::Error" do
      expect { handler.raise_error! }.to raise_error(LLM::Error)
    end
  end
end
