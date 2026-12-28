# frozen_string_literal: true

require "setup"
require "llm/providers/ollama"

RSpec.describe LLM::Protocol::Ollama::StreamParser do
  let(:stream) do
    Class.new(LLM::Stream) do
      attr_reader :calls

      def initialize
        @calls = []
      end

      def on_tool_call(fn)
        @calls << fn
      end
    end.new
  end

  let(:message) { parser.body["message"] }
  let(:tool_call) { {"function" => {"name" => "weather", "arguments" => {"city" => "Paris"}}} }

  subject(:parser) { described_class.new(stream) }

  after { parser.free }

  before { stream.extra[:tracer] = LLM::Tracer::Null.new(LLM.ollama(key: nil)) }
  before { stream.extra[:model] = "qwen3:latest" }

  def parse!(message, done: false)
    message = {"role" => "assistant", "content" => +""}.merge(message)
    parser.parse!({"message" => message, "done" => done})
  end

  describe "a tool call sent after the first chunk" do
    before do
      parse!({"content" => +"Checking."})
      parse!({"tool_calls" => [tool_call]})
      parse!({}, done: true)
    end

    it "is kept on the message" do
      expect(message["tool_calls"]).to eq([tool_call])
    end

    it "keeps the content" do
      expect(message["content"]).to eq("Checking.")
    end

    it "is emitted to the stream" do
      expect(stream.calls.map(&:arguments)).to eq([{"city" => "Paris"}])
    end
  end

  describe "thinking sent across chunks" do
    before do
      parse!({"thinking" => +"Let me "})
      parse!({"thinking" => +"think."})
      parse!({}, done: true)
    end

    it "is concatenated" do
      expect(message["thinking"]).to eq("Let me think.")
    end
  end

  describe "a non-streamed NDJSON body" do
    let(:raw) do
      [
        {"message" => {"role" => "assistant", "content" => "", "thinking" => "Let me "}},
        {"message" => {"role" => "assistant", "content" => "", "thinking" => "think."}},
        {"message" => {"role" => "assistant", "content" => "", "tool_calls" => [tool_call]}},
        {"message" => {"role" => "assistant", "content" => ""}, "done" => true}
      ].map { LLM.json.dump(it) }.join("\n")
    end

    let(:body) do
      response = LLM::Response.new(Struct.new(:body).new(raw))
      LLM::Protocol::Ollama::ResponseAdapter.adapt(response).body
    end

    it "keeps tool calls and thinking from later lines" do
      expect(body.message.tool_calls.size).to eq(1)
      expect(body.message.thinking).to eq("Let me think.")
    end
  end
end
