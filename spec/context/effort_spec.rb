# frozen_string_literal: true

require "setup"

RSpec.describe "LLM::Context effort" do
  let(:provider) { LLM.openai(key: "test") }
  let(:model) { "gpt-5.4" }
  let(:effort) { "high" }
  let(:protocol) { :completions }
  let(:ctx) { LLM::Context.new(provider, protocol:, model:, effort:) }
  let(:response) { response!(choices: [LLM::Message.new("assistant", "pong")]) }

  context "when the model does not reason" do
    let(:model) { "gpt-4o-mini" }

    it "refuses the effort" do
      expect { ctx.talk("ping") }.to raise_error(LLM::Error, /not a reasoning model/)
    end
  end

  context "when the effort is not one the model takes" do
    let(:effort) { "bogus" }

    it "refuses the effort" do
      expect { ctx.talk("ping") }.to raise_error(LLM::Error, /effort must be one of/)
    end
  end

  context "when the model is not in the registry" do
    let(:model) { "some-model-the-registry-does-not-know" }

    before { allow(provider.completions).to receive(:create).and_return(response) }

    it "takes the user at their word" do
      ctx.talk("ping")
      expect(provider.completions).to have_received(:create)
        .with(anything, hash_including(reasoning_effort: "high"))
    end
  end

  context "when the effort is one the model takes" do
    before { allow(provider.completions).to receive(:create).and_return(response) }

    it "spells it the way chat completions does" do
      ctx.talk("ping")
      expect(provider.completions).to have_received(:create)
        .with(anything, hash_including(reasoning_effort: "high"))
    end

    context "with the responses protocol" do
      let(:protocol) { :responses }
      let(:responses) { LLM::Protocol::Responses.new(provider) }

      before do
        allow(provider).to receive(:responses).and_return(responses)
        allow(responses).to receive(:create).and_return(response)
      end

      it "spells it the way the responses API does" do
        ctx.talk("ping")
        expect(responses).to have_received(:create)
          .with(anything, hash_including(reasoning: {effort: "high"}))
      end
    end
  end

  context "when given an agent class that sets an effort" do
    let(:agent_class) do
      Class.new(LLM::Agent) do
        model "gpt-5.4"
        effort "high"
      end
    end
    let(:agent) { agent_class.new(provider) }
    let(:ctx) { agent.instance_variable_get(:@ctx) }

    it "passes the effort on to the context" do
      expect(ctx.instance_variable_get(:@params)[:effort]).to eq("high")
    end
  end
end
