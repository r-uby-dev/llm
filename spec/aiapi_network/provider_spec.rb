# frozen_string_literal: true

require "setup"

RSpec.describe "LLM::AIAPINetwork" do
  subject(:provider) { LLM.aiapi_network(key: "TOKEN") }

  let(:response_body) do
    JSON.dump(
      id: "chatcmpl-test",
      object: "chat.completion",
      created: 0,
      model: "deepseek-v4.1-flash",
      choices: [{index: 0, message: {role: "assistant", content: "pong"}, finish_reason: "stop"}],
      usage: {prompt_tokens: 1, completion_tokens: 1, total_tokens: 2}
    )
  end

  it "builds the AI API provider with its API defaults" do
    expect(provider).to be_a(LLM::Provider)
    expect(provider.name).to eq(:aiapi_network)
    expect(provider.default_model).to eq("deepseek-v4.1-flash")
    expect(provider.instance_variable_get(:@host)).to eq("api.aiapi.network")
    expect(provider.instance_variable_get(:@base_path)).to eq("/v1")
  end

  it "reads the key from AIAPI_NETWORK_API_KEY" do
    stub_const("ENV", {"AI_API_KEY" => "OTHER", "AIAPI_NETWORK_API_KEY" => "TOKEN"})
    request = stub_request(:post, "https://api.aiapi.network/v1/chat/completions")
      .with(headers: {"Authorization" => "Bearer TOKEN"})
      .to_return(status: 200, headers: {"Content-Type" => "application/json"}, body: response_body)

    LLM.aiapi_network.complete("ping")

    expect(request).to have_been_requested.once
  end

  it "sends chat completions" do
    request = stub_request(:post, "https://api.aiapi.network/v1/chat/completions")
      .with(
        headers: {"Authorization" => "Bearer TOKEN"},
        body: hash_including("model" => "deepseek-v4.1-flash")
      )
      .to_return(status: 200, headers: {"Content-Type" => "application/json"}, body: response_body)

    response = provider.complete("ping")

    expect(request).to have_been_requested.once
    expect(response.content).to eq("pong")
  end

  it "lists the models that AI API serves" do
    request = stub_request(:get, "https://api.aiapi.network/v1/models?")
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: JSON.dump(
          data: [
            {id: "deepseek-v4.1-flash", object: "model", created: 0, type: "text", context_length: 1048576},
            {id: "glm-5.3-flash", object: "model", created: 0, type: "text", context_length: 1048576}
          ]
        )
      )

    models = provider.models.all

    expect(request).to have_been_requested.once
    expect(models.map(&:id)).to eq(["deepseek-v4.1-flash", "glm-5.3-flash"])
  end

  it "does not expose the files API" do
    expect { provider.files }.to raise_error(NotImplementedError)
  end
end
