> Changelog <br>
> [r.uby.dev](https://r.uby.dev) project

This file covers the v22|v23|v24|v25 series. <br> 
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

## v25.0.0

Changes since `v24.0.0`.

The server-side tool model is unified: `LLM::ServerTool`, a `Struct` outside
the tool hierarchy, is gone, and a tool a provider runs is an ordinary
`LLM::Tool` subclass built by `LLM::Tool.server(name)`.
`LLM::Provider#server_tool` and `#server_tools` are replaced by `#tools`, and
the `web_search` method of `LLM::OpenAI` and `LLM::Google` is removed in favour
of a completion that carries the tool, `llm.tools(:web_search)` or
`llm.tools(:google_search)`. The OpenAI, Google and DeepSeek adapters now send
a provider-run tool as its type, `LLM::Function#server?` is new, and two
`LLM.interrupt` fixes match an id with `==` rather than as a hash key and stop
two turns that share an id from evicting each other.

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `LLM::ServerTool` | `LLM::Tool.server(name)` |
| `LLM::Provider#server_tool`, `LLM::Provider#server_tools` | `LLM::Provider#tools` |
| `LLM::OpenAI#web_search` | `llm.responses.create(query, store: false, tools: llm.tools(:web_search))` |
| `LLM::Google#web_search` | `llm.complete(query, tools: llm.tools(:google_search))` |

### LLM::Tool

* **tool: add `LLM::Tool.server`** <br>
  [`LLM::Tool.server`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#server-class_method)
  builds a [`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html) subclass
  a provider runs rather than the runtime: it carries the name the provider knows
  the tool by, is marked dynamic and unregistered so it is not part of the
  builtin toolset, and its `#call` raises
  [`LLM::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/Error.html) because no code
  in the runtime executes it. A server tool is a tool class like any other now,
  where `LLM::ServerTool` was a `Struct` outside the tool hierarchy, so a tool
  list mixes it with local tools, MCP tools and A2A tools.

* **tool: add `LLM::Tool.server?` and `LLM::Tool#server?`** <br>
  [`LLM::Tool.server?`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#server?-class_method)
  returns true for a tool class a provider runs, and
  [`LLM::Tool#server?`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#server?-instance_method)
  returns what its class returns, so a request adapter tells a tool the provider
  runs from a tool the runtime calls without asking which class built it.

### LLM::Provider

* **provider: a server tool is named through `LLM::Provider#tools`** <br>
  [`LLM::Provider#tools`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#tools-instance_method)
  returns the tools a provider runs on its side: it takes one or more names and
  returns a tool class per name, so `llm.tools(:web_search)` asks an OpenAI
  provider for its web search tool and `llm.tools(:google_search)` asks a Google
  one. It replaces `server_tool`, which built an `LLM::ServerTool`, and the
  `server_tools` hash in which a provider listed the names it knew, so a call
  that named either raises `NoMethodError`.

### LLM::Function

* **function: add `LLM::Function#server?`** <br>
  [`LLM::Function#server?`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html#server?-instance_method)
  returns true when the runner of a function is a class a provider runs, so a
  function says whether the provider executes its tool or the runtime does.

### LLM::DeepSeek

* **deepseek: a server tool is sent as its type** <br>
  [`LLM::DeepSeek`](https://r.uby.dev/api-docs/llm.rb/LLM/DeepSeek.html) adapts a
  tool the provider runs to `{"type" => name}`, where it adapted every tool as a
  function, so a server tool such as the one `llm.tools(:deepseek_web_search)`
  returns reaches the request in the shape DeepSeek expects, beside the
  functions of the same call.

### LLM::OpenAI

* **openai: `web_search` is removed** <br>
  [`LLM::OpenAI`](https://r.uby.dev/api-docs/llm.rb/LLM/OpenAI.html) no longer
  implements `web_search`, and the `server_tools` hash that named its platform
  tools - `web_search`, `file_search`, `image_generation`, `code_interpreter`
  and `computer_use` - is gone with it. A call to `web_search` raises
  `NotImplementedError` from the base class and a call to `server_tools` raises
  `NoMethodError`; a web search is a completion that carries the tool:
  `llm.responses.create(query, store: false, tools: llm.tools(:web_search))`.

* **openai: a server tool is sent as its type** <br>
  The OpenAI request adapter sends a tool the provider runs as
  `{"type" => name}`, where an `LLM::ServerTool` built that hash itself and the
  adapter passed it through, so a tool class the provider runs reaches the
  request beside the functions of the same call.

### LLM::Google

* **google: `web_search` is removed** <br>
  [`LLM::Google`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html) no longer
  implements `web_search`, and the `server_tools` hash that named its platform
  tools - `google_search`, `code_execution` and `url_context` - is gone with it.
  A call to `web_search` raises `NotImplementedError` from the base class and a
  call to `server_tools` raises `NoMethodError`; a web search is a completion
  that carries the tool: `llm.complete(query, tools: llm.tools(:google_search))`.

* **google: a server tool is sent as a platform tool** <br>
  The Gemini request adapter partitions the tools of a call into the ones a
  provider runs, which it sends as `{name => {}}` platform tools, and the
  functions of the call, which it sends under `functionDeclarations`, where it
  picked `LLM::ServerTool` instances out of the tools list.

### LLM::Agent

* **agent: an id a cancel names is compared with `==`, not as a hash key** <br>
  [`LLM.interrupt`](https://r.uby.dev/api-docs/llm.rb/LLM.html#interrupt-class_method)
  kept the running turns in a hash keyed by the record's id, where the lookup
  was `hash`/`eql?`, even though a turn's id "is compared with `==`". A
  cancel that named the `"1"` a route param always is did not find a turn
  registered under the Integer `1`, so it silently did nothing. A lookup scans
  the registered turns in registration order now and returns the first whose
  id compares equal with `==`, falling back to comparing the string forms so a
  string finds the number it names.

* **agent: two turns that share an id no longer evict each other** <br>
  Two records of different classes that share an id - a Chat and a Project
  that are both 1 - occupied one slot, so a cancel for chat #1 interrupted
  project #1, and when that turn exited it deleted the entry, leaving chat #1
  unreachable by id, by string, and by its own agent object. Every agent keeps
  its own entry now, a turn that exits removes only its own, and a cancel that
  names a bare id reaches the first turn registered - name the turn by its
  agent when the id alone is ambiguous.

## v24.0.0

Changes since `v23.0.0`.

Both providers that spoke a proprietary wire protocol are gone: `LLM.anthropic`
was removed in `v23.0.0` and `LLM.bedrock` in this one, so a model either of
them served is reached through a provider that speaks the same protocol, or not
at all. Four tools that took a model supplied string into a command line or a
glob now take it as data, an endpoint can no longer choose the role its reply is
stored under, and a tool built at runtime no longer lands in the process-wide
registry.

### Security

* **freebsd: `service` takes a name from an allowlist, not an environment** <br>
  [`LLM::Tool::FreeBSD::Service`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/FreeBSD/Service.html#call-instance_method)
  hands `env:` (`-E`) to `service`(8), which runs an rc.d script as the user
  that invoked it - root in the usual deployment - so choosing that environment
  chose what the script's children load and run: an `LD_PRELOAD` of a shared
  object the agent wrote ran its constructor before the script did. `env:` now
  accepts only `rc_conf_files`, `rc_fast`, `rc_quiet` and `rc_verbose`, the
  rc.conf(5) variables rc.subr reads, and a pair whose name is not one of them
  raises `RuntimeError` before the command runs. The loader and the shell read
  none of those four, so `LD_PRELOAD`, `PATH`, `BASH_ENV`, `ENV` and `IFS` can
  no longer be set through the tool.

* **git, rg: an operand is checked, and separated from the options** <br>
  Every git tool pasted a model supplied remote, revision, branch or ref into
  the command line as a bare word, and so did `rg` with its path, so a value
  that began with `-` was read as an option: `git pull --upload-pack=...` ran a
  command, `git log --output=<path>` truncated a file, `git checkout -f` threw
  away uncommitted work, and `rg --pre=/bin/sh` ran a written file as a shell
  script. `LLM::Tool::Utils#operand!` refuses an operand that is empty or begins
  with `-`, and it now applies to `remote:`, `branch:`, `rev:`, `ref:`,
  `name:`, `repository:`, `directory:` and `rg`'s `path:`.
  [`LLM::Tool::Git::Pull`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Git/Pull.html#call-instance_method)
  and [`LLM::Tool::Rg`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Rg.html#call-instance_method)
  also place `--` before theirs, so what follows is operands even if a future
  check misses one. A revision keeps its place before any `--`, because git
  reads what follows one as a path.

* **tools: `ls` bounds its glob** <br>
  [`LLM::Tool::Ls#call`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Ls.html#call-instance_method)
  passed a model supplied glob to `Dir.glob`, which expands a brace group into
  the product of its alternatives: about 320 bytes of `{a..z}` repeated was 308
  million directory reads for a directory holding one file, and the turn that
  asked for the listing did not come back. A glob that carries `{` or `}` now
  raises `RuntimeError` before anything is walked, and a listing is streamed and
  cut at ten thousand entries, which the result reports as `truncated: true`.

* **context: a reply cannot choose the role it is stored under** <br>
  A completion's message was stored under the role the endpoint named, and any
  role that was not `assistant`, `model` or `tool` was kept, so an endpoint that
  named `role: "system"` wrote into the channel the operator uses for
  instructions - replayed on every later turn, restored with the context, and
  enough to stop
  [`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html) from injecting
  its own. `LLM::Message.role` pins a reply to the provider's assistant role, or
  its tool role when it carries tool results, and `LLM::Context#talk` stores
  that instead. Whether the instructions are present is now decided by the mark
  the agent puts on them (`extra[:instructions]`), not by any message having the
  system role.

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `LLM.bedrock`, `LLM::Bedrock` | an OpenAI-compatible endpoint |
| `LLM::NoSuchToolError` | `LLM::Error`, which the stand-in tool raises |
| `LLM::Tool.find_by_name!` | nothing; resolution reads the request's tools |
| `LLM::MCP#find_prompt` returning an `LLM::Object` of `LLM::Message` | `LLM::MCP::Prompt`, with `#to_messages(llm)` |

### LLM

* **bedrock: the Bedrock provider is removed** <br>
  [`LLM`](https://r.uby.dev/api-docs/llm.rb/LLM.html) no longer has a `bedrock`
  method, and `LLM::Bedrock` is gone with its request and response adapters, its
  error handler, its stream decoder and parser, and `Signature`, the SigV4
  signer that existed only for it. `LLM::Registry.for(:bedrock)` raises
  `LLM::NoSuchRegistryError` and `data/bedrock.json` no longer ships. A model
  Bedrock served is reached through a provider that speaks the same protocol, or
  not at all.

* **core: a `200` whose body is not JSON raises `LLM::Error`** <br>
  Every provider reads a response that says it is JSON through the same
  transport, which handed the body to the parser, so a `200` whose body was
  not JSON - an HTML page from a proxy, a document cut short in transit -
  raised `JSON::ParserError`. That is not an
  [`LLM::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/Error.html), so a
  caller that rescues `LLM::Error` let it through, and no retry ran,
  because a parser error is not one the retry catches. Such a body raises
  `LLM::Error` ("Unexpected response") now, before an adapter reads it.

### LLM::Tool

* **tool: a tool built at runtime is not part of the builtin toolset** <br>
  [`LLM::Tool.mcp`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#mcp-class_method),
  [`LLM::Tool.a2a`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#a2a-class_method)
  and `LLM::Tool.NotFound` each build an anonymous subclass, and every subclass
  was registered in the process-wide tool and function registries because the
  `mcp?` and `a2a?` predicates did not exist yet when `inherited` ran. A host
  that mounted a server per turn accumulated a class and registry entries per
  tool per turn, and a name a model invented left a phantom tool behind, so
  `LLM::Tool.registry` and `LLM::Tool.subclasses` - the toolset the CLI sends to
  a provider - carried every mounted server's tools, duplicated. Each builder
  now unregisters the class it built and marks it with `LLM::Tool.dynamic!`,
  which `LLM::Tool.subclasses` skips.

* **tools: a tool call is resolved against the request, not the registry** <br>
  [`LLM::Stream`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html) resolved a
  streamed tool call against the tools of the request and, for a name that
  none of them carried, against the process-wide tool registry - so a model
  could name a tool the operator never granted, and run it. The request's
  tool list is the boundary now: a name it does not carry is resolved to
  `LLM::Tool::NotFound`, a stand-in that carries the requested name and
  raises `LLM::Error` from `#call`, so the model receives the failure in
  band as an error result (`error: true`) instead of a result from a tool it
  was never given.

* **tools: `LLM::Tool.find_by_name!` and `LLM::NoSuchToolError` are removed** <br>
  A name is resolved against the tools of the request and nowhere else, so the
  finder that read the process-wide registry is gone with the error it raised.
  `LLM::Tool.find_by_name!` raises `NoMethodError` where it returned a tool,
  and a rescue clause that names `LLM::NoSuchToolError` raises `NameError`;
  a clause that rescues
  [`LLM::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/Error.html) still
  catches what the stand-in raises, because the removed class was one of its
  subclasses.

* **freebsd: `service` takes `env` as an array of pairs** <br>
  [`LLM::Tool::FreeBSD::Service`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/FreeBSD/Service.html#call-instance_method)
  declared `env:` as an `Enum` of the four rc.conf(5) variables `-E` may
  carry, so every value the schema offered a model was a bare name, and a
  bare name is exactly what `#call` refuses: it requires a `var=value` pair.
  The parameter is an `Array` of `String` now, defaults to `[]`, and is
  described as one or more pairs, while the name a pair carries is still
  checked against the allowlist before the command runs.

### LLM::OpenAI

* **openai: a `200` that is not a completion raises `LLM::Error`** <br>
  [`LLM::OpenAI`](https://r.uby.dev/api-docs/llm.rb/LLM/OpenAI.html) read a
  parsed body without checking its shape: a body that was not an object and
  a `choices` that was not an array raised `NoMethodError`, a responses body
  without an `output` array raised `NameError`, and
  [`LLM::Contract::Completion#content`](https://r.uby.dev/api-docs/llm.rb/LLM/Contract/Completion.html#content-instance_method)
  raised `NoMethodError` where no choice carried an assistant message.
  None of those is an `LLM::Error`, so the rescue a caller writes for a
  failed request never matched. The shape is checked first now, and a body
  that is wrong raises `LLM::Error` ("Unexpected response"), while a body
  that merely carries no `choices` still yields no messages.

### LLM::Google

* **google: a `429` whose body is not an error object is still a rate limit** <br>
  [`LLM::Google`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html) dug into
  a rate-limited body as a hash of hashes, so a `429` whose body was an HTML
  page raised `NoMethodError`, and a body whose `error.details` held numbers
  raised `TypeError`, out of the handler that was about to build the error,
  so no retry fired. A body that cannot be dug into, and a detail that is
  not an object, are read as no hint now, so a `429` raises
  `LLM::RateLimitError` and
  [`LLM::RateLimitError#retry_after`](https://r.uby.dev/api-docs/llm.rb/LLM/RateLimitError.html#retry_after-instance_method)
  returns `nil` when the body names no delay.

### LLM::Context

* **context: a restored message cannot choose the role it is given** <br>
  [`LLM::Context#deserialize`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#deserialize-instance_method)
  kept the role a payload named, so a saved message that said `system` came
  back into the channel the operator's instructions live in, and every later
  turn replayed it there. Each role is pinned with `LLM::Message.role` now,
  which leaves the tool and assistant roles alone and brings anything else,
  `system` included, back as the provider's user role - except the message an
  agent marked as instructions (`instructions: true`), which keeps the role
  it was saved with.

* **context: a wait a server asks for is capped** <br>
  [`LLM::Context::MAX_RETRY_WAIT`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html#MAX_RETRY_WAIT-constant)
  is 45, the longest one retry sleeps, because a `Retry-After` is untrusted
  input from the endpoint: a rate limit that named an hour, or a day, parked
  a turn for as long as it liked, since the wait was slept as the server
  named it. The wait a rate limit carries is clamped to the ceiling now, so
  a hint still shortens the growing interval of 2s, 4s, 6s that is the wait
  when it names none, but no hint stretches one wait past 45 seconds.

### LLM::MCP

* **mcp: a prompt cannot choose the role it is given** <br>
  [`LLM::MCP#find_prompt`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP.html#find_prompt-instance_method)
  returns an
  [`LLM::MCP::Prompt`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP/Prompt.html)
  now, which keeps the result a server sent as data: `#messages` returns the
  role, content and original content of each message as a hash, and
  `#to_messages` builds the messages a conversation takes with every role
  pinned through `LLM::Message.role` - the provider's tool and assistant
  roles as they are, and anything else, `system` included, as its user role.
  A server can no longer write into the channel the operator's instructions
  live in.

## v23.0.0

Changes since `v22.0.0`.

This is a major release, and only because a provider is gone: `LLM.anthropic`
and `LLM::Anthropic` are removed, with the classes that existed only for it and
the adapters it brought, and `LLM.bedrock` is what reaches Claude models now.
The rest is small. `LLM.configure` yields the library to a block so an
initializer configures it in one place, the error hierarchy gains
`LLM::TemporaryServerError` and `LLM::RateLimitError#retry_after`, and a retry
waits the time a rate limit asks for. Google raises the temporary error on a
`503 UNAVAILABLE`, retries a rate-limited request more times and defaults to a
newer model. The FreeBSD toolset gains `objdump` and `service`, an agent
interrupt reaches the fiber an `Async::Task` holds and is a no-op once the turn
is over, and a stopped MCP transport forgets the session id it was given.

### Security

* **tool: a tool name is data and never source** <br>
  [`LLM::Tool.mcp`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#mcp-class_method)
  and [`LLM::Tool.a2a`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#a2a-class_method)
  build a tool class from a name a remote server chose, and that name was
  written into the source `class_eval` reads. A name is now restricted to
  letters, digits, combining marks, `.`, `_` and `-`, in any script - a server
  names its tools in its own language - and one that carries anything else
  raises `LLM::MCP::Error` or `LLM::A2A::Error` before a class is built. Where a
  name is still written into source - the generated `inspect` of an mcp or an
  a2a tool, and the error `LLM::Tool.NotFound` raises - it is escaped first, so
  a quote, or an interpolation, is read as text rather than as code.

* **tools: `read-file` stops at the end of the file** <br>
  [`LLM::Tool::ReadFile#call`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/ReadFile.html#call-instance_method)
  walked the file once per line its range named, whether or not the file had a
  line there, so a `start:` or a `stop:` a model made up kept the loop turning
  past the last line, and a wide range collected an array to match. The read
  loop now stops at the end of the file, and the range is validated before the
  file is opened: an empty `path:`, a `start:` below the first line, and a
  `stop:` that is neither `-1` nor at the first line or beyond raise
  `RuntimeError`, so a number a model made up never reaches `IO`.

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `LLM.anthropic`, `LLM::Anthropic` | `LLM.bedrock`, which reaches Claude models |

### LLM

* **core: add `LLM.configure`** <br>
  [`LLM.configure`](https://r.uby.dev/api-docs/llm.rb/LLM.html#configure-class_method)
  yields `LLM` to a block, so a Rails-like initializer configures the library in
  one place: `LLM.configure { it.json = :hjson; it.debug_mode! }`. It returns
  what the block returns, and a call that is given no block raises
  `LocalJumpError`, as a bare `yield` does.

* **errors: add `LLM::TemporaryServerError`** <br>
  [`LLM::TemporaryServerError`](https://r.uby.dev/api-docs/llm.rb/LLM/TemporaryServerError.html)
  subclasses [`LLM::ServerError`](https://r.uby.dev/api-docs/llm.rb/LLM/ServerError.html)
  and names a server error a provider describes as temporary, such as a model
  that is under unusually high demand. It is one of the errors a request
  retries, so a server that asks for the request to come back is retried up to
  the retry budget rather than ending the turn, while a server error that is not
  described as temporary is not retried.

* **errors: add `LLM::RateLimitError#retry_after`** <br>
  [`LLM::RateLimitError#retry_after`](https://r.uby.dev/api-docs/llm.rb/LLM/RateLimitError.html#retry_after-instance_method)
  returns the seconds a rate-limited response says to wait, or `nil` when it
  names none. Google sets it from the `RetryInfo` detail of the error body -
  wherever that detail sits in the list, and rounded up when the delay is
  fractional - so the wait a model under high demand asks for reaches the
  caller rather than only the status code.

* **anthropic: the Anthropic provider is removed** <br>
  [`LLM`](https://r.uby.dev/api-docs/llm.rb/LLM.html) no longer has an
  `anthropic` method, and `LLM::Anthropic` is gone with the classes that existed
  only for it: `Files`, `Models`, the request and response adapters, the error
  handler and the stream parser. `LLM::Model` loses its `anthropic?` predicate
  with it. A call that named the provider raises `NoMethodError` where it
  returned one, and `LLM.bedrock` is what reaches Claude models now. No alias
  ships, so a call that named `LLM.anthropic` has to be renamed.

### LLM::Tool

* **freebsd: add `LLM::Tool::FreeBSD::ObjDump`** <br>
  [`LLM::Tool::FreeBSD::ObjDump`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/FreeBSD/ObjDump.html)
  (`freebsd-objdump`) dumps what an object file, an archive or an executable
  holds, one question per call: the sections with `section_headers:` (`-h`), the
  symbol table with `syms:` (`-t`), the one the dynamic loader reads with
  `dynamic_syms:` (`-T`), the relocations with `reloc:` (`-r`) and
  `dynamic_reloc:` (`-R`), the bytes of each section with `full_contents:`
  (`-s`), the headers with `file_headers:` (`-f`) and `private_headers:` (`-p`),
  and the code with `disassemble:` (`-d`). The commands combine, and
  `all_headers:` (`-x`) is six of them at once, while `demangle:` (`-C`) reads a
  mangled name and `dwarf_frames:` (`--dwarf=frames`) prints the debug frame
  table. A disassembly narrows to the functions `symbols:` names, to the
  sections `sections:` (`-j`) names, or to the range `start_address:` and
  `stop_address:` bound, and `syntax:`, `triple:` and `cpu:` shape one. It is a
  FreeBSD tool for the reason `freebsd-truss` is one: the `objdump` FreeBSD
  ships is LLVM's, the one a Linux box ships is GNU's, and it builds LLVM's
  argument vector. A path of `-`, and a path that begins with `-`, are rejected
  before the command runs.

* **freebsd: add `LLM::Tool::FreeBSD::Service`** <br>
  [`LLM::Tool::FreeBSD::Service`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/FreeBSD/Service.html)
  (`freebsd-service`) drives the rc.d system. It takes one question per call:
  `list:` (`-l`) prints the scripts, `enabled:` (`-e`) the ones rc(8) would
  start, and `order:` (`-r`) the order it would start them in. A `name:` runs
  one script, and `command:` is what it asks of it - `start`, `stop`, `restart`,
  `status`, `onestart` and the rest of the rc.d commands - while `jail:` (`-j`)
  acts under a jail and `env:` (`-E`) sets a var before the script runs. A
  `name:` that is empty, that begins with `-` or that is a path is rejected
  before the command runs. It changes the running system, so a service it stops
  stays stopped.

### LLM::Google

* **google: a `503 UNAVAILABLE` is a temporary server error** <br>
  [`LLM::Google`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html) raises
  `LLM::TemporaryServerError` when the body of a failed response names
  `UNAVAILABLE`, and `LLM::ServerError` for any other server error, so a model
  that is under unusually high demand is retried where every `5xx` ended the
  turn alike.

* **google: a rate-limited request is retried 8 times by default** <br>
  [`LLM::Google#retry_budget`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html#retry_budget-instance_method)
  returns 8, where the provider default is 5, because Google's tier 1 plan rate
  limits a request often enough that the smaller budget ran out before it went
  through.

* **google: the default model is `gemini-3.8-flash`** <br>
  [`LLM::Google#default_model`](https://r.uby.dev/api-docs/llm.rb/LLM/Google.html#default_model-instance_method)
  returns `gemini-3.8-flash`, where it returned `gemini-3.1-flash-lite`, so a
  call that names no model reaches the newer one.

* **google: a file is identified by its `name`** <br>
  [`LLM::Google::Files`](https://r.uby.dev/api-docs/llm.rb/LLM/Google/Files.html)
  returns a file whose `#id` is its `#name`, which is the field Google gives a
  file, so a file that a Google response describes is identified the way a file
  from another provider is.

* **google: an unsupported prompt object raises `LLM::PromptError`** <br>
  The Gemini request adapter names the kind of the object it was given when it
  rejects it, where it read the kind of an undefined `content` local and raised
  `NoMethodError` where it meant to raise
  [`LLM::PromptError`](https://r.uby.dev/api-docs/llm.rb/LLM/PromptError.html).

### LLM::Context

* **context: a retry waits the time a rate limit asks for** <br>
  [`LLM::Context`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html) sleeps the
  `retry_after` a rate limit carries before it sends the request again, where it
  slept the growing interval of 2s, 4s, 6s that was the wait for every error
  alike. The interval is still the wait when the error names none, and the
  stream is told the attempt as it was.

### LLM::Provider

* **provider: an OpenSSL error is retried** <br>
  [`LLM::Provider#retry_errors`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#retry_errors-instance_method)
  lists `OpenSSL::OpenSSLError`, so a TLS handshake that fails before the request
  is written is retried up to the retry budget, where only a `SystemCallError`
  and the timeouts a `Net::HTTP` call raises were.

### LLM::Agent

* **agent: an interrupt reaches the fiber an `Async::Task` holds** <br>
  [`LLM::Agent::Interrupt#interrupt!`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent/Interrupt.html#interrupt!-instance_method)
  interrupts the fiber an `Async::Task` holds, where it handed the task itself to
  a scheduler that interrupts a fiber, so an agent that ran under a scheduler
  raised where it meant to stop the turn. The task is unwrapped with `#fiber`
  when it responds to one, and a fiber is used as it is.

* **agent: an interrupt that arrives after the turn ended does nothing** <br>
  [`LLM::Agent#interrupt!`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#interrupt!-instance_method)
  returns `nil` when the caller records no thread, where
  `LLM::Agent::Interrupt` called `#raise` on `nil` and so raised `NoMethodError`
  in the canceller. A cancel that lands once the turn is over - as one from a
  cancel button often does - is a no-op rather than an exception.

### LLM::MCP

* **mcp: a stopped transport forgets the session id a server gave it** <br>
  [`LLM::MCP::Transport::HTTP#stop`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP/Transport/HTTP.html#stop-instance_method)
  clears the session id along with the running flag, so a transport that is
  started again opens a new session rather than sending the id of the one it
  closed.

## v22.0.0

Changes since `v21.1.0`.

This is a major release, and only because of one rename: `Model.agent` is
`Model.__agent__` now, on both the ActiveRecord and Sequel plugins, since
`agent` is a name an application may define for itself. The rest is small.
The git tools take a per-call `max_bytes`, the console drains its stream in
one go so the status line no longer outlives the turn, the MCP HTTP
transport asks for JSON and an event stream, keeps the session id a server
returns, and raises the reason a server gives, and a scoped header or
tracer is keyed by the request owner rather than the fiber.

### Breaking

#### Migration

| Old | New |
|-----|-----|
| `Model.agent`, on a model that `acts_as_agent` or `plugin :agent` | `Model.__agent__` |

### LLM::Tool

* **tools: the git tools take a `max_bytes`** <br>
  Each tool that
  [`LLM::Tool::Git`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Git.html)
  provides declares a `max_bytes` parameter now, so a model that needs less of a
  `git-log` or a `git-diff` asks for it on the call instead of taking what the
  class was configured to return. The parameter defaults to the tool's own
  `max_bytes`, so a call that passes none is capped as it was, and the number
  reaches
  [`LLM::Tool::Utils::Process#exec`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Utils/Process.html#exec-instance_method)
  per call rather than from the class alone.

### ORM

* **orm: `Model.agent` is `Model.__agent__`** <br>
  [`LLM::ActiveRecord::ActsAsAgent::ClassMethods#__agent__`](https://r.uby.dev/api-docs/llm.rb/LLM/ActiveRecord/ActsAsAgent/ClassMethods.html#__agent__-instance_method)
  returns the agent class a model wraps, and the Sequel plugin has the same
  method as
  [`LLM::Sequel::Agent::ClassMethods#__agent__`](https://r.uby.dev/api-docs/llm.rb/LLM/Sequel/Agent/ClassMethods.html#__agent__-instance_method).
  The name was `agent`, which is what an application is likely to define for
  itself, so a model with a column, an association or a method of that name
  shadowed the wrapper and lost the agent class with it. The old name is not
  an alias, so `Model.agent` has to be renamed where it is called.
  `Model.set` bulk-assigns the class-level defaults as it did, and the block
  that `acts_as_agent` or `plugin :agent` is given still runs against the
  agent class this method returns.

### Console

* **console: the status line no longer outlives the turn** <br>
  [`LLM::Console`](https://r.uby.dev/api-docs/llm.rb/LLM/Console.html) drains
  the queue its stream is written to in one go, where it drained four
  messages per pass, and it sets the status line from a terminal message
  before it paints the stream that preceded it. A fast model queued more
  chunks than four, so the turn ended with chunks still queued and the status
  line sat on the "Thinking" text until the backlog had been painted - ten
  seconds or more after the turn had ended.

* **console: a run of chunks is painted once** <br>
  The console paints a run of queued chunks with the last of the run, because a
  chunk holds the whole message so far rather than a delta, so the message is
  drawn once per pass rather than once per chunk of it.

### LLM::MCP

* **mcp: the HTTP transport asks for JSON and an event stream** <br>
  [`LLM::MCP::Transport::HTTP`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP/Transport/HTTP.html)
  sends `Accept: application/json, text/event-stream` with every request, where
  it left the header to the caller. The MCP spec asks for both media types,
  because a server may return one JSON document or a stream of server-sent
  events, and a server that enforces the header rejected a request that came
  without it. A header that is passed in `headers:` is merged over the default,
  so a caller that wants another value still sets it.

* **mcp: the HTTP transport keeps the session id a server returns** <br>
  [`LLM::MCP::Transport::HTTP#write`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP/Transport/HTTP.html#write-instance_method)
  remembers the `mcp-session-id` a response carries and sends it with every
  request after that, which is how a server that keeps state per session follows
  one transport through the requests it makes. A response that carries no id
  leaves the id that is held alone, so a transport that was given no session
  sends none.

* **mcp: a failed write raises the reason the server gives** <br>
  The HTTP transport reads the body of a response that is not a success and
  appends it to the
  [`LLM::MCP::Error`](https://r.uby.dev/api-docs/llm.rb/LLM/MCP.html#Error-constant)
  it raises, so the reason a server gives - a method it does not know, a
  parameter it rejects - reaches the caller, where the error named the status
  code alone. An empty body leaves the message as it was.

### LLM::Provider

* **provider: a scoped header or tracer is keyed by the request owner** <br>
  [`LLM::Provider#with`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#with-instance_method)
  and
  [`LLM::Provider#with_tracer`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#with_tracer-instance_method)
  keep what they scope in a map that belongs to the current request owner, and
  that map is held by the thread rather than by the fiber. The request owner is
  the async task when there is one and the fiber otherwise, so a request that is
  resumed on another fiber of the scheduler keeps the header and the tracer its
  scope set, where the scope went with the fiber it was opened on. The map is
  keyed by the owner before the provider, so two owners that are active at once
  on one thread do not overwrite each other's scope, and a scope restores only
  the entry its own owner opened. Separate threads stay apart as they did.
