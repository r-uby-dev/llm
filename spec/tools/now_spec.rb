# frozen_string_literal: true

require "setup"
require "llm/tools/now"

RSpec.describe LLM::Tool::Now do
  let(:tool) { described_class.new }

  describe ".function" do
    let(:params) { described_class.function.params }

    it "names the tool" do
      expect(described_class.name).to eq("now")
    end

    it "defines the local param" do
      expect(params.properties[:local]).to be_a(LLM::Schema::Boolean)
    end

    it "defaults local to false" do
      expect(params.properties[:local].default).to eq(false)
    end
  end

  describe "#call" do
    around do |example|
      tz = ENV["TZ"]
      ENV["TZ"] = "America/New_York"
      example.run
    ensure
      ENV["TZ"] = tz
    end

    it "returns the time in UTC by default" do
      expect(tool.call[:now]).to be_within(5).of(Time.now.utc)
    end

    it "returns the time in UTC when local is false" do
      expect(tool.call(local: false)[:now]).to be_within(5).of(Time.now.utc)
    end

    it "returns local time when local is true" do
      expect(tool.call(local: true)[:now]).to be_within(5).of(Time.now)
    end

    it "returns a UTC time when local is false" do
      expect(tool.call(local: false)[:now]).to be_utc
    end

    it "returns a local time when local is true" do
      expect(tool.call(local: true)[:now]).not_to be_utc
    end
  end
end
