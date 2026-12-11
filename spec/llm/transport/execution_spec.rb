# frozen_string_literal: true

require "setup"

RSpec.describe LLM::Transport::Execution do
  let(:executor) { Object.new.extend(described_class) }
  let(:tracer) { LLM::Tracer::Null.new(nil) }

  describe "#handle_response" do
    context "when a 200 names JSON but the body is malformed" do
      let(:res) do
        http = Net::HTTPOK.new("1.1", "200", "OK")
        allow(http).to receive(:body).and_return("{not json")
        allow(http).to receive(:[]).with("content-type").and_return("application/json")
        LLM::Transport::Response::HTTP.new(http)
      end

      it "raises a classified error instead of a JSON parser error" do
        expect { executor.send(:handle_response, res, tracer, nil, "request-id") }
          .to raise_error(LLM::Error, "Unexpected response")
      end
    end
  end
end
