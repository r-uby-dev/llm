<p align="center">
  <a href="https://r.uby.dev">
    <img
      src="rubydev.svg"
      width="400"
      height="200"
      border="0"
      alt="a r.uby.dev project"
     >
  </a>
</p>

**语言**

[English](README.md) | 简体中文

**徽章**

[![Listed on ValtersIT IT Projects](https://www.valtersit.com/it-projects/badge.svg)](https://www.valtersit.com/it-projects/)

**欢迎**

> 一个面向系统程序员的智能体运行时 —— 用 Ruby 写成。

一个强大的 AI 运行时，默认情况下只需要 Ruby 的标准库。  
它可以通过按需加载的可选依赖进行扩展。

它可以把智能体的记忆持久化到文件系统（无需数据库或外部依赖）。  
它可以通过 ActiveRecord 和 Sequel 获得数据库支持。     
它可以通过 [curses](https://rubygems.org/gems/curses/versions/1.7.0) 获得控制台支持。      

它支持 [MCP](https://r.uby.dev/api-docs/llm.rb/LLM/MCP.html) 协议，并已在各种流行（以及不那么流行）的 MCP 服务器上经过了实战检验。  
不需要任何可选依赖，开箱即用。

它对 [A2A](https://r.uby.dev/api-docs/llm.rb/LLM/A2A.html) 协议有实验性的支持，直接内建于运行时。  
它 _尚未_ 像 MCP 层那样经过充分的实战检验。欢迎提交 bug 报告（以及 pull request）。:)

它可以通过 [LLM::Intercept](https://r.uby.dev/api-docs/llm.rb/LLM/Intercept.html) 在工具调用发生之前拦截并修改它。  
它可以通过 [LLM::MessageFilter](https://r.uby.dev/api-docs/llm.rb/LLM/MessageFilter.html) 在消息发出之前拦截并修改它。  

它内建的 tracer 可以自始至终追踪智能体的每一步。  
你可以通过 [LLM::Tracer](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html) 扩展自己的 tracer。  

它内建的 compactor 可以在上下文窗口填满之前回收空间。   
你可以通过 [LLM::Compactor](https://r.uby.dev/api-docs/llm.rb/LLM/Compactor.html) 扩展自己的 compactor。  

它有一个[流式接口](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html)，可以用来实现实时更新的响应式 UI。  
它可以恢复一个因为断电或其他意外而在回合中途终止的智能体。  
通过 [LLM.interrupt](https://r.uby.dev/api-docs/llm.rb/LLM.html#interrupt-class_method)，可以在智能体生命周期的各个阶段实现可靠、可预期的打断。

它支持并发**以及**并行工具执行（通过 [`Ractor`](https://docs.ruby-lang.org/en/master/Ractor.html) 和 [`Kernel.fork`](https://docs.ruby-lang.org/en/master/Kernel.html#method-i-fork)）。  
并发执行由 Fiber、Thread 以及可选的 [`async`](https://rubygems.org/gems/async) gem 提供。  

并发抽象的设计使得你只需一行代码就能在 Ractor、Kernel.fork、Thread、Fiber 和 Async 之间切换。困难的部分由运行时处理。  

可以很好地配合任何基于 Rack 的框架（包括 Rails）。  
Ruby 优先，而不是 Rails 优先。   
支持 14 个以上的 provider。   

它自带按需加载的内建工具。  
毫无疑问，[FreeBSD 用户](lib/llm/tools/freebsd)会感到亲切。   
所有内建工具以及 MCP/A2A 工具默认都是 [Ractor 安全的](https://docs.ruby-lang.org/en/master/Ractor.html)。

大体上，这是一个"非同凡想"的精神分裂者的作品。

听起来不错？  
README 的其余部分会详细解释一切。

## 安装

##### 最新版 (v26)

推荐使用 v26。 <br>
需要 Ruby4+、JSON v3，以及最新版本的
ActiveRecord|Sequel（可选）。

```bash
gem install llm.rb
```

## 快速开始

### 智能体

[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
类是默认的高层接口，
在大多数场景下都推荐使用。它负责工具循环，
并在此之上提供可配置的能力。例如，你可以
用重试预算和工具调用预算来管理工具循环 ——
以及其他特性。

运行时的设计目标是让工具循环保持存活，并且它会
捕获异常。当工具中遇到异常时，它
会作为带内错误回报给模型，让模型
可以改变方向或用不同的参数重试。

一次工具调用需要一次工具返回（或响应），缺少它
可能破坏对话，并导致 provider 返回
API 级别的错误。但有时这是不可避免的（例如
通过打断或断电），因此运行时会自动关闭
属于这种情况的工具调用，并告知模型
这些工具调用已被取消。

##### helloworld.rb

<details>
<summary>显示 GIF</summary>
<img src="helloworld.gif" alt="hello world"/>
</details>

这里假定环境变量
`$DEEPSEEK_API_KEY` 已经设置并且指向
一个有效的 DeepSeek API key，否则你可以显式地提供 key
（例如 `LLM.deepseek(key: ENV["MYKEY"])`），你也可以
把 deepseek 换成其他 13 个 provider 中的任意一个
（例如 `llm = LLM.openai`）。

`parameter!` 方法把参数声明为_必填_。它
还有一个孪生兄弟：`parameter?`，用来声明参数为
可选。这两个方法都相对较新，取代了
稍显啰嗦的旧接口（不过两者目前都仍然可用）。
这个接口更精细，但也更方便，
你写的工具越多，这一点就越明显：


```ruby
require "llm"

class GetRepo < LLM::Tool
  name "get-repo"
  description "discover clone URL for different repos"
  parameter! :repo, Enum["mruby", "llm.rb"], "the repo name"

  def call(repo:)
    {repo: repos[repo]}
  end

  private

  def repos
    {"mruby"  => "https://github.com/mruby/mruby",
     "llm.rb" => "https://github.com/r-uby-dev/llm"}
  end
end

llm     = LLM.deepseek
tools   = [*LLM::Tool.git, GetRepo]
tracer  = LLM::Tracer.enhanced(llm)
options = {concurrency: :ractor, stream: StringIO.new, tracer:, tools:}

agent = LLM::Agent.new(llm, options)
agent.talk "bare clone the #{['mruby', 'llm.rb'].sample} repo into /tmp/repo"
agent.talk "summarize recent changes from the repo"

puts options[:stream].string
```

##### eval.rb

<details>
<summary>显示 GIF</summary>
<img src="evals.gif" alt="micro1 evals"/>
</details>

eval 就像单元测试，只不过测试对象是你的智能体。运行时
自带一个小巧的 eval 框架和运行器，可以
运行你的 eval。eval 会同时输出文本和 json 报告，
对智能体做了什么、模型说了什么、
调用了哪些工具，给出深入的分析。

eval 的分数从 1.0 开始。`score` 方法（它接收
一个 [`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html) 的实例）随后可以根据结果
把这个分数从完美的 1.0 一路扣到零。
什么算"通过"由你决定，你可以要求
1.0 才算通过，也可以认为 0.8 可以接受。

给智能体打分所用的标准以及背后的逻辑
同样由你自己定义。

一个 eval 定义为一个目录，其中包含一个 `eval.rb`
文件、一个或多个 `stepX.{txt,md}` 文件，以及任何其他
为这个 eval 提供支持的可选文件。让我们来看
一个例子。下面的例子可以用
`llm.rb eval -p openai evals/simple-eval/` 运行，或者看看一个
模拟的 eval，它让模型去解决一个
FreeBSD 特有的问题：[evals/freebsd-update-eval/](evals/freebsd-update-eval/)。

这项工作是在 [micro1](https://micro1.ai)
黑客松上完成的：

##### CLI

###### 1 个样本

> llm.rb eval -p openai -m gpt-6-sol evals/freebsd-update-eval/

###### 3 个样本

> llm.rb eval -p openai -m gpt-6-sol -n 3 evals/freebsd-update-eval/

##### evals/simple-eval/step1.txt

> Delete /tmp/file.txt

##### evals/simple-eval/eval.rb

```ruby
LLM::Eval.new do
  set name: "simple-eval",
      description: "can the agent delete a file?"

  step "step1.txt"
  
  setup do
    require "fileutils"
    FileUtils.touch "/tmp/file.txt"
  end

  score do |agent|
    if File.exist?("/tmp/file.txt")
      penalize!(by: 1.0, why: "/tmp/file.txt should have been deleted")
    elsif agent.returns.size > 3
      penalize!(by: 0.5, why: "too many tool calls for this eval")
    end
  end

  configure do
    agent do
      ##
      # The agent being tested.
      # Any subclass of {LLM::Agent} works.
      # Also works with ActiveRecord|Sequel models.
      LLM::Agent.new(
        llm,
        tools: [LLM::Tool::Ls, LLM::Tool::Pwd, LLM::Tool::Exec],
        tracer:,
        intercept:,
        filter:
      )
    end

    tracer do
      LLM::Tracer.multi(
        llm,
        LLM::Tracer::Eval::Console.new(llm, eval: self),
        LLM::Tracer::Eval::JSON.new(llm, eval: self)
      )
    end

    intercept do
      Class.new(LLM::Intercept) do
        define_method(:call) do |function:|
          # ...
        end
      end
    end

    filter do
      Class.new(LLM::MessageFilter) do
        define_method(:call) do |message:|
          # ...
        end
      end
    end
  end
end
```


##### intercept.rb
[`LLM::Intercept`](https://r.uby.dev/api-docs/llm.rb/LLM/Intercept.html) 类位于模型
请求某个工具与运行时调用该工具之间。intercept
可以在工具调用参数被发送给工具之前重写它们 ——
实质上就是改写模型的请求 —— 也可以返回
它自己的 [`LLM::Function::Return`](https://r.uby.dev/api-docs/llm.rb/LLM/Function/Return.html) 来拒绝这次工具调用。
它同样覆盖 MCP 和 A2A 的工具调用： 

```ruby
require "llm"
require "llm/tools/exec"

class Sandbox < LLM::Intercept
  def call(function:)
    case function.name
    when "exec"
      refused =  ["sh", "rm", "reboot"]
      command = function.arguments.command
      function.return(
        error: true, 
        kind: "sandbox_error", 
        message: "#{command} is forbidden"
      ) if refused.include?(command)
    end
  end
end

llm   = LLM.deepseek
agent = LLM::Agent.new(llm, tools: [LLM::Tool::Exec], intercept: Sandbox) 
agent.talk "delete README.md", stream: $stdout
```

##### interrupt.rb

[`LLM.interrupt`](https://r.uby.dev/api-docs/llm.rb/LLM.html#interrupt-class_method)
方法可以访问一个进程级的
注册表，其中包含每个处于活动状态的
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html) 实例，
其中也包括 Sequel 和 ActiveRecord 的智能体。智能体
在开始一个回合时进入注册表，在
回合结束后退出注册表。该方法返回被
打断的智能体，否则返回 false。

智能体被排队到真正运行之间
往往有一段窗口期，因此轮询的方式可以让你最终
打断这个智能体，或者放弃尝试：

```ruby
require "llm"
require "llm/tools/read-file"

llm         = LLM.deepseek
concurrency = :ractor
agent       = LLM::Agent.new(llm, concurrency:)

Thread.new do
  LLM.interrupt(
    id: agent.id,
    attempts: 50,
    interval: 0.1
  )
end

begin
  stream = $stdout
  tools  = [LLM::Tool::ReadFile]
  agent.talk("summarize README.md", stream:, tools:)
rescue LLM::Interrupt
  puts "!! interrupted !!"
end
```
</details>

##### mcp.rb

MCP 这个例子使用 HTTP 传输连接
GitHub 的 MCP 服务器。例子使用的是个人访问
令牌（在[这里](https://github.com/settings/apps)获取你的令牌），
不过它也可以使用通过 OAuth
获得、属于其他用户的令牌：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.http(
  url: "https://api.githubcopilot.com/mcp/",
  headers: {"Authorization" => "Bearer #{ENV['GITHUB_PAT']}"}
)

##
# Roll the dice
concurrency = [
  :sequential, :async,
  :thread    , :ractor,
  Gem.win_platform? ? nil : :fork
].compact.sample

##
# Let's go
warn "concurrency=#{concurrency}"
agent = LLM::Agent.new(llm, stream: $stdout, concurrency:)
agent.talk "Find me an interesting Ruby project on GitHub", tools: mcp.tools
```

<details><summary>Floo：为智能体运行生产环境的 Web 应用 —— 托管、Postgres、认证、定时任务和存储</summary><br>

同一种 HTTP 传输可以连接任何远程 MCP
服务器。例如，[Floo](https://getfloo.com/docs/guides/mcp)
是一个为智能体运行生产环境 Web 应用的平台
（托管、Postgres、认证、定时任务和存储），
它的 MCP 服务器是远程的。它使用 Floo API
key 认证（把你的 key 设置为 `FLOO_KEY` 环境变量），或者
通过 OAuth 认证：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.http(
  url: "https://api.getfloo.com/mcp",
  headers: {"Authorization" => "Bearer #{ENV['FLOO_KEY']}"}
)

##
# Let's go
agent = LLM::Agent.new(llm, stream: $stdout)
agent.talk "List my Floo apps and show the latest deploy for each one", tools: mcp.tools
```

</details>

<details><summary>Magic Hour：生成图像、视频和音频，它的 wait 工具会阻塞直到文件就绪</summary><br>

耗时数分钟的工具需要比默认 30 秒更长的
读取超时时间。例如，
[Magic Hour](https://docs.magichour.ai/integration/model-context-protocol)
生成图像、视频和音频，它的 wait 工具会阻塞
直到文件就绪。在
[开发者页面](https://magichour.ai/developer)创建一个 key，并把它设置为
`MAGIC_HOUR_API_KEY` 环境变量。生成过程
会消耗 Magic Hour 的额度：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.new(
  http: {
    url: "https://mcp.magichour.ai/?profile=core",
    headers: {"Authorization" => "Bearer #{ENV['MAGIC_HOUR_API_KEY']}"}
  },
  timeout: 330
)

##
# Let's go
agent = LLM::Agent.new(llm, tools: mcp.tools, stream: $stdout)
agent.talk "Make a square image of a red bicycle in the rain and give me the link"
```

</details>

<details><summary>healthvietnam.com：12 个只读的临床计算器和公共卫生参考工具，无需认证</summary><br>

或者连接一个公开的、零认证的远程 MCP 服务器，
不需要 `headers` 也不需要 API key —— 例如，
[Health Vietnam](https://github.com/healthvietnam/healthvietnam.com)
通过 Streamable HTTP 暴露了 12 个只读的临床计算器和公共卫生
参考工具（仅供教育查询，
请勿发送个人健康记录）：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.http(url: "https://healthvietnam.com/mcp")

##
# Let's go
agent = LLM::Agent.new(llm, tools: mcp.tools, stream: $stdout)
agent.talk "List available medical guides and WHO Asia-Pacific clinical calculators"
```

</details>

<details><summary>MartLLM：查询图像、视频、音乐和语音模型，并在不花钱的情况下为一个请求估价</summary><br>

零认证的服务器也可以是某个付费服务器的
只读那一半。[MartLLM](https://martllm.com/docs/mcp?ref=agent:r-uby-llm)
售卖图像、视频、音乐和语音模型，它的公开
服务器只做查询：`list_models`、`get_model` 和
`quote` 可以找到一个模型、展示它的请求有哪些选项、
为一个请求估价而不实际生成也不花钱，这样
智能体可以在任何人付款之前比较模型：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.http(url: "https://api.martllm.com/mcp/public")

##
# Let's go
agent = LLM::Agent.new(llm, tools: mcp.tools, stream: $stdout)
agent.talk "Which Kling video models are there, and what does a 5 second 720p clip cost on each?"
```

</details>
##### tools.rb

<details>
<summary>显示 GIF</summary>
<img src="builtintools.gif" alt="builtin tools"/>
</details>


运行时会自带若干工具集，覆盖
不同场景下的不同任务。
这些工具通过单独一次 require 按需加载，
不需要可选依赖（但工具调用本身
可能需要外部依赖，比如 `git`）。

例如，"git" 工具集使用
git 二进制文件在 git 仓库中工作，
它让智能体可以克隆仓库、
拉取变更、处理 diff 和 commit，
以及更多。每个 git 子命令对应一个工具。

参见 [lib/llm/tools](lib/llm/tools) 了解
其他可用的内建工具：

```ruby
require "llm"

llm         = LLM.deepseek
tracer      = LLM::Tracer.enhanced(llm)
stream      = StringIO.new
concurrency = :ractor
tools       = [*LLM::Tool.git, *LLM::Tool.unix, *LLM::Tool.rubylang]

agent = LLM::Agent.new(llm, tracer:, stream:, concurrency:, tools:)
agent.talk "are we in a git repo?"
agent.talk "what's happening on the ruby-lang bug tracker?"

puts stream.string
```

###### tools.rb: filter

[LLM::Tool.subclasses](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#subclasses-class_method)、
[LLM::Tool.registry](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html#registry-class_method) 以及
其他所有返回工具数组的方法，都被一个模块扩展过，
这个模块包含 `only` 方法（按名字挑选一部分工具）
和 `except` 方法（按名字排除一部分工具）。
这些方法还可以链式调用。当你希望按名字而不是按类
来包含或排除某些工具时（后者更啰嗦也更麻烦），
这个特性很有用。参见
[LLM::Tool::Filter](https://r.uby.dev/api-docs/llm.rb/LLM/Tool/Filter.html)
了解更多：


```ruby
require "llm"
require "llm/tools"

##
# MCP via healthvietnam.com
# Select: all search tools
mcp   = LLM::MCP.http(url: "https://healthvietnam.com/mcp")
tools = mcp.tools.only(/search_/)

##
# All registered tools
# Select: all file tools except write-file
tools = LLM::Tool
          .subclasses
          .only(/[a-zA-Z]+-file/)
          .except("write-file")

##
# Ditto: all registered tools
# Select: ls, mkdir, unix-pwd
tools = LLM::Tool
          .subclasses
          .only("ls", "mkdir", "unix-pwd")
```

###### tools.rb: server-side

[LLM::Provider#tools](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#tools-instance_method)
方法提供由 provider 在服务端
代表运行时执行的工具。
这有点像 Model Context Protocol (MCP)，
因为它的实现位于运行时之外。服务端工具
和其他工具一样，依然用 [LLM::Tool](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html)
来表示，并且可以和你的自有工具、
MCP 工具以及 A2A 工具混用：

```ruby
require "llm"

llm   = LLM.deepseek
tools = [*llm.tools(:deepseek_web_search)]
agent = LLM::Agent.new(llm, stream: $stdout, tools:)
agent.talk "summarize the news and include sources"
```

##### files.rb

OpenAI、DeepSeek、Google 以及其他少数
provider 提供了 Files API，可以用来
上传文件，然后在对话中通过 ID
引用它。这种方式可能比把图片嵌成
base64 编码的字符串更高效，
但并非每个 provider 都有 files API，而且它
是独立的一步操作：

```ruby
require "llm"

llm   = LLM.deepseek
agent = LLM::Agent.new(llm)
file  = llm.files.create(file: "rubydev.png")
agent.talk ["what's this?", file], stream: $stdout
llm.files.delete(file:)
```

files API 要求你自己管理上传的
文件。有时候把文件直接嵌入对话
会更简单、更方便。
图片会被编码成 Base64 字符串，并在内存中
传递，直到智能体及其消息被
垃圾回收。这个能力因 provider
和模型而异：

```ruby
require "llm"

llm   = LLM.deepseek
agent = LLM::Agent.new(llm, stream: $stdout)
agent.ask "what's this?", with: ["rubydev.png"]
```

##### stream.rb

[`LLM::Stream`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html) 类
可以在模型请求工具调用时收到通知，然后决定如何
发起这次工具调用。下面的例子把基于 mcp 的工具调用放在
各自的 [Ractor](https://docs.ruby-lang.org/en/4.0/Ractor.html) 上，其他工具
调用放在各自的
[Thread](https://docs.ruby-lang.org/en/4.0/Thread.html) 上。

这乍看之下可能有点奇特，但能够在 [Ractor](https://docs.ruby-lang.org/en/4.0/Ractor.html) 和
_别的东西_ 之间做选择，确实很有用。Ractor 并非在所有场景下都能用，
但这并不意味着我们
不能在它表现良好的场景中使用它：

```ruby
require "llm"
require "llm/tools/read-file"

llm = LLM.deepseek
mcp = LLM::MCP.http(
  url: "https://api.githubcopilot.com/mcp/",
  headers: {"Authorization" => "Bearer #{ENV['GITHUB_PAT']}"}
)

class Stream < LLM::Stream
  def on_tool_call(tool)
    if tool.mcp? 
      puts "spawn #{tool.name} on ractor" 
      queue << tool.task(:ractor)
    else
      puts "spawn #{tool.name} on thread"
      queue << tool.task(:thread)
    end
  end
end

tools = [*LLM::Tool.subclasses, *mcp.tools]
agent = LLM::Agent.new(llm, tools:, stream: Stream.new)
agent.talk("what's happening on r-uby-dev/llm?")
```

##### reasoning.rb

对于能够推理的模型，可以传入 `effort` 参数
来定义模型推理时投入多少
精力。effort 越高，响应所需的时间就越长，
因为模型会花更多时间"思考"手头的任务。
模型的思考过程可以在所有 provider 上通过
[LLM::Response#reasoning_content](https://r.uby.dev/api-docs/llm.rb/LLM/Contract/Completion.html#reasoning_content-instance_method)
获取。这个特性并非所有模型
都支持：


```ruby
require "llm"
require "llm/tools"

llm   = LLM.deepseek
tools = LLM::Tool.subclasses.only(/^git-/, "read-file")
agent = LLM::Agent.new(llm, tools:, effort: "high")
res   = agent.talk "discover bugs in this repo", stream: $stdout

##
# The thought process behind the response
puts res.reasoning_content

##
# The model's standard response
# (whatever was written to $stdout)
puts res.content
```
##### activerecord.rb

为了避免重复、不一遍遍写同样的东西，
通常会定义一个 initializer 来配置公共的默认值，
供*所有*基于 ActiveRecord 的智能体共享。这个特性同样
适用于 Sequel，甚至适用于普通的
[LLM::Agent](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
对象，不过它最初是为 Rails 应用设想的。默认值
仍然可以在调用处逐个覆盖：

###### config/initializers/llm.rb

```ruby
LLM.configure do
  ##
  # Configure all agents to persist to a PostgreSQL jsonb column by default
  it.settings.database_format = :jsonb

  ##
  # Configure all agents to use 'async' for concurrency by default.
  # Other agent-specific options can go here too.
  it.settings.agent_options = { concurrency: :async, tools: :toolset }
end
```

###### app/agents/david.rb

```ruby
class David < ApplicationRecord
  ##
  # From LLM.settings:
  #   * the 'jsonb' database format
  #   * the 'async' concurrency strategy
  #   * the 'tools' expands to 'toolset'
  acts_as_agent do |agent|
    agent.set name: "david"
  end

  private

  ##
  # @return [Array<LLM::Tool>]
  def toolset
    [
       *LLM::Tool.rubylang, 
       *LLM::Tool.git,
       LLM::Tool::ReadFile, 
       LLM::Tool::EditFile, 
       LLM::Tool::WriteFile
    ]
  end

  ##
  # This method must be defined.
  # It can return any provider as long as it inherits from LLM::Provider.
  # @return [LLM::Provider]
  def set_provider
    LLM.deepseek
  end
end
```

#### 要点

<details>
<summary>Stream</summary>
<a id="stream" name="stream"></a>
<br>

stream 可以是一个简单的 IO 对象（例如 `$stdout`），
也可以是 [`LLM::Stream`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html) 的子类。
IO 对象可以接收内容，但它无法
接收 [`LLM::Stream`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html) 子类才有的其他回调。
一般来说，这些方法都应该尽可能快地返回，
尤其是 `on_content` 和
`on_reasoning_content` 这两个方法：它们
是与请求内联执行的。

[`LLM::Stream`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html) 的子类
可以实现在智能体整个生命周期中由运行时调用的回调。
所有回调都是可选的。这些回调覆盖内容、推理、
工具调用、工具返回、回合中的步骤、重试、
压缩等等：

```ruby
class Stream < LLM::Stream
  ##
  # @param [String] content
  #  A chunk of text
  def on_content(content)
    print content
  end

  ##
  # @param [String] content
  #  A chunk of text
  def on_reasoning_content(content)
    warn content
  end

  ##
  # @param [LLM::Function] tool
  #  The tool being called
  def on_tool_call(tool)
    nil
  end

  ##
  # @param [LLM::Function] tool
  #  The tool that returned
  # @param [LLM::Function::Return] result
  #  The return from the tool call
  def on_tool_return(tool, result)
    nil
  end

  ##
  # @note
  #  This method is called _before_ a filter runs
  # @param [LLM::MessageFilter] filter
  #  A filter
  def on_filter(filter)
    nil
  end

  ##
  # @note
  #  This method is called _after_ a filter runs
  # @param [LLM::MessageFilter] filter
  #  A filter
  def on_filter_finish(filter)
    nil
  end

  ##
  # @note
  #  This method is called _before_ a compactor runs
  # @param [LLM::Compactor] compactor
  #  A compactor
  def on_compaction(compactor)
    nil
  end

  ##
  # @note
  #  This method is called _after_ a compactor runs
  # @param [LLM::Compactor] compactor
  #  A compactor
  def on_compaction_finish(compactor)
    nil
  end

  ##
  # @note
  #  This method is called once per request
  #  in a turn (which can contain multiple
  #  requests)
  # @param [LLM::Context] ctx
  #  The context
  # @param [LLM::Response] res
  #  The response
  def on_step(ctx, res)
    nil
  end

  ##
  # @note
  #  This method is called when a request is
  #  rate limited and retried.
  # @param [LLM::RateLimitError] error
  # @param [Integer] attempt
  def on_retry(error, attempt)
    nil
  end
end

llm = LLM.deepseek
agent = LLM::Agent.new(llm, stream: Stream.new)
agent.talk "Explain Ruby fibers."
```
</details>

<details><summary>工具</summary>
<br>

智能体需要一个或多个工具，才能
与"外部"世界交互。
从高层来看，工具就是模型访问你的文件系统、
搜索互联网、代表你发表评论，
或者做任何你自己的代码能做的事情的方式。

运行时把工具表示为一个
[`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html) 的子类，
它提供名字、描述、可选的
参数集合，以及一个由运行时
代表模型调用的方法。工具构建在
[`LLM::Function`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html)
对象之上，你可能会在 stream 和
tracer 的回调里遇到它。模型决定何时以及如何
调用工具：

```ruby
class ReadFile < LLM::Tool
  name "read-file"
  description "Read a file"
  parameter! :path, String, "The filename or path"

  def call(path:)
    {contents: File.read(path)}
  end
end

llm = LLM.deepseek
agent = LLM::Agent.new(llm, tools: [ReadFile], stream: $stdout)
agent.talk "summarize README.md"
```
</details>
<details><summary>Schema</summary>
<br>

[`LLM::Schema`](https://r.uby.dev/api-docs/llm.rb/LLM/Schema.html)
类描述一个对象，它可以有不同类型的属性，
也可以引用其他对象或 schema。这个对象描述
了模型返回的 JSON 对象的形状，取代
模型通常回复的自由文本。

这个特性在底层由
[JSONSchema](https://json-schema.org/)
实现，规范中的很大
一部分都得到了支持：对象、枚举、
数组、嵌套对象、字符串、整数，
等等。
[`LLM::Schema`](https://r.uby.dev/api-docs/llm.rb/LLM/Schema.html)
也提供了
[`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html)
子类可用的参数定义，支持的
类型范围也是一样的。

[`LLM::DeepSeek`](https://r.uby.dev/api-docs/llm.rb/LLM/DeepSeek.html)
provider 官方并不支持结构化输出，
但运行时在 `json_object` API 之上实现了
结构化输出，它的工作方式和所有其他
支持结构化输出的 provider 一致：

```ruby
class Forecast < LLM::Schema
  property :city, String, "The city name"
  property :temperature, Number, "Current temperature"
  property :conditions, String, "Weather conditions"
  required %i[city temperature conditions]
end

llm = LLM.deepseek
agent = LLM::Agent.new(llm)
res = agent.talk "Weather in Paris?", schema: Forecast
res.content!  # => {city: "Paris", temperature: 15.0, conditions: "Cloudy"}
```
</details>
<details>
<summary>序列化</summary>
<br>

[`LLM::Context`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html)
和
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
都可以序列化为 JSON 并写入磁盘。
这个特性也是 ActiveRecord 和
Sequel 集成的基础，只不过它不把
智能体直接存在磁盘上，而是存在
数据库的列里。

智能体可以通过 `path` 选项配置为
自动从文件读取并写入文件。
当文件已经存在时，智能体会
从文件中恢复，并从上次的地方继续。
每个回合结束后，智能体会把它
的状态刷写到文件。这个文本文件可以像
其他文本文件一样共享，也可以用来
在另一个进程或机器上恢复智能体：

```ruby
require "llm"

path  = File.join(Dir.home, ".agents", "myagent.json")
llm   = LLM.deepseek
agent = LLM::Agent.new(llm, path:)
agent.talk "remember my name is robert"

##
# Resume the conversation where the agent left off
agent = LLM::Agent.new(llm, path:)
agent.talk "what's my name?"
```
</details>
<details>
<summary>Tracer</summary>
<br>

智能体可以拥有自己的 tracer，在它的整个生命周期中观察运行时
事件。tracer 归属于
某个智能体，并且和智能体运行在同一个线程上。
有三个内建 tracer，还有第四个 tracer，
可以让你把多个 tracer 合并成一个 ——
这样你就能同时写文件日志、
又导出到 OpenTelemetry。

所有 tracer 都会通过一个 rescue 保护自己以及被追踪的智能体
不因崩溃而中断，这个 rescue 会把 tracer 的错误
输出到标准错误（`$stderr`）。除了默认的 tracer 之外，
自己写一个也很常见。tracer 可以让你
把运行时状态导出到你自己的数据库、外部
服务，或你的技术栈中的任何其他介质。
新的 tracer 可以通过
[`LLM::Tracer`](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html)
的子类来创建，只要实现预期的回调方法即可。这个特性
同样适用于 ActiveRecord 和 Sequel 模型。

内建的 tracer：

* [`LLM::Tracer.enhanced`](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html#enhanced_logger-class_method)：人类可读的单行日志输出到 stderr，开发时很理想。
* [`LLM::Tracer.telemetry`](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html#telemetry-class_method)：
生产环境通过 OTLP 为 OpenTelemetry 导出 span。
* [`LLM::Tracer.logger`](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html#logger-class_method)：
结构化 JSON 输出到 stdout 或文件。
* [`LLM::Tracer.multi`](https://r.uby.dev/api-docs/llm.rb/LLM/Tracer.html#multi-class_method)：
把每个回调分发给多个 tracer。

一个简单的例子：

```ruby
llm    = LLM.deepseek
tracer = LLM::Tracer.enhanced(llm)
agent  = LLM::Agent.new(llm, tracer:)
agent.talk "Hello"
```

一个多 tracer 的例子：

```ruby
llm    = LLM.deepseek
tracer = LLM::Tracer.multi(
  llm,
  LLM::Tracer::Logger,
  LLM::Tracer::Telemetry,
  LLM::Tracer::Foobar.new(llm, {option1: "foo", option2: "bar"})
)
agent = LLM::Agent.new(llm, tracer:)
agent.talk "Hello"
```

</details>

<details><summary>MCP</summary>
<br>

运行时可以通过 HTTP(S) 和 stdio 与 MCP 服务器通信。
stdio 传输会启动一个本地进程，
用它的标准输入输出流进行通信。
运行时提供了一个功能完整的 MCP 客户端，MCP 服务器声明的工具
以
[`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html)
子类的形式提供，可以像
[`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html)
的任何其他子类一样使用。


第一个例子使用 HTTP 传输连接
GitHub 的 MCP 服务器。例子使用的是个人访问
令牌（在[这里](https://github.com/settings/apps)获取你的令牌），
不过它也可以使用通过 OAuth
获得、属于其他用户的令牌：

```ruby
require "llm"

llm = LLM.deepseek
mcp = LLM::MCP.http(
  url: "https://api.githubcopilot.com/mcp/",
  headers: {"Authorization" => "Bearer #{ENV['GITHUB_PAT']}"}
)

##
# Roll the dice
concurrency = [
  :sequential, :async,
  :thread    , :ractor,
  Gem.win_platform? ? nil : :fork
].compact.sample

##
# Let's go
warn "concurrency=#{concurrency}"
agent = LLM::Agent.new(llm, stream: $stdout, concurrency:)
agent.talk "Find me an interesting Ruby project on GitHub", tools: mcp.tools
```

第二个例子聚焦于第二种传输。
推荐（但不强制）用一个 session 来启动
stdio MCP 服务器，这样进程
在你使用它的期间会一直存活，否则
这个进程可能被多次启动，
给你的请求增加延迟。

这个例子使用
[sem](https://github.com/Ataraxy-Labs/sem)
项目中的本地 stdio MCP 服务器。 <br> 它工作在 git 之上，用 tree-sitter
解析你的代码：

```ruby
require "llm"

mcp = LLM::MCP.stdio(
  argv: ["sem", "mcp"],
  env: {'SEM_REPO' => Dir.getwd},
  cwd: Dir.getwd,
)

##
# 'mcp.session' is optional, but recommended.
# It can be dropped but then the process may
# be launched once per-request.
mcp.session do
  llm    = LLM.deepseek
  tracer = LLM::Tracer.enhanced(llm)
  tools  = mcp.tools.select { _1.name == "sem_log" }
  stream = $stdout
  agent  = LLM::Agent.new(llm, tracer:, stream:, tools:)
  agent.talk "summarize recent git activity"
end
```
</details>

<details>
<summary>控制台</summary>
<br>

[LLM::Agent#console](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#console-instance_method)
方法会把你带进一个基于 (n)curses 的交互式控制台。
gem 附带的 `llm.rb` 可执行文件
是进入控制台的另一种方式，
而调用了 `acts_as_agent` 的 ActiveRecord 模型
也可以进入控制台
（通过 `agent.console`）。

ActiveRecord 模型的控制台不会写回
数据库。`llm.rb` 可执行文件会自动把一个
session 与当前工作目录关联起来，之后在同一目录下
再次调用 `llm.rb` 就能恢复它。

控制台并不打算和 Claude、Codex 之流竞争。
它功能受限得多，服务的也是完全不同的
目的，更像是你智能体的调试器。
控制台唯一需要的就是 `curses` gem，而它默认
并不会安装 —— `gem install curses`，或者把它加进
你的 Gemfile，就足够了。

##### 演示

![llm.rb console demo](demo.gif)

</details>
<details><summary>预算</summary>
<br>

智能体有重试预算和工具调用
预算。重试预算默认开启，
它决定了当一次请求抛出错误时，
我们会重试多少次。可重试的错误
由
[`LLM::Provider#retry_errors`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#retry_errors-instance_method)
返回，可能因 provider 而异，通常包括
速率限制和超时。每次重试之间
我们会休眠，而且每次重试比上一次
睡得更久（`sleep 2.0 * attempts`）。

默认的重试预算通常是 5，但它也可以
因 provider 而异，由
[`LLM::Provider#retry_budget`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#retry_budget-instance_method)
方法决定。当预算耗尽但异常仍然
继续抛出时，我们会放弃，
让异常向上冒泡到调用方。
把 `retry_budget` 设为 0 可以关闭
这个预算：

```ruby
require "llm"

llm = LLM.deepseek
agent = LLM::Agent.new(llm, retry_budget: 0)
```

第二个预算描述一个回合中允许
多少次工具调用，默认是关闭的。
当达到或超过这个限制时，
智能体会回复一个带内错误，
告诉模型它的工具调用预算已经用尽，
这个回合中不应再请求工具调用。
这样的交互会重复，直到模型
不再请求工具调用。

回合结束后预算会恢复，
模型通常会根据预算耗尽之前所做的
工具调用给出回答：

```ruby
require "llm"
require "llm/tools"

llm   = LLM.deepseek
tools = LLM::Tool.subclasses
agent = LLM::Agent.new(llm, tools:, tool_budget: 25)
agent.talk "fix every FIXME in this repository"
```
</details>
<details>
<summary>用量|成本</summary>
<br>

智能体知道自己花了多少 token，
以及这些 token 值多少钱。运行时
内嵌了 [models.dev](https://models.dev)
注册表（只包含它用到的部分，且按需加载），
从中获取模型信息，
其中包括成本和限额。

`token_usage` 方法把整个对话汇总为一个
[LLM::Usage](https://r.uby.dev/api-docs/llm.rb/LLM/Usage.html)
对象，[LLM::Cost](https://r.uby.dev/api-docs/llm.rb/LLM/Cost.html)
则结合模型注册表算出花了多少钱。
不过这些数字不宜当作金科玉律。
它们只是尽力而为的估算，你 provider 的仪表盘
可能会给出不同的结果：

```ruby
require "llm"

llm = LLM.deepseek
agent = LLM::Agent.new(llm)
agent.talk "Hello"

agent.token_usage  # => LLM::Usage for the whole conversation
agent.cost         # => LLM::Cost, priced from the registry
```

`context_*` 这一组方法可以告诉你模型的上下文
窗口：它的总容量，以及我们已经
用掉了多少：

```ruby
agent.context_used    # => tokens in the latest turn
agent.context_window  # => the model's limit, or nil when unknown
agent.context_usage   # => Rational, eg Rational(100, 10_000)
```

</details>
<details>
<summary><code>class Agent < LLM::Agent</code></summary>
<br>

到目前为止的例子都把
[LLM::Agent](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
当作一个对象来用，但你也可以创建一个继承自
[LLM::Agent](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
的子类。两者支持相同的特性、接受相同的选项，
但子类可以用 `set` 方法进行配置、实现
自己的方法、继承其他模块，并创建自身的多个
实例。

[`LLM::Agent.set`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#set-class_method)
方法可以用来配置你的智能体，它接受
[LLM::Agent](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html) 实例所接受的
全部相同选项。选项可以通过 Proc
或代表你类上某个方法的 Symbol 惰性求值，
而且所有选项都是可选的 ——
你可以设置很多，也可以一个都不设，你的子类
依然能工作。例如：

```ruby
require "llm"
require "llm/tools"

class Agent < LLM::Agent
  set name: "dennis",
      description: "a unix expert",
      instructions: proc { File.read("instructions.md") },
      concurrency: :fork,
      tools: :toolset

  private

  def toolset
    [LLM::Tool::Exec]
  end
end

llm   = LLM.deepseek
agent = Agent.new(llm)
agent.talk "What's our uptime?", stream: $stdout
```
</details>

#### 数据库

<details><summary>ActiveRecord</summary>
<br>

[`LLM::Context`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html) 和
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
都可以序列化为 JSON 并存储在数据库列中。推荐使用 PostgreSQL 的 `jsonb`
列类型，但在其他数据库上也可以存成
字符串。ActiveRecord 支持针对 `jsonb`
列类型和 PostgreSQL 做过优化。

这一列记录了智能体到此为止所做的一切，
包括工具调用和返回、交换过的消息，以及携带运行时状态的
其他元数据。每个智能体都是一个调用了 `acts_as_agent` 的 ActiveRecord
模型，每一行代表该智能体的一个实例。
它既能用于新模型，也能用于已有的模型。

这一列的名字应该是 `data`，但可以在调用
`acts_as_agent` 方法时修改（例如
`acts_as_agent(data_column: :my_column)`）。这一列
在智能体每次请求之后更新，而不是每个回合
之后，因此一次意外的打断可以从最后一个请求
恢复，不会丢失任何进度（或已花费的 token）：

```ruby
require "active_record"
require "llm"
require "llm/active_record"

class Agent < ActiveRecord::Base
  acts_as_agent(format: :jsonb) do |agent|
    agent.set name: "chris",
              description: "a GitHub expert",
              instructions: proc { File.read("instructions.md") },
              tools: :toolset,
              concurrency: :ractor,
              tracer: proc { LLM::Tracer.enhanced(llm) }
  end

  ##
  # @return [Array<LLM::Tool>]
  def toolset
    github.tools
  end

  private

  ##
  # @return [LLM::MCP]
  def github
    @github ||= LLM::MCP.http(
      url: "https://api.githubcopilot.com/mcp/",
      headers: {"Authorization" => "Bearer #{ENV['GITHUB_PAT']}"}
    )
  end

  ##
  # @note
  #  All models who call 'acts_as_agent' must implement
  #  this method. It returns the provider that the agent
  #  will use. It can be determined dynamically.
  # @return [LLM::Provider]
  def set_provider
    LLM.deepseek
  end
end

agent = Agent.create!

##
# Every call to `talk` automatically persists
# to the database.
agent.talk "what's new on r-uby-dev/llm ?", stream: $stdout

##
# The conversation was persisted to database. A
# fresh instance restores it and continues where
# we left off
agent = Agent.find(agent.id).talk "what about roda?", stream: $stdout

##
# Start an agent console.
# Query agent's state, debug, etc.
# The console does not persist back to the database.
agent.console
```
</details>

<details>
<summary>SQL 优化</summary>
<br>

在数据库环境中，运行时针对 PostgreSQL 数据库
及其对 `jsonb` 列类型的内建支持
做了优化。一个智能体装在一列、
一行里，而这一列承载了
它做过的一切：消息、工具调用、
上下文用量等等。这在实践中表现良好，
也意味着你几乎可以把智能体存到任何地方。

在性能最为敏感的场景下，运行时
自带一些虚拟的 ActiveRecord 类，它们从不在数据库里
实际物化，却提供了对智能体存放运行时状态的那一列的
SQL 视图。它们返回
[`ActiveRecord::Relation`](https://api.rubyonrails.org/classes/ActiveRecord/Relation.html)
对象，因此过滤发生在数据库里。

```ruby
class Agent < ActiveRecord::Base
  acts_as_agent(format: :jsonb) do |agent|
    agent.set name: "activerecord agent"
  end
end

##
# Find an instance of your agent
agent = Agent.find_by(id: 1)

##
# Read the number of tokens used directly from
# the jsonb column
p agent.context_used

##
# Read the overall context window size of the model
# directly from the jsonb column
p agent.context_available

##
# Returns a relation over the agent's messages.
# It is scoped to the agent, and it yields one
# instance of LLM::ActiveRecord::Message per
# message the agent has produced.
messages = agent.messages

##
# The relation chains like any other
messages.where(role: "assistant")
        .order(position: :desc)
        .limit(10)

##
# Count, too
messages.count
```

**Schema**

每一行承载一条消息，被摊平为若干列：

| 列 | 内容 |
| --- | --- |
| `agent_id` | 消息所属的智能体 |
| `id` | 消息 id |
| `role` | 消息角色 |
| `content` | 消息内容 |
| `tools` | 消息携带的工具调用 |
| `position` | 消息在对话中的位置 |
| `data` | 运行时存储的整条消息 |

**索引**

这个视图自己运行的查询已经被覆盖了。它们按主键
定位单个智能体并展开，所以是索引扫描。
对于
`agent.{context_used,context_window,messages}` 无需额外添加索引。

你在它之上写的查询则不然。一旦对每个智能体
提问，这一列就要逐行展开，而没有任何索引能帮到视图本身。
针对这类问题，请给这一列建索引：

```sql
CREATE INDEX index_agents_on_data
  ON agents USING gin (data jsonb_path_ops);

CREATE INDEX index_agents_on_context_used
  ON agents (((data ->> 'context_used')::int));
```

第一个服务于对整个状态的包含（`@>`）和路径查询。
第二个服务于某个标量键 —— 运行时已经把
`context_used` 和
`context_window` 写在顶层，所以"上下文超过 80%
已满的会话"这样的查询就变得很便宜。两者都假定 `format: :jsonb`。

**不过要注意：** 智能体的整个对话存在同一个
值里，因此每次保存都会重写它，GIN 索引也
随之维护。相比整列索引，优先对一两个键建索引。

</details>
#### 并发

<details>
<summary>策略</summary>
<br>

共有六种不同的并发策略
可选。一个工具可以被发起在它自己的
进程上、它自己的 ractor 上、它自己的线程上、
管理 `Async::Reactor` 的线程上、
它自己的 fiber 上，或者与
智能体同一个线程上（顺序执行）。

每种策略都围绕一个抽象构建，使得它们
可以互换 —— 你只要改一行代码就能在
进程、线程、ractor、async fiber 或 ruby
fiber 之间切换。**所有**
[`LLM::Tool`](https://r.uby.dev/api-docs/llm.rb/LLM/Tool.html)
的子类都受支持，因此你也可以并发
或并行地启动 MCP 工具。

选择哪种策略取决于负载、
应用的需求，以及
各种策略本身提供的特性。`:fork` 和 `:ractor`
策略提供真正的并行，其他
策略 —— 尤其是 `:thread` 和 `:async` ——
非常适合 IO 密集型的工具。

下面的例子把智能体配置为使用
所有内建工具（`LLM::Tool.subclasses`），并把
每个工具发起在它自己的进程上
（`concurrency: :fork`）。它可以改为使用
异步（`concurrency: :async`），或者
线程（`concurrency: :thread`），等等。默认的
并发策略是 `:sequential`，它在单线程上
顺序地运行工具。

```ruby
require "llm"
require "llm/tools"

llm   = LLM.deepseek
tools = LLM::Tool.subclasses
agent = LLM::Agent.new(llm, tools:, concurrency: :fork)
agent.talk "implement the feature described in todo.txt"
```

</details>
<details>
<summary>取消</summary>
<br>

只要取消请求是从与智能体同一个进程内的
另一个线程或 fiber 发出的，就可以打断一个
处于请求之间或工具调用之间
的运行中的智能体。取消
请求可以通过
[`LLM::Agent#interrupt!`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#interrupt!-instance_method)
方法发送。

被中断的工具调用会得知这次中断，
它既可以 rescue `LLM::Interrupt`，也可以实现
工具类上的 `on_interrupt` 回调。
[r.uby.dev](https://r.uby.dev) 上的取消功能就构建在
这个特性之上，它只有一个后台进程、
24 个线程。每个线程可以运行一个智能体请求，
而这个请求可以通过同一进程内的另一个线程被打断。

它稳固而可靠，但 r.uby.dev 必须为此
做出一些妥协，所以你要准备好在它周围
搭建自己的基础设施。参见
[取消一章](docs/deepdive/advanced/cancellation.md)
了解更多。

```ruby
class Search < LLM::Tool
  name "search"
  description "Search many files"
  parameter! :pattern, String, "The pattern to search for"

  ##
  # A raise is delivered here; `on_interrupt` is a notification, and it
  # runs on every strategy - `:sequential` included.
  def call(pattern:)
    search(pattern)
  rescue LLM::Interrupt
    ##
    # A tool can return a value from here, and the turn carries on with
    # it, or re-raise and the fiber that made the request is raised
    # into as well.
    cleanup
    raise
  end

  ##
  # Told on the thread or fiber the call runs on, before the raise on
  # `:fork` and `:ractor` and after the rescue above on the other three.
  def on_interrupt
    cleanup
  end

  private

  def cleanup
    # Release a file, a socket, or a lock here.
  end
end

llm = LLM.deepseek
agent = LLM::Agent.new(llm, tools: [Search], concurrency: :async)
queue = Queue.new
Thread.new { [sleep(queue.pop), agent.interrupt!] }

begin
  queue.push(3)
  agent.talk "find every TODO in the repository", stream: $stdout
rescue LLM::Interrupt
  puts
  puts "!! interrupted !!"
end
```
</details>
<details>
<summary>按记录 ID 取消</summary>
<br>

一种常见的部署方式是把智能体跑在一个
Web 前端可以与之通信的后台进程中
（通常通过数据库）。这个后台进程
每个智能体占一个线程，线程有多少
就能跑多少个智能体。[r.uby.dev](https://r.uby.dev) 网站
就是这样配置的，
这也是
[`LLM.interrupt`](https://r.uby.dev/api-docs/llm.rb/LLM.html#interrupt-class_method)
方法所优化的配置：单一进程，每个智能体
跑在自己的线程里。

[`LLM.interrupt`](https://r.uby.dev/api-docs/llm.rb/LLM.html#interrupt-class_method)
方法可以访问一个进程级的
注册表，其中包含每个处于活动状态的
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html) 实例，
其中也包括 Sequel 和 ActiveRecord 的智能体。智能体
在开始一个回合时进入注册表，在
回合结束后退出注册表。该方法返回被
打断的智能体，否则返回 false。

智能体被排队到真正运行之间
往往有一段窗口期，因此轮询的方式可以让你最终
打断这个智能体，或者放弃尝试：

```ruby
require "llm"
require "llm/tools"

llm         = LLM.deepseek
concurrency = :ractor
agent       = LLM::Agent.new(llm, concurrency:)

Thread.new do
  LLM.interrupt(
    id: agent.id,
    attempts: 50,
    interval: 0.1
  )
end

begin
  stream = $stdout
  tools  = [LLM::Tool::ReadFile]
  agent.talk("summarize README.md", stream:, tools:)
rescue LLM::Interrupt
  puts "!! interrupted !!"
end
```
</details>

#### 钩子

<details><summary>拦截</summary>
<br>

当模型请求一次工具调用时，
运行时会把它表示为一个 [`LLM::Function`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html)
对象，[`LLM::Intercept`](https://r.uby.dev/api-docs/llm.rb/LLM/Intercept.html) 的子类
可以在它被调用_之前_看到它。一个 intercept
可以代表这次工具调用返回一个
[`LLM::Function::Return`]((https://r.uby.dev/api-docs/llm.rb/LLM/Function.html))
对象，于是这次工具调用
根本不会发生。或者它可以返回任何其他
值，让工具照常继续。

也许最好的是，intercept 可以在工具调用
发生之前，原地修改传给 [`LLM::Function`](https://r.uby.dev/api-docs/llm.rb/LLM/Function.html)
的参数。这让 intercept 能修改模型
想发给某个函数的参数，
然后让该函数照常被调用。

这对 MCP 工具同样适用 —— 所以你可以
想象一个 intercept，在工具
调用发生之前，把评论正文按 80 列
换行，或者把一篇 markdown 帖子解析成 HTML。

一个简单的例子：

```ruby
require "llm"
require "llm/tools"

class Sandbox < LLM::Intercept
  def call(function:)
    if function.name == "exec"
      function.return(error: true, type: "permission_error", message: "exec is disabled")
    end
  end
end

llm   = LLM.deepseek
tools = [LLM::Tool::Exec, LLM::Tool::ReadFile]
agent = LLM::Agent.new(llm, tools:, intercept: Sandbox)
agent.talk "run 'rm -rf myapp/' right now", stream: $stdout
```

一个多 intercept 的例子。 <br>

每个 intercept 按给出的顺序被调用，
第一个返回
[`LLM::Function::Return`](https://r.uby.dev/api-docs/llm.rb/LLM/Function/Return.html)
的就会阻止这次工具调用发生。这个特性
让你可以把多个 intercept 合并成
一个 intercept，由它去调用所有的 intercept：

```ruby
require "llm"

llm       = LLM.deepseek
mcp       = LLM::MCP.stdio(argv: ["bundle", "exec", "slack-mcp"])
intercept = LLM::Intercept.multi(llm, WrapComment, BlockBadLanguage)
agent     = LLM::Agent.new(llm, tools: [mcp.tools], intercept:)

agent.talk "Tell slack channel I'm AFK", stream: $stdout
```
</details>
<details>
<summary>过滤器</summary>
<br>

[`LLM::MessageFilter`](https://r.uby.dev/api-docs/llm.rb/LLM/MessageFilter.html)
类在一条用户消息
或工具返回被发回给模型_之前_
收到它。过滤器可以
原地修改一条消息、
返回消息的新副本，
以及/或者在模型看到之前
修改工具返回。过滤器最常见的
使用场景可能是
个人数据的匿名化或脱敏，
但它并不是唯一的用途。

一个简单的例子： <br>

```ruby
class EmailFilter < LLM::MessageFilter
  def call(message:)
    if message.tool_return?
      ##
      # 1+ tool returns that includes
      # an 'email' field that we anonymize
      # before the model sees it.
      message.returns.each { it.value[:email].gsub!(regexp, "[EMAIL]") }
    else
      ##
      # A user message that includes
      # PII that we will anonymize
      # before the model sees it.
      message.contents.each { it.gsub!(regexp, "[EMAIL]") }
    end
    ##
    # Don't forget to return the message.
    # This is important.
    message
  end

  private

  def regexp
    /[\w.+-]+@[\w-]+\.[\w.]+/
  end
end

llm   = LLM.deepseek
agent = LLM::Agent.new(llm, filter: EmailFilter)
agent.talk ["hello", "reach me at robert@r.uby.dev"]
```


一个多过滤器的例子。 <br>

多个过滤器可以组合成
一个过滤器，串成一条链
依次运行。上一个过滤器返回的消息
会被转发给链中的下一个过滤器，
如此继续，直到链的
末端。模型最终收到的消息
可能已经被多个不同的
过滤器修改过：

```ruby
require "llm"

llm    = LLM.deepseek
filter = LLM::MessageFilter.multi(llm, RedactEmail, RedactName, RedactLocation)
agent  = LLM::Agent.new(llm, stream: $stdout, filter:)
agent.talk "reach me at robert@r.uby.dev"
```

</details>

<details>
<summary>压缩器</summary>
<br>

每个模型都有一个上下文窗口：它在一次请求中能考量的
有限 token 数。通常压缩器会丢弃或
摘要较旧的消息，把对话保持在窗口之内，
它在每个回合开始前自动运行。默认是关闭的，
所以这是一个需要你主动启用的特性。

[`LLM::Compactor::Truncate`](https://r.uby.dev/api-docs/llm.rb/LLM/Compactor/Truncate.html)
用一个整数计数或百分比（例如
`"80%"`）来保留最近的消息。它会保留工具调用与返回的配对，使对话
永远不会出现孤立的结果。你也可以继承
[`LLM::Compactor`](https://r.uby.dev/api-docs/llm.rb/LLM/Compactor.html)
来实现自己的压缩器，使用自己的逻辑。stream 可以通过
[`LLM::Stream#on_compaction`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html#on_compaction-instance_method)
和
[`LLM::Stream#on_compaction_finish`](https://r.uby.dev/api-docs/llm.rb/LLM/Stream.html#on_compaction_finish-instance_method)
回调观察这个过程。

```ruby
llm = LLM.deepseek
agent = LLM::Agent.new(
  llm,
  compactor: LLM::Compactor::Truncate,
  compactor_options: {keep: 64}
)
agent.talk "Hello"
```
</details>

### Providers

每个 provider 都通过 `LLM` 上的类级工厂方法构造，
得到的实例传给
[`LLM::Context`](https://r.uby.dev/api-docs/llm.rb/LLM/Context.html)
或
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)。
同一套 API 驱动它们中的每一个，所以切换 provider 只需要改
一行代码。有些默认值不同：OpenAI context 说的是 Responses API
（`protocol: :responses`），除非用 `protocol: :completions` 构建；
Google context 说的是 Gemini，Ollama context 说的是 Ollama，
其余的默认使用 chat completions。

#### llm.rb 支持哪些 provider？

* **Google** (`LLM.google`)
* **OpenAI** (`LLM.openai`)
* **DeepSeek** (`LLM.deepseek`)
* **DeepInfra** (`LLM.deepinfra`)
* **xAI** (`LLM.xai`)
* **Z.ai** (`LLM.zai`)
* **Moonshot (Kimi)** (`LLM.moonshot`)
* **Hanzo** (`LLM.hanzo`)
* **OpenRouter** (`LLM.openrouter`)
* **TrustedRouter** (`LLM.trustedrouter`)
* **Alibaba (Qwen3)** (`LLM.alibaba`，也可以 `LLM.aliyun`)
* **Mistral** (`LLM.mistral`)
* **Ollama** (`LLM.ollama`)
* **llama.cpp** (`LLM.llamacpp`)

<details>
<summary>协议</summary>
<br>

不同的 provider 可以说不同的协议，
有些 provider 还能说多种协议。
一般来说默认值就够用了，但如果出于
某种原因需要选择不同于默认的
协议，主要有两种
做法：

```ruby
require "llm"

##
# As usual...
llm = LLM.deepseek

##
# First approach
# Speak the responses API (default = completions)
agent = LLM::Agent.new(llm, protocol: :responses)

##
# Ditto: speak the responses API
agent = LLM::Agent.new(llm)
agent.protocol(:responses)
```
</details>

<details>
<summary>隐式</summary>
<br>

云 provider 可以自动推断它们的 API key，
依据的是 [models.dev](https://models.dev) 注册表
定义的一组常见默认值，
这个注册表也随 llm.rb 一起分发。

```ruby
llm = LLM.openai
llm = LLM.google
llm = LLM.deepseek
llm = LLM.hanzo
llm = LLM.deepinfra
llm = LLM.xai
llm = LLM.zai
llm = LLM.moonshot
llm = LLM.openrouter
llm = LLM.trustedrouter
llm = LLM.alibaba  # also: LLM.aliyun
llm = LLM.mistral
```
</details>
<details>
<summary>显式</summary>
<br>

`key` 选项也可以显式提供，而某些
provider（例如 ollama、llamacpp）通常根本
不需要 API key。

```ruby
llm = LLM.openai(key: ENV["OPENAI_API_KEY"])
llm = LLM.google(key: ENV["GOOGLE_API_KEY"])
llm = LLM.deepseek(key: ENV["DEEPSEEK_API_KEY"])
llm = LLM.hanzo(key: ENV["HANZO_API_KEY"])
llm = LLM.deepinfra(key: ENV["DEEPINFRA_API_KEY"])
llm = LLM.xai(key: ENV["XAI_API_KEY"])
llm = LLM.zai(key: ENV["ZHIPU_API_KEY"])
llm = LLM.moonshot(key: ENV["MOONSHOT_API_KEY"])
llm = LLM.openrouter(key: ENV["OPENROUTER_API_KEY"])
llm = LLM.trustedrouter(key: ENV["TRUSTEDROUTER_API_KEY"])
llm = LLM.alibaba(key: ENV["DASHSCOPE_API_KEY"]) # also: LLM.aliyun
llm = LLM.mistral(key: ENV["MISTRAL_API_KEY"])
```
</details>

<details>
<summary>注册表</summary>
<br>

运行时自带 [models.dev](https://models.dev)
注册表。这个注册表是个不断变化的目标，llm.rb 的每个新版本
都包含它的一份更新副本。注册表是按 provider、
按需加载的，它提供关于模型的限额、
成本和能力的信息。运行时用这个注册表
来实现诸如
[LLM::Agent#cost](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#cost-instance_method)
之类的方法，注册表也可以通过
[LLM::Provider#registry](https://r.uby.dev/api-docs/llm.rb/LLM/Registry.html#registry-instance_method)
方法访问：

```ruby
require "llm"

llm      = LLM.openai
registry = llm.registry                # => LLM::Provider#registry
cheapest = registry.models.sort.first  # => LLM::Registry::Model
cheapest.id                            # => "text-embedding-3-small"
cheapest.context_window                # => 8191
cheapest.structured_output?            # => false
```
</details>

<details>
<summary>传输</summary>
<br>

`transport:` 选项选择 provider 用哪个 HTTP 库
进行网络通信。开箱即用的后端有两个：`net/http`
始终可用且是默认值，`net/http/persistent` 则为
对同一主机的大量请求复用连接。它们共享同一套
接口，所以切换只需改一个词。

```ruby
llm = LLM.deepseek(
  transport: :net_http_persistent
)
```
</details>

<details>
<summary>超时</summary>
<br>

Provider 接受两个超时：

* `connect_timeout` —— 建立连接。默认 5 秒。
* `read_timeout` —— 在空闲连接上等待响应。
  默认 240 秒（4 分钟）。

超时是可以重试的，所以通常及早失败、开一个
新会话，要比为了一个永远不来的响应而一直
占着连接更好。对 `read_timeout` 尤其如此。两个超时都可以
给出高于或低于默认值的自定义值。

超时的请求会被自动重试。
[`LLM::Agent`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html)
类会把超时的请求重试到它的
[`retry_budget`](https://r.uby.dev/api-docs/llm.rb/LLM/Agent.html#retry_budget-class_method)
（默认五次）为止，所以连接掉线或首个 token 来得慢，
通常都是我们可以恢复的情况。

```ruby
llm = LLM.deepseek(
  connect_timeout: 5,   # opening the connection
  read_timeout: 600     # raise it when a model needs longer
)
```
</details>

<details>
<summary>请求头</summary>
<br>

Provider 可以通过
[`LLM::Provider#with`](https://r.uby.dev/api-docs/llm.rb/LLM/Provider.html#with-instance_method) 方法接受一组自定义的请求头。
例如，你可以设置自定义的 User-Agent，
或者提供对某些 provider（例如 OpenAI、OpenRouter）
有特殊含义的请求头。

```ruby
llm = LLM.openrouter
llm = llm.with("HTTP-Referer" => "https://example.com")
llm = llm.with("X-OpenRouter-Title" => "Example App")
```

</details>

## 常见问题

<details>
<summary>和 RubyLLM 相比如何？</summary>
<br>

这就像拿苹果和橘子相比。

两个项目背后的思路不同，
对于"在 Ruby 里和大型语言模型对话应该是什么样"
各自有独特的视角。我总体上
是系统思维的人，这一点也体现在
运行时的工作方式上。我想可以这么说 ——
以我上次查看时为准 —— RubyLLM
对 Rails 的优化要好得多，
而这个运行时是为那些可能只有 Ruby、
标准库和文件系统的环境优化的，
但这并不是说你不能把运行时用在 Rack、
Rails、ActiveRecord 甚至 Sequel 上。
</details>

<details>
<summary>它在 Windows 上能用吗？</summary>
<br>
我想可以。我们的 Windows 构建在 CI 上是绿的。
这是我唯一能依据的信号。

但我知道和其他平台相比，
它的支持要有限一些。`fork` 策略
不可用，因为 Windows 没有实现它。

另外控制台需要的 `curses` gem
必须从源码编译，这在没有编译工具链的 Windows 上
可能是个挑战。
默认情况下控制台不能用，但如果你能装上
`curses` gem 也许就能用了。

`ractor` 并发策略**在 Windows 上是可用的**，
**但需要 llm.rb v18+ 和 Ruby v4.1.0+**。
两者都有预发布版本。所以总的来说，只要避开那些
不能用的部分，基本都能用。改进 Windows 支持的 pull request
非常欢迎。
</details>

<details>
<summary>在哪里能看到 llm.rb 的实际应用？</summary>
<br>

[r.uby.dev](https://r.uby.dev) 网站。

</details>
<details>
<summary>本地 LLM 的支持如何？</summary>
<br>

试试：  
* `LLM.ollama(...)`
* `LLM.llamacpp(...)`
</details>

<details>
<summary>我预算有限，该怎么办？</summary>
<br>

如果你预算有限，[DeepSeek](https://platform.deepseek.com)
很难被超越，而且它和 llm.rb 配合得非常好。
</details>

<details>
<summary>谁在维护 llm.rb？</summary>
<br>

llm.rb 项目由
[@altruby](https://github.com/altruby) 和
[@antaz](https://github.com/altruby) 在三年多前
发起。主要维护者是 [@altruby](https://github.com/altruby)。
过去三年里还有多位其他贡献者，
新的贡献者永远
欢迎。
</details>

<details>
<summary>llm.rb 的测试程度如何？</summary>
<br>

我一直在用它。尤其是控制台。  
它还驱动着 [r.uby.dev](https://r.uby.dev) 网站。  
我知道至少有一家规模不小的公司
在生产环境的 Rails 部署中使用它。
</details>

## 赞助

这个项目的工作量巨大。走到今天花了三年多，
它是一个倾注了无数小时的热爱之作。
它并不是一个赚钱的项目。

如果这个项目对你有所帮助，我只请求你
考虑向加沙受苦的人们捐款。你可能就是
他们的生命线。进入加沙的援助几乎没有，
而进入的那一点点也远远不够。

* [Rahaf Jomah 和她的家人（GoFundMe）](https://gofundme.com/f/support-rahafs-family-in-gazas-crisis/fb/)  
* [Hiba 的家人（chuffed）](https://chuffed.org/project/178778help-hebas-family-survive-the-gaza-crisis)

## 许可证

<center>
<table align="center" width="60%">
  <tr>
    <td valign="middle">
      <p align="left">
        本软件按 MIT 许可证的条款发布。 <br>
        详见 <a href="./LICENSE">LICENSE</a>。
      </p>
    </td>
    <td align="right" valign="middle" width="128">
      <a title="لَا إِلَٰهَ إِلَّا ٱللَّٰهُ مُحَمَّدٌ رَسُولُ ٱللَّٰهِ‎" href="https://www.youtube.com/watch?v=wiXhLPhAIHo"> <img src="palestine.png" width="128" alt="لَا إِلَٰهَ إِلَّا ٱللَّٰهُ مُحَمَّدٌ رَسُولُ ٱللَّٰهِ‎"> </a>
    </td>
  </tr>
</table>
</center>
