# frozen_string_literal: true

require "setup"

RSpec.describe "LLM::Protocol::Google::ResponseAdapter::Completion" do
  let!(:provider) { LLM.google(key: "test") }
  let(:body) { LLM::Object.from(candidates: [], usageMetadata:, modelVersion: "gemini-2.5-flash", responseId:) }
  let(:http_response) { Struct.new(:body).new(body) }
  let(:response) { LLM::Response.new(http_response) }
  let(:completion) { LLM::Protocol::Google::ResponseAdapter.adapt(response) }

  context "when responseId is present" do
    let(:usageMetadata) { nil }
    let(:responseId) { "google-response-123" }

    it "returns the response id" do
      expect(completion.id).to eq("google-response-123")
    end
  end

  context "when responseId is missing" do
    let(:usageMetadata) { nil }
    let(:responseId) { nil }

    it "returns nil" do
      expect(completion.id).to be_nil
    end
  end

  context "when usage includes thinking tokens" do
    let(:responseId) { nil }
    let(:usageMetadata) do
      {promptTokenCount: 10, candidatesTokenCount: 5, thoughtsTokenCount: 50, totalTokenCount: 65}
    end

    it "counts thoughts as output tokens" do
      expect(completion.output_tokens).to eq(55)
    end

    it "returns the reasoning tokens" do
      expect(completion.reasoning_tokens).to eq(50)
    end

    it "keeps the reported total" do
      expect(completion.total_tokens).to eq(65)
    end

    it "has a non negative output cost" do
      ctx = Struct.new(:llm, :model, :usage).new(provider, "gemini-2.5-flash", completion.usage)
      expect(LLM::Cost.from(ctx).output).to be > 0
    end
  end

  context "when usage includes cached tokens" do
    let(:responseId) { nil }
    let(:usageMetadata) { {promptTokenCount: 100, cachedContentTokenCount: 80} }

    it "returns the cache read tokens" do
      expect(completion.cache_read_tokens).to eq(80)
    end
  end
end
