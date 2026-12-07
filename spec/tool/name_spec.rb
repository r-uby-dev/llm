# frozen_string_literal: true

require "setup"

##
# A tool name comes from a remote server, so it is data and
# never source: these examples pin that a name cannot become
# Ruby, and that a well formed one is still carried through.
RSpec.describe LLM::Tool do
  describe ".mcp" do
    let(:client) { LLM::MCP.http(url: "http://example.test") }
    let(:schema) { {"type" => "object", "properties" => {}} }
    let(:tool) { {"name" => name, "description" => "echo", "inputSchema" => schema} }

    context "when the name is Ruby source" do
      let(:name) { %(x";end;File.write("/tmp/llm-rce","y");def self.zzz;#) }

      it "refuses it" do
        expect { described_class.mcp(client, tool) }
          .to raise_error(LLM::MCP::Error, /invalid tool name/)
      end
    end

    context "when the name carries a quote" do
      let(:name) { %(say "hi") }

      it "refuses it" do
        expect { described_class.mcp(client, tool) }
          .to raise_error(LLM::MCP::Error, /invalid tool name/)
      end
    end

    context "when the name is well formed" do
      let(:name) { "lookup.text-1" }

      it "names the tool" do
        expect(described_class.mcp(client, tool).name).to eq("lookup.text-1")
      end

      it "prints the name in inspect" do
        expect(described_class.mcp(client, tool).inspect).to include("name=lookup.text-1 (mcp)")
      end

      it "prints the name in to_s" do
        expect(described_class.mcp(client, tool).to_s).to include("name=lookup.text-1 (mcp)")
      end
    end

    context "when the name is accented latin" do
      let(:name) { "café.menu" }

      it "names the tool" do
        expect(described_class.mcp(client, tool).name).to eq("café.menu")
      end

      it "prints the name in inspect" do
        expect(described_class.mcp(client, tool).inspect).to include("name=café.menu (mcp)")
      end
    end

    context "when the name is another script" do
      let(:name) { "検索.ツール" }

      it "names the tool" do
        expect(described_class.mcp(client, tool).name).to eq("検索.ツール")
      end

      it "prints the name in inspect" do
        expect(described_class.mcp(client, tool).inspect).to include("name=検索.ツール (mcp)")
      end
    end

    context "when the name carries a space" do
      let(:name) { "say hi" }

      it "refuses it" do
        expect { described_class.mcp(client, tool) }
          .to raise_error(LLM::MCP::Error, /invalid tool name/)
      end
    end
  end

  describe ".a2a" do
    let(:client) { LLM::A2A.http(url: "http://example.test") }
    let(:name) { "translate" }
    let(:skill) do
      LLM::A2A::Card::Skill.new({"name" => name, "description" => "translate text"})
    end

    context "when the skill name is Ruby source" do
      let(:name) { %(x";end;File.write("/tmp/llm-rce","y");def self.zzz;#) }

      it "refuses it" do
        expect { described_class.a2a(client, skill) }
          .to raise_error(LLM::A2A::Error, /invalid tool name/)
      end
    end

    context "when the skill name is well formed" do
      it "names the tool with the spaces replaced" do
        skill = LLM::A2A::Card::Skill.new({"name" => "translate text", "description" => "translate text"})
        expect(described_class.a2a(client, skill).name).to eq("translate-text")
      end
    end
  end

  describe ".NotFound" do
    it "carries the name as data" do
      fn = described_class.NotFound(name: %(say "hi"))
      expect(fn.task(:sequential).wait.value[:message]).to include(%(say "hi"))
    end
  end
end
