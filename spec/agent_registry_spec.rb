# frozen_string_literal: true

require "setup"

RSpec.describe LLM::Agent::Registry do
  subject(:registry) { described_class.new }

  let(:row) { double(id: "a-row-id") }
  let(:agent) { double(record: row, id: "an-agent-id") }

  describe "an agent that is running" do
    before { registry.enter(agent) }

    it "is found by the agent" do
      expect(registry.find(agent:)).to equal(agent)
    end

    it "is found by its record's id" do
      expect(registry.find(id: "a-row-id")).to equal(agent)
    end

    it "is not also found by its own id" do
      expect(registry.find(id: "an-agent-id")).to be_nil
    end
  end

  describe "an agent that was built around no record" do
    let(:agent) { double(record: nil, id: "an-agent-id") }

    before { registry.enter(agent) }

    it "is found by its own id" do
      expect(registry.find(id: "an-agent-id")).to equal(agent)
    end
  end

  describe "an agent whose turn is over" do
    before do
      registry.enter(agent)
      registry.exit(agent)
    end

    it "is not found" do
      expect(registry.find(agent:)).to be_nil
    end
  end

  describe "an agent that never registered" do
    it "is not found" do
      expect(registry.find(agent:)).to be_nil
    end
  end

  describe "naming a turn by nothing" do
    it "is refused" do
      expect { registry.find }.to raise_error(ArgumentError)
    end
  end

  describe "naming a turn by both" do
    it "is refused" do
      expect { registry.find(agent:, id: "a-row-id") }.to raise_error(ArgumentError)
    end
  end

  describe "an agent whose record id is an Integer" do
    let(:row) { double(id: 1) }

    before { registry.enter(agent) }

    it "is found by the String a route param always is" do
      expect(registry.find(id: "1")).to equal(agent)
    end
  end

  describe "two agents whose records share an id but not a class" do
    let(:agent) { double(record: Struct.new(:id).new(1), id: "agent-a") }
    let(:other) { double(record: Struct.new(:id).new(1), id: "agent-b") }

    before do
      registry.enter(agent)
      registry.enter(other)
    end

    it "keeps both turns registered" do
      expect(registry.find(agent:)).to equal(agent)
      expect(registry.find(agent: other)).to equal(other)
    end

    it "answers a bare id with the first turn registered" do
      expect(registry.find(id: 1)).to equal(agent)
      expect(registry.find(id: "1")).to equal(agent)
    end

    it "leaves the first turn reachable when the second one's turn ends" do
      registry.exit(other)
      expect(registry.find(agent:)).to equal(agent)
      expect(registry.find(id: 1)).to equal(agent)
      expect(registry.find(id: "1")).to equal(agent)
    end
  end

  describe "a second agent registered under one identity" do
    let(:second) { double(record: double(id: "a-row-id"), id: "another-agent-id") }

    before do
      registry.enter(agent)
      registry.enter(second)
      registry.exit(agent)
    end

    it "is left alone by the first one's exit" do
      expect(registry.find(id: "a-row-id")).to equal(second)
    end
  end
end
