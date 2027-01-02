# frozen_string_literal: true

require "setup"
require "llm/providers/ollama"

RSpec.describe LLM::Ollama do
  let(:provider) { LLM.ollama(key: nil) }

  describe "#name" do
    subject { provider.name }

    it { is_expected.to eq(:ollama) }
  end

  describe "#host" do
    subject { provider.host }

    it { is_expected.to eq("localhost") }
  end

  describe "#port" do
    subject { provider.port }

    it { is_expected.to eq(11434) }
  end

  describe "#context_window" do
    subject { provider.context_window }

    it { is_expected.to be_nil }

    context "when a context window is given" do
      let(:provider) { LLM.ollama(key: nil, context_window: 32_768) }

      it { is_expected.to eq(32_768) }
    end
  end

  context "when a host and a port are given" do
    let(:provider) { LLM.ollama(key: nil, host: "10.0.0.5", port: 12_345) }

    describe "#host" do
      subject { provider.host }

      it { is_expected.to eq("10.0.0.5") }
    end

    describe "#port" do
      subject { provider.port }

      it { is_expected.to eq(12_345) }
    end
  end
end
