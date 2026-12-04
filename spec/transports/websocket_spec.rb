# frozen_string_literal: true

require "setup"

RSpec.describe LLM::Transport::WebSocket do
  subject(:ws) { described_class.new(host: "127.0.0.1", port: 1, ssl: false, timeout: 1, connect_timeout: 1) }

  describe "#close" do
    let(:socket) { double("socket") }

    before { ws.instance_variable_set(:@socket, socket) }

    it "closes the socket when the close frame can't be written" do
      allow(socket).to receive(:write).and_raise(Errno::EPIPE)
      expect(socket).to receive(:close)
      expect { ws.close }.not_to raise_error
      expect(ws.instance_variable_get(:@socket)).to be_nil
    end
  end
end
