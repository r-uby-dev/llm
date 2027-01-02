# frozen_string_literal: true

require "setup"
require "llm/providers/llamacpp"

RSpec.describe LLM::LlamaCpp do
  let(:provider) { LLM.llamacpp(key: nil) }

  describe "#name" do
    subject { provider.name }

    it { is_expected.to eq(:llamacpp) }
  end

  describe "#host" do
    subject { provider.host }

    it { is_expected.to eq("localhost") }
  end

  describe "#port" do
    subject { provider.port }

    it { is_expected.to eq(8013) }
  end

  describe "#context_window" do
    subject { provider.context_window }

    it { is_expected.to be_nil }

    context "when a context window is given" do
      let(:provider) { LLM.llamacpp(key: nil, context_window: 4096) }

      it { is_expected.to eq(4096) }
    end
  end

  context "when a host and a port are given" do
    let(:provider) { LLM.llamacpp(key: nil, host: "10.0.0.5", port: 5678) }

    describe "#host" do
      subject { provider.host }

      it { is_expected.to eq("10.0.0.5") }
    end

    describe "#port" do
      subject { provider.port }

      it { is_expected.to eq(5678) }
    end
  end
end
