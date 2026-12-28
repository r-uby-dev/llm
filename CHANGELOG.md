> Changelog <br>
> [r.uby.dev](https://r.uby.dev) project

This file covers the unreleased series. <br> 
Older releases: see [changelog/](changelog/).

## What's next

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `llm.rb models.dev:download` | `llm.rb update-data` |

### LLM::Context

* **context: a reply is stored under the assistant role** <br>
  [`LLM::Context#talk`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#talk-instance_method)
  pinned the reply it stored with `LLM::Message.role`, which returns the tool
  role when the message it is given carries one, so an endpoint that replied
  with `role: "tool"` and plain text wrote a tool-role message into the
  conversation. The reply is built with the provider's assistant role now,
  whatever role the endpoint names.

* **context: a restored `tool` role survives only with a tool return** <br>
  [`LLM::Context#deserialize`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#deserialize-instance_method)
  restored a saved message under the tool role when the payload named it, so a
  plain-text message a saved context held as `tool` came back under a role the
  runtime reads tool returns from. A message that names the tool role and holds
  no `LLM::Function::Return` is restored as the provider's assistant role now,
  while one that holds a tool return keeps the tool role it was saved with.

### LLM::Tool

* **tools: add `LLM::Tool::InternetAddress`** <br>
  [`LLM::Tool::InternetAddress`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/InternetAddress.html)
  (`internet-address`) returns a hash that holds the internet-facing `IP` address
  of the machine an agent runs on and an `IsTor` boolean that tells whether that
  address is a Tor exit node, as `check.torproject.org` reports both, so an agent
  that reaches the internet through Tor can be told that it does. A response that
  is not a `200` raises
  [`LLM::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/Error.html).

* **tools: add `LLM::Tool::Filter`** <br>
  [`LLM::Tool::Filter`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html)
  mixes `#only` and `#except` into an array of tools, so a toolset names the tools
  it wants instead of spelling out their classes. `#only` returns the tools whose
  name matches a name or a `Regexp`, and `#except` returns the tools whose name
  does not. The tools come back in the order they were defined, and a select
  returns an array that is itself extended with the module, so selects chain:
  `LLM::Tool.subclasses.only(/-file/).except("write-file")`.

* **tools: a tool list is extended with `LLM::Tool::Filter`** <br>
  [`LLM::Tool.subclasses`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#subclasses-class_method)
  and
  [`LLM::Tool.registry`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#registry-class_method)
  return an array extended with `LLM::Tool::Filter`, and so do the namespace
  helpers
  [`LLM::Tool.unix`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#unix-class_method),
  [`LLM::Tool.git`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#git-class_method),
  [`LLM::Tool.rubylang`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#rubylang-class_method)
  and
  [`LLM::Tool.freebsd`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#freebsd-class_method),
  so the builtin tools are narrowed or trimmed by name without being mapped over
  by hand.

* **tools: `#only` and `#except` match an instance of a tool** <br>
  [`LLM::Tool::Filter#only`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html#only-instance_method)
  and
  [`LLM::Tool::Filter#except`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html#except-instance_method)
  compare the name of a tool's class when the array holds an instance rather than
  a class, so a list of the tools an agent was given - which are instances - is
  filtered by name the way a list of classes is.

### LLM::MCP

* **mcp: the tool list is extended with `LLM::Tool::Filter`** <br>
  [`LLM::MCP#tools`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP.html#tools-instance_method)
  returns an array extended with
  [`LLM::Tool::Filter`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html),
  so the tools a server lists are narrowed with `#only` or trimmed with `#except`
  before they are handed to an agent.

### LLM::A2A

* **a2a: the tool list is extended with `LLM::Tool::Filter`** <br>
  [`LLM::A2A#skills`](https://r.uby.dev/api-docs/llm.rb/LLM/A2A.html#skills-instance_method)
  (aliased as `#tools`) returns an array extended with
  [`LLM::Tool::Filter`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html),
  so the skills an agent card lists are narrowed with `#only` or trimmed with
  `#except` before they are handed to an agent.

### ORM

* **orm: add `#user?`, `#system?` and `#assistant?`** <br>
  [`LLM::ActiveRecord::Message`](https://r.uby.dev/api-docs/llm.rb/LLM/ActiveRecord/Message.html)
  returns true from `#user?`, `#system?` and `#assistant?` when a row holds a
  message of that role, and each predicate delegates to the
  [`LLM::Message`](https://r.uby.dev/api-docs/llm.rb/LLM/Message.html) that
  `unwrap!` builds, the way `tool_call?` and `tool_return?` already do, so a
  row of the derived view is filtered by role without being unwrapped first.

### LLM::TrustedRouter

* **providers: add the TrustedRouter provider** <br>
  [`LLM::TrustedRouter`](https://r.uby.dev/api-docs/llm.rb/LLM/TrustedRouter.html)
  talks to TrustedRouter through its OpenAI-compatible API, and
  [`LLM.trustedrouter`](https://r.uby.dev/api-docs/llm.rb/LLM.html#trustedrouter-class_method)
  builds one. It subclasses `LLM::OpenAI` with the host
  `api.trustedrouter.com` and the base path `/v1`, takes its key from
  `TRUSTEDROUTER_API_KEY` when none is given, and returns
  `trustedrouter/auto` from `#default_model` and
  `openai/text-embedding-3-small` from `#embed`. The endpoints it
  does not speak - `#files`, `#images`, `#audio`, `#moderations` and
  `#vector_stores` - raise `NotImplementedError`, and its model metadata
  ships in `data/trustedrouter.json` for the registry.

### LLM::Google

* **google: the thinking tokens a reply spent count as output** <br>
  [`LLM::Google`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html) returned
  `candidatesTokenCount` alone from
  [`LLM::Contract::Completion#output_tokens`](https://r.uby.dev/api-docs/llm.rb/LLM/Contract/Completion.html#output_tokens-instance_method),
  where the endpoint reports the thoughts a reply wrote in
  `thoughtsTokenCount` and counts the two separately in `totalTokenCount`.
  [`LLM::Cost`](https://r.uby.dev/api-docs/llm.rb/LLM/Cost.html) subtracts
  `reasoning_tokens` from `output_tokens` (`lib/llm/cost.rb:30`), so a reply
  that thought was priced below the output it wrote, and could come out
  negative. `#output_tokens` returns the candidates plus the thoughts now,
  and `#total_tokens` still returns `totalTokenCount`.

* **google: cached prompt tokens come from `cachedContentTokenCount`** <br>
  `#cache_read_tokens` returned `0`, where the endpoint reports the prompt
  tokens it served from its cache in `cachedContentTokenCount`, so a reply
  that hit the cache was priced as if every input token were new: the cost
  breakdown charges `input_tokens - cache_read_tokens` at the input rate
  (`lib/llm/cost.rb:31`) and charges the cached count at the cache rate from
  the same field now.

### LLM::Ollama

* **ollama: a stream keeps the thinking and tool calls of later chunks** <br>
  [`LLM::Ollama`](https://r.uby.dev/api-docs/llm.rb/LLM/Ollama.html) asks for
  a stream by default, and after the first chunk its parser appended
  `content` alone, so a `thinking` or a `tool_calls` that arrived in a later
  chunk was lost: a model that thought, or wrote text, before it called a
  tool ended the turn with no tool call at all. Each chunk merges its
  `thinking` and appends its `tool_calls` now, the NDJSON fallback in the
  response adapter merges them the same way, and
  [`LLM::Stream#on_tool_call`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html#on_tool_call-instance_method)
  is called for every tool call a chunk carries.

### CLI

* **cli: add the `console` command** <br>
  `llm.rb console` talks to an agent, and the console runs as its own
  `libexec/llm-console` script that the executable spawns, the way
  `llm.rb eval` already does, so the executable keeps the command dispatch
  and the help alone. A run that names no command stays the console, and the
  exit status the console returns is the exit status of `llm.rb`.

* **cli: recognize `--help` and `--version`** <br>
  The executable reads `--help` and `--version` beside the `-h` and `-v` it
  read before, and prints its help or its version and exits 0 for either
  spelling.

* **cli: a command prints its own options with `-h` or `--help`** <br>
  `llm.rb eval -h` prints what the command takes - the provider, the model
  and `--samples` - where the `-h` was read as a path and handed to a run,
  and `llm.rb update-data -h` prints its usage and the one option it takes,
  where the `-h` was ignored and the registry was downloaded. An argument
  `update-data` does not know prints its usage and exits 1 now, where it was
  ignored before.

* **cli: `models.dev:download` is removed** <br>
  `llm.rb update-data` is the only name the registry download has now: the
  `models.dev:download` alias that shipped beside it is gone, and the old
  name reaches the console, which warns that the option is unknown and exits
  1.

