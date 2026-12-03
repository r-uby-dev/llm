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

  context "when response is rate limited" do
    let(:response) { Net::HTTPTooManyRequests.new("1.1", "429", "Too Many Requests") }

    before { allow(response).to receive(:body).and_return("{}") }

    it "raises LLM::RateLimitError" do
      expect { handler.raise_error! }.to raise_error(LLM::RateLimitError)
    end
  end

  context "when a rate limited response carries a retry-after header" do
    let(:response) { Net::HTTPTooManyRequests.new("1.1", "429", "Too Many Requests") }

    before do
      allow(response).to receive(:body).and_return("{}")
      allow(response).to receive(:[]).with("retry-after").and_return("12")
    end

    it "keeps the wait on the error" do
      error = begin
        handler.raise_error!
      rescue LLM::RateLimitError => ex
        ex
      end
      expect(error.retry_after).to eq(12)
    end
  end

  context "when a rate limited response names a retryDelay" do
    let(:response) { Net::HTTPTooManyRequests.new("1.1", "429", "Too Many Requests") }
    let(:body) do
      LLM.json.dump({"error" => {"details" => [{"retryDelay" => "17s"}]}})
    end

    before { allow(response).to receive(:body).and_return(body) }

    it "keeps the wait on the error" do
      error = begin
        handler.raise_error!
      rescue LLM::RateLimitError => ex
        ex
      end
      expect(error.retry_after).to eq(17)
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
