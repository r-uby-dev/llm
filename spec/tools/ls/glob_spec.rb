# frozen_string_literal: true

require "setup"
require "tmpdir"
require "llm/tools/ls"

RSpec.describe LLM::Tool::Ls do
  let(:tool) { described_class.new }
  let(:dir) { Dir.mktmpdir }
  let(:glob) { "*" }

  before do
    File.write(File.join(dir, "one.rb"), "x")
    File.write(File.join(dir, "two.txt"), "x")
  end

  after { FileUtils.remove_entry(dir) }

  describe "#call" do
    subject(:result) { tool.call(path: dir, glob:) }

    it "lists the entries that match" do
      expect(result[:entries].map { File.basename(_1) }).to contain_exactly("one.rb", "two.txt")
    end

    it "is not truncated" do
      expect(result[:truncated]).to be(false)
    end

    context "when more entries match than the limit" do
      before { stub_const("LLM::Tool::Ls::LIMIT", 1) }

      it "is truncated" do
        expect(result[:truncated]).to be(true)
      end
    end

    context "when the glob is a brace group" do
      let(:glob) { "{one,two}*" }

      it "refuses it" do
        expect { result }.to raise_error(/brace group/)
      end
    end

    context "when the glob names billions of paths" do
      let(:glob) { "{#{("a".."z").to_a.join(",")}}" * 6 + "*.rb" }

      it "refuses it before walking the directory" do
        expect { result }.to raise_error(/brace group/)
      end
    end
  end
end
