# frozen_string_literal: true

require "setup"
require "llm/mcp"

RSpec.describe LLM::MCP::Transport::HTTP do
  let(:url) { "http://localhost:8931/mcp" }
  let(:transport) { described_class.new(url:) }

  before { transport.start }
  after { transport.stop }

  def frame(id, method, params = {})
    {jsonrpc: "2.0", id:, method:, params:}
  end

  def initialized
    {status: 200,
     headers: {"content-type" => "application/json", "mcp-session-id" => "da90a25e"},
     body: LLM.json.dump(frame(0, "initialize"))}
  end

  def accepted
    {status: 202, headers: {"content-type" => "application/json"}, body: ""}
  end

  describe "#write" do
    it "keeps the session id the server assigns" do
      stub_request(:post, url).to_return(initialized, accepted)
      transport.write(frame(0, "initialize"))
      transport.write({jsonrpc: "2.0", method: "notifications/initialized", params: {}})
      expect(a_request(:post, url).with(headers: {"Mcp-Session-Id" => "da90a25e"})).to have_been_made.once
    end

    it "sends no session id before the server has named one" do
      stub_request(:post, url).to_return(initialized)
      transport.write(frame(0, "initialize"))
      expect(a_request(:post, url).with { |req| req.headers.key?("Mcp-Session-Id") }).to_not have_been_made
    end

    it "starts a new session after it stops" do
      stub_request(:post, url).to_return(initialized, accepted, initialized)
      transport.write(frame(0, "initialize"))
      transport.write({jsonrpc: "2.0", method: "notifications/initialized", params: {}})
      transport.stop
      transport.start
      transport.write(frame(0, "initialize"))
      expect(a_request(:post, url).with { |req| req.headers["Mcp-Session-Id"] == "da90a25e" })
        .to have_been_made.once
    end

    it "puts the response body in the error" do
      body = {jsonrpc: "2.0", error: {code: -32000, message: "Server not initialized"}}
      stub_request(:post, url).to_return(
        status: 400,
        headers: {"content-type" => "application/json"},
        body: LLM.json.dump(body)
      )
      expect { transport.write(frame(1, "tools/list")) }
        .to raise_error(LLM::MCP::Error, /Server not initialized/)
    end

    context "when the body has already been read" do
      let(:raw) do
        double("response",
               code: "400",
               success?: false,
               body: LLM.json.dump({"jsonrpc" => "2.0", "error" => {"message" => "Server not initialized"}}))
      end
      let(:http) { double("transport", request: raw) }

      before do
        allow(raw).to receive(:[]).and_return(nil)
        allow(raw).to receive(:read_body).and_raise(IOError, "read_body called twice")
        allow(transport).to receive(:transport).and_return(http)
      end

      it "puts the response body in the error" do
        expect { transport.write(frame(1, "tools/list")) }
          .to raise_error(LLM::MCP::Error, /Server not initialized/)
      end
    end
  end
end
