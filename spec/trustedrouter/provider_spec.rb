# frozen_string_literal: true

require "setup"

RSpec.describe "LLM::TrustedRouter" do
  subject(:provider) { LLM.trustedrouter(key: "TOKEN") }

  let(:response_body) do
    JSON.dump(
      id: "chatcmpl-test",
      object: "chat.completion",
      created: 0,
      model: "trustedrouter/auto",
      choices: [{index: 0, message: {role: "assistant", content: "pong"}, finish_reason: "stop"}],
      usage: {prompt_tokens: 1, completion_tokens: 1, total_tokens: 2}
    )
  end

  it "builds the TrustedRouter provider with its API defaults" do
    expect(provider).to be_a(LLM::OpenAI)
    expect(provider.name).to eq(:trustedrouter)
    expect(provider.default_model).to eq("trustedrouter/auto")
    expect(provider.instance_variable_get(:@host)).to eq("api.trustedrouter.com")
    expect(provider.instance_variable_get(:@base_path)).to eq("/v1")
  end

  it "sends chat completions" do
    request = stub_request(:post, "https://api.trustedrouter.com/v1/chat/completions")
      .with(
        headers: {"Authorization" => "Bearer TOKEN"},
        body: hash_including("model" => "trustedrouter/auto")
      )
      .to_return(status: 200, headers: {"Content-Type" => "application/json"}, body: response_body)

    response = provider.complete("ping")

    expect(request).to have_been_requested.once
    expect(response.content).to eq("pong")
  end

  it "lists the models that TrustedRouter serves" do
    request = stub_request(:get, "https://api.trustedrouter.com/v1/models?")
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: JSON.dump(
          data: [
            {
              id: "deepseek/deepseek-v4-flash",
              name: "DeepSeek: DeepSeek V4 Flash 0423",
              created: 0,
              context_length: 1048576,
              architecture: {input_modalities: ["text"], output_modalities: ["text"]},
              pricing: {prompt: "0.00000009495", completion: "0.0000001899"}
            },
            {
              id: "trustedrouter/auto",
              name: "TrustedRouter Auto",
              created: 0,
              context_length: 1048576,
              architecture: {input_modalities: ["text", "image"], output_modalities: ["text"]},
              pricing: {prompt: "0.000000026375", completion: "0.00000007385"}
            }
          ]
        )
      )

    models = provider.models.all

    expect(request).to have_been_requested.once
    expect(models.map(&:id)).to eq(["deepseek/deepseek-v4-flash", "trustedrouter/auto"])
  end

  it "uses a TrustedRouter model ID for embeddings" do
    request = stub_request(:post, "https://api.trustedrouter.com/v1/embeddings")
      .with(body: hash_including("model" => "openai/text-embedding-3-small"))
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: JSON.dump(
          object: "list",
          model: "openai/text-embedding-3-small",
          data: [{object: "embedding", index: 0, embedding: [0.1, 0.2]}],
          usage: {prompt_tokens: 1, total_tokens: 1}
        )
      )

    response = provider.embed("ping")

    expect(request).to have_been_requested.once
    expect(response.embeddings).to eq([[0.1, 0.2]])
  end

  it "does not expose unsupported OpenAI APIs" do
    %i[files images audio moderations vector_stores].each do |api|
      expect { provider.public_send(api) }.to raise_error(NotImplementedError)
    end
  end
end
