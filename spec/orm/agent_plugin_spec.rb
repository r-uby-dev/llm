# frozen_string_literal: true

require "setup"
require "sequel"
require "sqlite3"
require "stringio"
require "sequel/plugins/agent"

RSpec.describe "plugin :agent" do
  let(:model) { LLM::Test::Harness.build_sequel_model(:spec_sequel_agents) }
  let(:tool) do
    Class.new(LLM::Tool) do
      name "echo"
      description "Echo a value"
    end
  end

  let(:agent) do
    Class.new(model) do
      plugin(:agent, tracer: -> { LLM::Tracer.logger(llm, io: StringIO.new) }) do |agent|
        agent.description :described_by_the_model
        agent.model "gpt-5.4-mini"
        agent.instructions "You are concise."
        agent.concurrency :thread
        agent.confirm "delete-file"
      end

      private

      def set_provider
        LLM.openai(key: "secret")
      end

      def set_context
        {protocol: :responses, store: false}
      end

      def described_by_the_model
        "described by the model"
      end
    end
  end

  let(:record) { agent.create }
  let(:reload_record) { ->(row) { row.class[row.id] } }
  let(:flush_record) { ->(row) { LLM::Sequel::Plugin::Utils.save!(row, row.unwrap!, row.class.llm_plugin_options) } }

  let(:wrap) { ->(klass) { klass.plugin :agent; klass } }

  include_examples "inherited wrapper callbacks"

  describe "#unwrap!" do
    it "returns the record's LLM::Agent" do
      expect(record.unwrap!).to be_a(LLM::Agent)
    end

    it "returns the same object on every call" do
      expect(record.unwrap!).to be(record.unwrap!)
    end

    it "returns the runtime the record's own methods use" do
      expect(record.unwrap!.messages).to be(record.messages!)
    end
  end

  describe "#compactor and #compactor_options" do
    it "reads them from the record's LLM::Agent" do
      compactor = Class.new(LLM::Compactor::Null)
      allow(record.unwrap!).to receive(:compactor).and_return(compactor)
      allow(record.unwrap!).to receive(:compactor_options).and_return({threshold: 5})
      expect(record.compactor).to be(compactor)
      expect(record.compactor_options).to eq({threshold: 5})
    end
  end

  describe "#intercept and #intercept_options" do
    it "reads them from the record's LLM::Agent" do
      intercept = LLM::Intercept::Null.new(record.llm)
      allow(record.unwrap!).to receive(:intercept).and_return(intercept)
      allow(record.unwrap!).to receive(:intercept_options).and_return({threshold: 5})
      expect(record.intercept).to be(intercept)
      expect(record.intercept_options).to eq({threshold: 5})
    end
  end

  it "forwards confirm to the internal agent class" do
    expect(agent.__agent__.confirm).to eq(["delete-file"])
  end

  describe "the internal agent class name" do
    let(:model_class) do
      stub_const("SpecAgentModel", Class.new(model))
    end

    before do
      model_class.plugin :agent do |agent|
        agent.model "gpt-5.4-mini"
      end
    end

    it "derives the name from the model class" do
      expect(model_class.__agent__.name).to eq("spec-agent-model")
    end
  end

  context "when tools are declared with a block" do
    let(:agent) do
      tool = self.tool
      Class.new(model) do
        plugin :agent do |agent|
          agent.tools { [tool] }
        end

        private

        def set_provider
          LLM.openai(key: "secret")
        end
      end
    end

    it "forwards the block to the internal agent class" do
      expect(agent.__agent__.tools).to be_a(Proc)
    end
  end

  context "when the tracer is set in the block" do
    let(:agent) do
      Class.new(model) do
        plugin :agent do |agent|
          agent.set model: "gpt-5.4-mini",
                    tracer: proc { LLM::Tracer.logger(llm, io: StringIO.new) }
        end

        private

        def set_provider
          LLM.openai(key: "secret")
        end
      end
    end

    it "resolves the tracer from the block" do
      expect(record.unwrap!.tracer).to be_a(LLM::Tracer::Logger)
    end
  end

  include_examples "a persisted agent record"

  context "with a live OpenAI completion",
          vcr: {cassette_name: "openai/chat/completion_contract"} do
    let(:agent) do
      Class.new(model) do
        plugin(:agent, tracer: -> { LLM::Tracer.logger(llm, io: StringIO.new) }) do |agent|
          agent.model "gpt-4.1"
        end

        private

        def set_provider
          LLM.openai(key: "secret")
        end
      end
    end

    let(:record) { agent.create }

    it "persists the returned messages" do
      result = record.talk("Hello, world!")
      expect(result).to be_a(LLM::Response)
      expect(reload_record.call(record).messages.last).to be_a(LLM::Message)
      expect(reload_record.call(record).messages.last.content).not_to be_empty
    end

    context "with PostgreSQL jsonb storage" do
      before do
        reason = LLM::Test::Harness.postgres_unavailable_reason
        skip reason if reason
      end

      let(:model) do
        LLM::Test::Harness.build_sequel_model(
          :spec_sequel_agents_jsonb,
          adapter: :postgres,
          jsonb: true
        )
      end
      let(:agent) do
        Class.new(model) do
          plugin :agent, format: :jsonb do |agent|
            agent.model "gpt-4.1"
          end

          private

          def set_provider
            LLM.openai(key: "secret")
          end
        end
      end

      it "persists structured response data" do
        record.talk("Hello, world!")
        expect(reload_record.call(record)[:data]).to respond_to(:fetch)
        expect(reload_record.call(record).messages.last.content).not_to be_empty
      end
    end
  end
end
