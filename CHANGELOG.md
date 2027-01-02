> Changelog <br>
> [r.uby.dev](https://r.uby.dev) project

This file covers the v26 series. <br> 
Older releases: see [changelog/](changelog/).

## What's next

### LLM

* **core: add `LLM.settings`** <br>
  [`LLM.settings`](https://r.uby.dev/api-docs/llm.rb/LLM.html#settings-class_method)
  returns the [`LLM::Object`](https://r.uby.dev/api-docs/llm.rb/LLM/Object.html)
  that holds the defaults a process sets once (`lib/llm.rb:107`):
  `database_format`, `:string` by default, and `agent_options`, `{}` by
  default. `LLM.configure` sets both, so `it.settings.database_format =
  :jsonb` is the format a model stores a context in when it names none
  (`lib/llm/active_record/acts_as_agent.rb:92`), and
  `it.settings.agent_options = {concurrency: :async}` is the value an
  agent field falls back to when its class names none
  (`lib/llm/agent.rb:494`).

### LLM::Agent

* **agent: add a `metadata` slot** <br>
  [`LLM::Agent.metadata`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#metadata-class_method)
  sets a hash an application carries and llm.rb never reads, and a `Hash`
  it is given is wrapped in an
  [`LLM::Object`](https://r.uby.dev/api-docs/llm.rb/LLM/Object.html) so a
  key reads as a method (`lib/llm/agent.rb:396`). The slot is set with
  `set metadata: {tenant: "acme"}` or `LLM::Agent.new(llm, metadata:
  {tenant: "acme"})`, and
  [`LLM::Agent#metadata`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#metadata-instance_method)
  returns it from an agent - an empty object when none was set.

* **agent: an interrupt under a scheduler reaches the agent's fiber** <br>
  [`LLM::Agent#interrupt!`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#interrupt!-instance_method)
  raised
  [`LLM::Interrupt`](https://r.uby.dev/api-docs/llm.rb/LLM/Interrupt.html)
  on the agent's thread when the caller was another thread, so under a
  scheduler the raise landed on the thread an `Async::Reactor` runs in -
  taking the reactor, and the process with it, down - rather than on the
  fiber that was waiting on the socket. The fiber the turn recorded is the
  target whenever there is one (`lib/llm/agent/interrupt.rb:46`): a
  scheduler interrupts it with `fiber_interrupt`, whoever asks, and only
  an agent with no fiber falls back to a raise on the thread.

### LLM::Tool

* **tools: add `parameter!` and `parameter?`** <br>
  [`LLM::Tool.parameter!`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Param.html#parameter!-instance_method)
  declares a parameter and marks it required in one call, where a required
  parameter took `parameter` and a separate `required` call, and
  [`LLM::Tool.parameter?`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Param.html#parameter?-instance_method)
  is an alias of `parameter` that names a parameter a caller may omit
  (`lib/llm/tool/param.rb:62`). A tool writes `parameter! :path, String,
  "The filename or path"` and `parameter? :glob, String, "an optional glob
  pattern"` side by side, and the builtin tools declare every parameter with
  one of the two now.

* **tools: add `LLM::Tool::Now`** <br>
  [`LLM::Tool::Now`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Now.html)
  (`now`) returns a hash whose `:now` key holds the current time -
  `Time.now.utc` by default and `Time.now` when `local: true`. Its `#call`
  takes a `local` Boolean parameter that defaults to `false` and returns
  that hash (`lib/llm/tools/now.rb:10`).

### LLM::Function

* **function: an argument outside an enum is refused with a readable error** <br>
  [`LLM::Function#call`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html#call-instance_method)
  handed an argument to a tool unchecked against the values its
  [`LLM::Schema::Enum`](https://r.uby.dev/api-docs/llm.rb/LLM/Schema/Enum.html)
  names, so a value the enum does not list reached the tool and raised a
  `TypeError` that named neither the parameter nor the values it takes. Every
  argument that names an enum is checked before the tool runs now
  (`lib/llm/function.rb:576`), and a value outside the enum is returned as an
  `ArgumentError` that reads `provider must be one of: openai, google` - an
  error a model corrects from. A `nil` argument is left alone, and a value is
  matched as a string as well as it is given, so `"high"` meets an enum of
  symbols.

### LLM::Console

* **console: a table row that does not match the header width renders** <br>
  [`LLM::Console::Markdown`](https://r.uby.dev/api-docs/llm.rb/LLM/Console/Markdown.html)
  measured every row by the cell count of the header, so a row with fewer
  cells reached the width arithmetic with a `nil` and a row with more cells
  reached it with a column the header never reserved
  (`lib/llm/console/markdown.rb:282`). A row is padded with empty cells to the
  header's width now and the cells past it are dropped, so `| 1 |` under a two
  column header renders as `| 1 |  |` and `| 1 | 2 | 3 |` as `| 1 | 2 |`.

* **console: an agent's memory is saved at every step** <br>
  [`LLM::Console#save!`](https://r.uby.dev/api-docs/llm.rb/LLM/Console.html#save!-instance_method)
  is new (`lib/llm/console.rb:162`), and `LLM::Console::Stream#on_step`
  calls it for every step (`lib/llm/console/stream.rb:65`) - the
  [`LLM::Stream#on_step`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html#on_step-instance_method)
  callback that fires once per completed request in a turn. An agent's
  memory is written at every step now, where `LLM::Console#submit` wrote it
  once at the end of a turn, so a console or runtime crash or an error
  mid-turn loses no step already taken. `#save!` does nothing when the
  console names no path and swallows an error a write raises, and the
  `Thread.handle_interrupt` guard the end-of-turn write carried is gone
  with it.

### LLM::Provider

* **provider: a request that fails with a `SocketError` is retried** <br>
  [`LLM::Provider#retry_errors`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#retry_errors-instance_method)
  names `SocketError` now (`lib/llm/provider.rb:446`), so a request whose host
  name fails to resolve is retried up to the retry budget the way a timeout
  is, where it raised out of the request at once. Name resolution can fail
  and then recover - on a torified network especially - so a later attempt
  has a chance to succeed.

* **provider: add `LLM::Provider#context_window`** <br>
  [`LLM::Provider#context_window`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#context_window-instance_method)
  returns the context window a local provider was built with
  (`lib/llm/provider.rb:145`), and `nil` for a cloud-based provider, which
  takes no `context_window:` option. `LLM.ollama(context_window: 128_000)`
  and `LLM.llamacpp(context_window: 256_000)` each store the integer the
  server was started with - `num_ctx` on Ollama, `-c` / `--ctx-size` on
  llama-server (`lib/llm/providers/ollama.rb:33`,
  `lib/llm/providers/llamacpp.rb:30`) - so a model the registry sizes
  differently from the server it runs on is measured against the window it
  is really served.
  [`LLM::Context#context_window`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#context_window-instance_method)
  returns the provider's context window when it has one and the registry's
  limit when it has none (`lib/llm/context.rb:477`).

### LLM::AIAPINetwork

* **providers: add the AI API provider** <br>
  [`LLM::AIAPINetwork`](https://r.uby.dev/api-docs/llm.rb/LLM/AIAPINetwork.html)
  talks to AI API through its OpenAI-compatible API, and
  [`LLM.aiapi_network`](https://r.uby.dev/api-docs/llm.rb/LLM.html#aiapi_network-class_method)
  builds one (`lib/llm.rb:515`). It subclasses `LLM::Provider` with the
  host `api.aiapi.network` and the base path `/v1`, takes its key from
  `AIAPI_NETWORK_API_KEY` when none is given, and returns
  `deepseek-v4.1-flash` from `#default_model`. `#models` returns
  `LLM::OpenAI::Models.new(self)`, the live model list of the endpoint,
  and `#files`, the endpoint it does not speak, raises
  `NotImplementedError`. Its model metadata ships in
  `data/aiapi_network.json` for the registry, and `llm.rb update-data`
  refreshes that file from `aiapi.network/models.json` after the models.dev
  files because AI API is not on models.dev (`libexec/update-data:75`).

### CLI

* **cli: the console takes `-H HOST` and `-P PORT`** <br>
  `llm.rb console` reads `-H` and `-P` now (`libexec/llm-console:154`) and
  passes the host and the port to the provider it builds, so an ollama or
  llamacpp server on another machine is reached with `llm.rb console -p
  llamacpp -H 192.168.1.9 -P 8080` where the console could name neither
  before. A switch given no argument prints its message and exits 1, a port
  that is not a number does the same, and both are named in the help of
  `llm.rb` and `llm.rb console` (`bin/llm.rb:20`).

* **cli: the console takes `-C CONTEXT_WINDOW`** <br>
  `llm.rb console` reads `-C` now (`libexec/llm-console:172`) and gives the
  context window to the ollama or llamacpp provider it builds, so a console
  session against a local server is told the window that server serves -
  `llm.rb console -H 192.168.1.5 -P 8080 -C 128_000 -p llamacpp`. A `-C`
  with a provider that is not a local one prints `llm.rb: -C is only
  supported by local providers (ollama, llamacpp)` and exits 1, and a run
  that names no provider never infers one that is not local when `-C` is
  given (`libexec/llm-console:212`).

## v26.0.0

Changes since `v25.0.0`.

A chat dialect is a protocol object now: the chat completions, responses, Gemini
and Ollama dialects are `LLM::Protocol::*` objects a provider returns, `#mode`
became `#protocol` on a context and an agent, `LLM::OpenAI::Responses` is gone,
and eleven providers in the `LLM::Provider` section inherit `LLM::Provider` and
the completions protocol where they inherited `LLM::OpenAI`. The same section
removes the embedding, OCR, image, audio, moderation and vector store endpoints.
`LLM::Tool::Filter`, added across the `LLM::Tool`, `LLM::MCP` and `LLM::A2A`
sections, narrows a tool list with `#only` and `#except`, and the
`LLM::TrustedRouter` section adds a provider. A reasoning effort reaches a
request through the `LLM::Context`, `LLM::Agent`, `LLM::Protocol` and
`LLM::Registry` sections, `LLM::ErrorHandler` is the default error handler in
the `LLM` section, the `CLI` and `LLM::Console` sections add `llm.rb console`,
and the `LLM::Context` section reworks the role a reply and a restored message
are stored under.

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `llm.rb models.dev:download` | `llm.rb update-data` |
| `LLM::Context#mode`, `LLM::Agent#mode` | `LLM::Context#protocol`, `LLM::Agent#protocol` |
| `mode:` on a context or an agent | `protocol:` |
| `LLM::OpenAI::Responses` | `LLM::Protocol::Responses` |
| `llm.adapt_function(fn)` | `llm.completions.adapt_function(fn)`, or `#adapt_function` on the protocol the provider speaks |
| `llm.embed`, `llm.ocr` | both are removed |
| `llm.images`, `llm.audio`, `llm.moderations`, `llm.vector_stores` | all are removed |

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

* **context: `#protocol` replaces `#mode`** <br>
  [`LLM::Context#protocol`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#protocol-instance_method)
  returns the protocol a context talks through, and sets it when it is given
  one, where `#mode` was a reader alone. It is set by the `protocol:` option,
  which replaces `mode:`, and defaults to the `#default_protocol` of the
  provider (`lib/llm/context.rb:166`) rather than to `:responses` for OpenAI
  by name, so a Google context talks to Gemini and an Ollama context to Ollama
  without being told.

* **context: add the `effort` parameter** <br>
  [`LLM::Context#talk`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#talk-instance_method)
  sends the `effort` a context was given - `LLM::Context.new(llm, effort:
  "high")` - as the reasoning effort a request asks for, so a model that
  reasons is told how hard to reason. The effort is checked against the
  registry before the request leaves
  (`lib/llm/context/validator.rb:56`): a model the registry says does not
  reason raises
  [`LLM::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/Error.html), and so
  does an effort the model's `reasoning_options` does not list. A model the
  registry does not know is taken at its word, and the `effort` is dropped
  from the request body once the protocol has spelled it
  (`lib/llm/context.rb:647`).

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
  builds one. It subclasses `LLM::Provider` with the host
  `api.trustedrouter.com` and the base path `/v1`, takes its key from
  `TRUSTEDROUTER_API_KEY` when none is given, and returns
  `trustedrouter/auto` from `#default_model`. The endpoint it does not
  speak, `#files`, raises `NotImplementedError`, and its model metadata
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
  where the `-h` was ignored and the registry was downloaded.

* **cli: `update-data` rejects an argument it does not know** <br>
  `llm.rb update-data` prints its usage and exits 1 when it is given an
  argument it does not know, where the argument was ignored before.

* **cli: `models.dev:download` is removed** <br>
  `llm.rb update-data` is the only name the registry download has now: the
  `models.dev:download` alias that shipped beside it is gone, and the old
  name reaches the console, which warns that the option is unknown and exits
  1.

### LLM::Protocol

* **protocol: add `LLM::Protocol::Completions`** <br>
  [`LLM::Protocol::Completions`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Completions.html)
  is the chat completions protocol, and it is one object for every provider
  that speaks it. It is built from a provider and owns the dialect - the
  request body, the roles, the response shape - where each provider wrote its
  own. `#create` returns the `LLM::Response` of a completion,
  `#default_params` returns the parameters a context starts from, and
  `#adapt_function` returns the chat completions shape of a tool. A caller
  reaches it by name, so it does not have to know whose chat completions API
  it is talking to: `llm.completions.create("5 + 5 = X ?")`.

* **protocol: add `LLM::Protocol::Responses`** <br>
  [`LLM::Protocol::Responses`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Responses.html)
  is the responses API protocol, and
  [`LLM::OpenAI#responses`](https://r.uby.dev/api-docs/llm.rb/LLM/OpenAI.html#responses-instance_method)
  returns one where it returned a `LLM::OpenAI::Responses`. It keeps
  `#create`, `#get` and `#delete`, and returns `{store: false}` from
  `#default_params` (`lib/llm/protocol/responses.rb:112`), the parameters a
  context that talks through it starts from.

* **protocol: add `LLM::Protocol::Google`** <br>
  [`LLM::Protocol::Google`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Google.html)
  is the generateContent protocol, and
  [`LLM::Google#google`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html#google-instance_method)
  returns one. It shares the interface of a completions protocol - `#create`,
  `#default_params` and `#adapt_function` - and its `#create` builds the
  `contents` body and the generation config of a Gemini request, streaming it
  through `streamGenerateContent` when a stream is enabled.

* **protocol: add `LLM::Protocol::Ollama`** <br>
  [`LLM::Protocol::Ollama`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Ollama.html)
  is the chat protocol Ollama speaks, and
  [`LLM::Ollama#ollama`](https://r.uby.dev/api-docs/llm.rb/LLM/Ollama.html#ollama-instance_method)
  returns one. Its `#create` posts to `/api/chat` and returns the
  `LLM::Response` of the chat, and it asks for a stream unless the caller
  turns one off (`lib/llm/protocol/ollama.rb:89`).

* **protocol: `#effort_params` spells the effort a protocol takes** <br>
  [`LLM::Protocol::Completions#effort_params`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Completions.html#effort_params-instance_method)
  returns `{reasoning_effort: "high"}` for an effort, and
  [`LLM::Protocol::Responses#effort_params`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Responses.html#effort_params-instance_method)
  returns `{reasoning: {effort: "high"}}`, so the protocol a context talks
  through settles how an effort is spelled rather than the caller.
  `LLM::Protocol::Google#effort_params` and
  `LLM::Protocol::Ollama#effort_params` return `{}` - an empty hash means the
  protocol takes no effort yet (`lib/llm/protocol/google.rb:46`,
  `lib/llm/protocol/ollama.rb:43`).

### LLM::Provider

* **provider: a provider names the protocol it speaks** <br>
  [`LLM::Provider#default_protocol`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#default_protocol-instance_method)
  returns `:completions` (`lib/llm/provider.rb:180`), the protocol a provider
  speaks unless it says otherwise - OpenAI overrides it with `:responses`,
  Google with `:google` and Ollama with `:ollama` - and
  [`LLM::Provider#completions`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#completions-instance_method)
  returns the
  [`LLM::Protocol::Completions`](https://r.uby.dev/api-docs/llm.rb/LLM/Protocol/Completions.html)
  interface a provider speaks, built once for the provider.

* **provider: `#complete` delegates to the completions protocol** <br>
  [`LLM::Provider#complete`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#complete-instance_method)
  raised `NotImplementedError` where a provider implemented none of its own,
  and it returns `completions.create(prompt, params)` now
  (`lib/llm/provider.rb:152`), so every OpenAI-compatible provider implements
  no `#complete` of its own now.

* **provider: the embedding, OCR, image, audio, moderation and vector store
  endpoints are removed** <br>
  [`LLM::Provider`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html) no
  longer declares `#embed`, `#ocr`, `#images`, `#audio`, `#moderations` or
  `#vector_stores`, and no provider implements them, so a call to any of them
  raises `NoMethodError` where it raised `NotImplementedError` or returned a
  response. The interfaces behind them - the images, audio, moderation,
  vector store and embedding clients that providers exposed - are removed
  with them, while `#files` and `#models` remain.

* **provider: a provider no longer inherits the protocol it speaks** <br>
  [`LLM::Alibaba`](https://r.uby.dev/api-docs/llm.rb/LLM/Alibaba.html),
  `LLM::DeepInfra`, `LLM::DeepSeek`, `LLM::Hanzo`, `LLM::LlamaCpp`,
  `LLM::Mistral`, `LLM::Moonshot`, `LLM::OpenRouter`,
  [`LLM::TrustedRouter`](https://r.uby.dev/api-docs/llm.rb/LLM/TrustedRouter.html),
  `LLM::XAI` and `LLM::ZAI` subclass `LLM::Provider` now, where each of them
  inherited the chat completions request, the headers, the stream parser and
  the error handler of `LLM::OpenAI`. Each keeps its own host and base path,
  and XAI, LlamaCpp and ZAI take a `base_path:` of their own - `/v1`, `/v1`
  and `""` by default.

* **provider: `#models` is no longer inherited from `LLM::OpenAI`** <br>
  `LLM::XAI`, `LLM::LlamaCpp`, `LLM::TrustedRouter` and `LLM::DeepSeek` return
  their model list from a `#models` of their own now, where they inherited
  the OpenAI models interface, and `LLM::Alibaba`, `LLM::DeepInfra`,
  `LLM::Hanzo`, `LLM::Moonshot`, `LLM::OpenRouter` and `LLM::ZAI` raise
  `NotImplementedError` from it, the way a provider that names no models
  interface does (`lib/llm/provider.rb:212`).

### LLM::Agent

* **agent: `#protocol` replaces `#mode`** <br>
  [`LLM::Agent#protocol`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#protocol-instance_method)
  returns the protocol its context talks through, and `protocol` is a field
  of an agent, so `LLM::Agent.new(llm, protocol: :responses)` sets it the way
  `mode:` did. It is passed through as the symbol it is given rather than
  resolved as a method call, the way a symbol field is
  (`lib/llm/agent.rb:471`), so `:completions` stays `:completions`.

* **agent: add an `effort` field** <br>
  [`LLM::Agent.effort`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#effort-class_method)
  sets the reasoning effort an agent asks its context for, so
  `set effort: "high"` and `LLM::Agent.new(llm, effort: "high")` both reach
  the context the agent builds (`lib/llm/agent.rb:211`). The value is passed
  through as it is given rather than resolved as a method call, the way a
  symbol field is (`lib/llm/agent.rb:483`), so `:high` stays `:high`.

### LLM::Function

* **function: `#adapt` takes the protocol, not the provider** <br>
  [`LLM::Function#adapt`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html#adapt-instance_method)
  returns `dialect.adapt_function(self)` now (`lib/llm/function.rb:479`),
  where it returned `provider.adapt_function(self)`, so a function is shaped
  by the protocol its turn speaks rather than by the provider it runs
  through, and a provider that speaks two protocols shapes one tool two ways.

### LLM

* **runtime: add `LLM::ErrorHandler`** <br>
  [`LLM::ErrorHandler`](https://r.uby.dev/api-docs/llm.rb/LLM/ErrorHandler.html)
  is the error handler every provider falls back to now, where
  [`LLM::Provider#error_handler`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#error_handler-instance_method)
  raised `NotImplementedError`. It reads a `429` as `LLM::RateLimitError`, a
  `401` as `LLM::UnauthorizedError`, a `404` as `LLM::NotFoundError` and a
  `5XX` as `LLM::ServerError`, and `#raise_error!`
  (`lib/llm/error_handler.rb:34`) raises that error, reading
  `context_length_exceeded` out of an `invalid_request_error` as a
  `LLM::ContextWindowError`.

### LLM::Registry

* **registry: add `LLM::Registry::Model#reasoning_options`** <br>
  [`LLM::Registry::Model#reasoning_options`](https://r.uby.dev/api-docs/llm.rb/LLM/Registry/Model.html#reasoning_options-instance_method)
  returns the reasoning effort values a model accepts - the `values` of the
  `effort` entry in its `reasoning_options` metadata, as strings - and
  returns `[]` when the model declares none (`lib/llm/registry/model.rb:105`).

### LLM::Console

* **console: the console requires only the `curses` gem** <br>
  [`LLM::Console`](https://r.uby.dev/api-docs/llm.rb/LLM/Console.html) asks
  for `curses` alone now (`lib/llm/console.rb:15`), where it also required
  the `kramdown` and `unicode-display_width` gems. The markdown the console
  renders is parsed by a parser that ships with the gem
  (`lib/llm/console/markdown.rb`), so `gem install curses` is all a console
  needs.

* **console: add `LLM::Console::Unicode`** <br>
  [`LLM::Console::Unicode`](https://r.uby.dev/api-docs/llm.rb/LLM/Console/Unicode.html)
  measures text in terminal columns: `#width`
  (`lib/llm/console/unicode.rb:54`) returns two for the wide east asian
  scripts and emoji, none for combining marks and variation selectors, and
  one for everything else, and `#slice` (`lib/llm/console/unicode.rb:66`)
  returns the longest leading piece of a string that fits a width.

