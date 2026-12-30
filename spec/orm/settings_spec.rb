# frozen_string_literal: true

require "setup"
require "active_record"
require "sqlite3"
require "sequel"
require "llm/active_record"
require "sequel/plugins/llm"
require "sequel/plugins/agent"

RSpec.describe "LLM.settings" do
  let(:llm) { LLM.openai(key: "test") }

  after do
    LLM.configure do
      it.settings.database_format = :string
      it.settings.agent_options = {}
    end
  end

  describe "agent_options" do
    before do
      LLM.configure { it.settings.agent_options = {model: "gpt-5.4"} }
    end

    context "when the agent class does not set the field" do
      let(:agent) { Class.new(LLM::Agent).new(llm) }
      let(:ctx) { agent.instance_variable_get(:@ctx) }

      it "seeds the agent" do
        expect(ctx.instance_variable_get(:@params)[:model]).to eq("gpt-5.4")
      end
    end

    context "when the agent class sets the field" do
      let(:agent) { Class.new(LLM::Agent) { model "gpt-4o-mini" }.new(llm) }
      let(:ctx) { agent.instance_variable_get(:@ctx) }

      it "keeps the class-level value" do
        expect(ctx.instance_variable_get(:@params)[:model]).to eq("gpt-4o-mini")
      end
    end

    context "when the agent is given the field as a param" do
      let(:agent) { Class.new(LLM::Agent).new(llm, model: "gpt-4o") }
      let(:ctx) { agent.instance_variable_get(:@ctx) }

      it "keeps the param" do
        expect(ctx.instance_variable_get(:@params)[:model]).to eq("gpt-4o")
      end
    end

    context "when the agent belongs to a sequel model" do
      let(:model) do
        LLM::Test::Harness.build_sequel_model(:spec_settings_agents).tap do |model|
          model.plugin :agent
        end
      end

      it "seeds the agent of the model" do
        expect(model.__agent__.model).to eq("gpt-5.4")
      end
    end
  end

  describe "database_format" do
    before do
      LLM.configure { it.settings.database_format = :json }
    end

    context "when given an active record model" do
      let(:model) do
        LLM::Test::Harness.build_active_record_model(:spec_settings_ar_llms)
      end

      before do
        allow(model).to receive(:set_provider)
        model.acts_as_llm
      end

      it "is the format of the model" do
        expect(model.llm_plugin_options[:format]).to eq(:json)
      end
    end

    context "when given a sequel model" do
      let(:model) do
        LLM::Test::Harness.build_sequel_model(:spec_settings_sequel_llms)
      end

      before do
        allow(model.db).to receive(:extension)
        model.plugin :llm
      end

      it "is the format of the model" do
        expect(model.llm_plugin_options[:format]).to eq(:json)
      end
    end

    context "when given a sequel agent model" do
      let(:model) do
        LLM::Test::Harness.build_sequel_model(:spec_settings_sequel_agents2)
      end

      before do
        allow(model.db).to receive(:extension)
        model.plugin :agent
      end

      it "is the format of the model" do
        expect(model.llm_plugin_options[:format]).to eq(:json)
      end
    end
  end
end
