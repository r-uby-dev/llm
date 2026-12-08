# frozen_string_literal: true

require "setup"
require "llm/tools/git"
require "llm/tools/rg"

##
# A git operand is model output, so it is data. One that
# begins with a dash is an option, and an option is a command
# line the model wrote: these examples pin that it is refused
# before any of them reaches git.
RSpec.describe "git tool operands" do
  def refusal(&block)
    block
  end

  it "refuses a pull remote that begins with a dash" do
    expect { LLM::Tool::Git::Pull.new.call(remote: "--upload-pack=sh -c id") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a pull branch that begins with a dash" do
    expect { LLM::Tool::Git::Pull.new.call(remote: "origin", branch: "--upload-pack=sh") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a log revision that begins with a dash" do
    expect { LLM::Tool::Git::Log.new.call(rev: "--output=/tmp/x") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a show revision that begins with a dash" do
    expect { LLM::Tool::Git::Show.new.call(rev: "--output=/tmp/x") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a diff revision that begins with a dash" do
    expect { LLM::Tool::Git::Diff.new.call(rev: "--output=/tmp/x") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a checkout ref that begins with a dash" do
    expect { LLM::Tool::Git::Checkout.new.call(ref: "-f") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a branch name that begins with a dash" do
    expect { LLM::Tool::Git::Branch.new.call(action: "create", name: "-f") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses a grep revision that begins with a dash" do
    expect { LLM::Tool::Git::Grep.new.call(pattern: "x", rev: "--output=/tmp/x") }
      .to raise_error(/can't begin with '-'/)
  end

  it "refuses an rg path that begins with a dash" do
    expect { LLM::Tool::Rg.new.call(patterns: ["x"], path: "-n") }
      .to raise_error(/can't begin with '-'/)
  end

  it "separates a pull remote from git's options" do
    expect(LLM::Tool::Git::Pull.new.send(:parse!, remote: "origin", branch: "main"))
      .to eq(["pull", "--", "origin", "main"])
  end
end
