# frozen_string_literal: true

require "setup"
require "tmpdir"
require "llm/console"

RSpec.describe LLM::Console::Stream do
  let(:llm) { LLM.openai(key: "test") }
  let(:agent) { LLM::Agent.new(llm) }
  let(:dir) { Dir.mktmpdir }
  let(:path) { File.join(dir, "session.json") }
  let(:console) { LLM::Console.new(agent:, path:) }
  let(:stream) { console.stream }

  after { FileUtils.remove_entry(dir) }

  describe "#on_step" do
    before { console }

    it "writes the session when a request completes" do
      expect { stream.on_step(nil, nil) }
        .to change { LLM.json.load(File.binread(path)) }.from({})
    end

    context "when the session cannot be written" do
      before { allow(agent).to receive(:save).and_raise(IOError) }

      it "swallows the failure" do
        expect { stream.on_step(nil, nil) }.not_to raise_error
      end
    end

    context "when the console was given no path" do
      let(:console) { LLM::Console.new(agent:) }

      it "does not raise" do
        expect { stream.on_step(nil, nil) }.not_to raise_error
      end
    end
  end
end
