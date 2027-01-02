# frozen_string_literal: true

require "setup"

RSpec.describe LLM::Registry do
  registry_files = Dir[File.join(__dir__, "..", "data", "*.json")]
  names = registry_files.map { File.basename(_1, ".json") }.sort

  let(:providers) { names }
  let(:registry) { LLM::Registry.for(provider) }

  shared_examples "a registry" do
    it "lists at least one model" do
      expect(registry.keys).not_to be_empty
    end

    it "resolves the limits of every model it lists" do
      expect(registry.keys.map { registry.limit(model: _1) })
        .to all(be_a(LLM::Object))
    end

    it "resolves the modalities of every model it lists" do
      expect(registry.keys.map { registry.modalities(model: _1) })
        .to all(be_a(LLM::Object))
    end

    it "resolves the cost of every model it lists" do
      expect(registry.keys.map { registry.cost(model: _1) })
        .to all(be_a(LLM::Object).or be_nil)
    end

    it "returns every model as an LLM::Registry::Model" do
      expect(registry.models).to all(be_a(LLM::Registry::Model))
    end

    it "returns the ids that #keys returns" do
      expect(registry.models.map(&:id)).to match_array(registry.keys)
    end

    it "raises LLM::NoSuchModelError for a model it does not list" do
      expect { registry.cost(model: "no-such-model") }
        .to raise_error(LLM::NoSuchModelError)
    end
  end

  names.each do |name|
    context "when given #{name}" do
      let(:provider) { name }

      include_examples "a registry"
    end
  end

  describe "#cost" do
    let(:provider) { providers.first }

    it "falls back to the base model when the id carries a date suffix" do
      model = registry.keys.first
      expect(registry.cost(model: "#{model}-2025-01-01")).to eq(registry.cost(model:))
    end
  end

  describe "#env" do
    let(:provider) { providers.first }

    it "returns the variables the registry reads from" do
      expect(registry.env).to all(be_a(String))
    end
  end

  describe "the default model of a provider" do
    let(:llm) { LLM.public_send(provider, key: "TOKEN") }
    let(:registry) { LLM::Registry.for(provider) }

    %i[aiapi_network hanzo trustedrouter].each do |name|
      context "when given #{name}" do
        let(:provider) { name }

        it "resolves in the registry" do
          expect(registry.limit(model: llm.default_model).context).to be_a(Integer)
        end
      end
    end
  end

  describe LLM::Registry::Model do
    let(:models) do
      names.flat_map { LLM::Registry.for(_1.to_sym).models }
    end

    let(:priced) do
      described_class.new(
        LLM::Object.from(
          id: "priced",
          cost: LLM::Object.from(input: 1.0, output: 2.0),
          modalities: LLM::Object.from(input: %w[text pdf], output: %w[text])
        )
      )
    end

    let(:unpriced) { described_class.new(LLM::Object.from(id: "unpriced")) }

    let(:tts) do
      described_class.new(
        LLM::Object.from(
          id: "tts",
          modalities: LLM::Object.from(input: %w[text], output: %w[audio])
        )
      )
    end

    it "exposes a display name for every model in every registry" do
      expect(models.map(&:name)).to all(be_a(String))
    end

    it "exposes the context window for every model in every registry" do
      expect(models.map(&:context_window)).to all(be_a(Integer).or be_nil)
    end

    it "exposes the input and output costs" do
      expect(models.map(&:input_cost)).to all(be_a(Numeric).or be_nil)
    end

    it "exposes the id every model in every registry" do
      expect(models.map(&:id)).to all(be_a(String))
    end

    it "orders a cheaper model before a more expensive one" do
      expect(priced).to be < described_class.new(
        LLM::Object.from(id: "dearer", cost: LLM::Object.from(input: 2.0, output: 3.0))
      )
    end

    it "sorts unpriced models after priced ones" do
      expect(priced).to be < unpriced
    end

    it "identifies a text LLM from both directions" do
      expect(priced.text?).to be(true)
    end

    it "excludes generation models from text?" do
      expect(tts.text?).to be(false)
    end

    it "reports a modality supported on either side" do
      expect(priced.pdf?).to be(true)
    end

    it "distinguishes input from output support" do
      expect(priced.input?("pdf")).to be(true)
    end

    it "distinguishes output support from input support" do
      expect(priced.output?("pdf")).to be(false)
    end

    it "identifies at least one text model in the registries" do
      expect(models.any?(&:text?)).to be(true)
    end
  end
end
