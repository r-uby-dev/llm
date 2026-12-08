# frozen_string_literal: true

require "setup"
require "llm/tools/freebsd"

RSpec.describe LLM::Tool::FreeBSD::Service do
  let(:tool) { described_class.new }
  let(:result) { {ok: true, stdout: "sshd is running as pid 1234.\n", stderr: ""} }

  before do
    allow(tool).to receive(:exec).and_return(result)
  end

  describe ".function" do
    let(:params) { described_class.function.params }

    it "defines every param a script or a listing takes" do
      expect(params.properties.keys).to contain_exactly(
        "name", "command", "jail", "list", "enabled", "order", "restart_all",
        "env", "quiet", "verbose", "debug", "timeout", "max_bytes"
      )
    end

    it "defines the listing flags as booleans" do
      expect(params.properties[:list]).to be_a(LLM::Schema::Boolean)
    end

    it "defaults the timeout to 60 seconds" do
      expect(params.properties[:timeout].default).to eq(60)
    end

    it "defines env as an array of pairs" do
      expect(params.properties[:env]).to be_a(LLM::Schema::Array)
    end

    it "defaults env to an empty array" do
      expect(params.properties[:env].default).to eq([])
    end

    it "defaults the max bytes to the class setting" do
      expect(params.properties[:max_bytes].default).to eq(described_class.max_bytes)
    end
  end

  describe "#call" do
    it "asks one script for its status" do
      tool.call(name: "sshd", command: "status")
      expect(tool).to have_received(:exec).with(
        command: "service",
        arguments: ["sshd", "status"],
        timeout: 60,
        max_bytes: described_class.max_bytes
      )
    end

    it "starts a service that is not enabled with onestart" do
      tool.call(name: "sshd", command: "onestart")
      expect(tool).to have_received(:exec).with(hash_including(arguments: ["sshd", "onestart"]))
    end

    it "lists the scripts as -l" do
      tool.call(list: true)
      expect(tool).to have_received(:exec).with(hash_including(arguments: ["-l"]))
    end

    it "lists the enabled services as -e" do
      tool.call(enabled: true)
      expect(tool).to have_received(:exec).with(hash_including(arguments: ["-e"]))
    end

    it "lists every script in rcorder order as -r" do
      tool.call(order: true)
      expect(tool).to have_received(:exec).with(hash_including(arguments: ["-r"]))
    end

    it "restarts every enabled local service as -R" do
      tool.call(restart_all: true)
      expect(tool).to have_received(:exec).with(hash_including(arguments: ["-R"]))
    end

    it "passes the jail as -j" do
      tool.call(name: "sshd", command: "status", jail: "www")
      expect(tool).to have_received(:exec)
        .with(hash_including(arguments: ["-j", "www", "sshd", "status"]))
    end

    it "passes each env pair as -E" do
      tool.call(name: "sshd", command: "status", env: ["rc_conf_files=/etc/rc.conf"])
      expect(tool).to have_received(:exec)
        .with(hash_including(arguments: ["-E", "rc_conf_files=/etc/rc.conf", "sshd", "status"]))
    end

    it "passes debug, quiet and verbose as -d, -q and -v" do
      tool.call(name: "sshd", command: "status", debug: true, quiet: true, verbose: true)
      expect(tool).to have_received(:exec)
        .with(hash_including(arguments: ["-d", "-q", "-v", "sshd", "status"]))
    end

    it "forwards the timeout" do
      tool.call(name: "sshd", command: "status", timeout: 5)
      expect(tool).to have_received(:exec).with(hash_including(timeout: 5))
    end

    it "passes the max bytes" do
      tool.call(name: "sshd", command: "status", max_bytes: 100)
      expect(tool).to have_received(:exec).with(hash_including(max_bytes: 100))
    end

    it "returns the result as it is" do
      expect(tool.call(name: "sshd", command: "status")).to eq(result)
    end
  end

  describe "validation" do
    it "raises when a script is given without a command" do
      expect { tool.call(name: "sshd") }
        .to raise_error("a script needs a command, eg status or restart")
    end

    it "raises when a command is given without a script" do
      expect { tool.call(command: "status") }
        .to raise_error("a command needs a script, eg sshd")
    end

    it "raises when nothing is asked for" do
      expect { tool.call }
        .to raise_error("a script, list, enabled, order or restart_all is required")
    end

    it "raises when two listing modes are given" do
      expect { tool.call(list: true, enabled: true) }
        .to raise_error("list, enabled, order and restart_all are exclusive")
    end

    it "raises when a script is given with a listing mode" do
      expect { tool.call(name: "sshd", command: "status", list: true) }
        .to raise_error("a script can't be given with list, enabled, order or restart_all")
    end

    it "raises when the name is empty" do
      expect { tool.call(name: "", command: "status") }
        .to raise_error("name can't be empty")
    end

    it "raises when the name begins with a dash" do
      expect { tool.call(name: "-sshd", command: "status") }
        .to raise_error("a name can't begin with '-'")
    end

    it "raises when the name is a path" do
      expect { tool.call(name: "/etc/rc.d/sshd", command: "status") }
        .to raise_error("a name is an rc.d script, not a path")
    end

    it "raises when the command is not an rc.d command" do
      expect { tool.call(name: "sshd", command: "boot") }
        .to raise_error(/command must be one of/)
    end

    it "raises when the jail is empty" do
      expect { tool.call(name: "sshd", command: "status", jail: "") }
        .to raise_error("jail can't be empty")
    end

    it "raises when the jail begins with a dash" do
      expect { tool.call(name: "sshd", command: "status", jail: "-j") }
        .to raise_error("a jail can't begin with '-'")
    end

    it "raises when an env pair is not var=value" do
      expect { tool.call(name: "sshd", command: "status", env: ["rc_conf_files"]) }
        .to raise_error("an env pair must be var=value, eg rc_conf_files=/etc/rc.conf")
    end

    it "raises when env is given without a script" do
      expect { tool.call(list: true, env: ["rc_conf_files=/etc/rc.conf"]) }
        .to raise_error("env needs a script to run")
    end
    it "refuses LD_PRELOAD" do
      expect { tool.call(name: "sshd", command: "status", env: ["LD_PRELOAD=/tmp/x.so"]) }
        .to raise_error(/an env name must be one of/)
    end

    it "refuses PATH" do
      expect { tool.call(name: "sshd", command: "status", env: ["PATH=/tmp"]) }
        .to raise_error(/an env name must be one of/)
    end

    it "refuses IFS" do
      expect { tool.call(name: "sshd", command: "status", env: ["IFS=,"]) }
        .to raise_error(/an env name must be one of/)
    end

    it "refuses BASH_ENV" do
      expect { tool.call(name: "sshd", command: "status", env: ["BASH_ENV=/tmp/x"]) }
        .to raise_error(/an env name must be one of/)
    end

  end
end
