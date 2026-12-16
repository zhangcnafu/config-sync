# DBHub 配置内容说明

本文以**已将 DpackWebNew 场景配置复制到 `~/.config/dbhub/`** 为前提，说明运行目录中各文件的用途，以及客户端如何加载配置、凭据、数据源和工具。

文中 `~` 表示当前用户的主目录。除明确标注“仓库”的路径外，下文讨论的都是复制到用户目录后的运行配置。客户端接入步骤见 [Codex 配置手顺](Codex配置手顺.md)和 [DeepSeek Harness 配置手顺](DeepSeek-Harness配置手顺.md)。

本页的客户端启动链路以 [stdio 配置](stdio配置.md)为例。HTTP 方式由独立服务器加载同一套本机运行配置，客户端填写 MCP URL，详见[启动 DBHub HTTP 服务器](启动DBHubHTTP服务器.md)。

## 1. 从仓库复制到运行目录

| 项目 | 路径 / 要求 |
| --- | --- |
| 复制来源（相对仓库根目录） | `configs/DBHub/DpackWebNew/` |
| 复制目标 | `~/.config/dbhub/` |
| 复制内容 | `DBHub.toml` 和隐藏文件 `.env` |
| 复制方式 | 把子目录里的文件直接复制到目标，不额外创建 `DpackWebNew/` 层 |

尚未复制时，先按[复制配置到运行目录](DBHub配置手顺.md#copy-config)执行，其中给出了包含隐藏 `.env` 的 PowerShell 复制命令。已有运行配置时先备份并合并，保留已有真实 `.env`。

复制完成后的目录应为：

```text
~/.config/dbhub/
├── DBHub.toml
└── .env
```

项目中的 `configs/DBHub/DpackWebNew/.env` 是脱敏模板，不含真实密码。包含密码的完整版请从[真实 .env 配置文件（含密码）](https://prd.ymsl.com.cn/a1share/page/site/a1stream/documentlibrary?positionedRef=workspace://SpacesStore/16ee2d12-11d1-4006-82da-b8131a11b790#target=workspace://SpacesStore/acea3e58-d012-4b2e-97db-b568e922e388)获取，再手动保存或合并到 `~/.config/dbhub/.env`；已有有效配置时先备份并合并。完整版仅用于本机运行，项目中的 `.env` 继续保留模板内容。

在 `~/.config/dbhub/.env` 中填写真实 DSN 和密码后，客户端的 `--config` 指向 `~/.config/dbhub/DBHub.toml`，`cwd` 指向 `~/.config/dbhub/`。这两个字段填写时使用展开后的绝对路径，可在 PowerShell 中查看：

```powershell
(Resolve-Path '~/.config/dbhub').Path
(Resolve-Path '~/.config/dbhub/DBHub.toml').Path
```

不要假定 MCP 参数或配置文件中的字符串会自动展开 `~`。文档目录和仓库模板目录都不是本方案的运行目录。

仓库中的 `.env` 只保留脱敏值；真实凭据只在复制后的 `~/.config/dbhub/.env` 中维护。模板中的数据库用户名、库名、AWS profile 和网络端点仍需按实际环境核对。

## 2. 运行目录中的每个文件干什么

下表均说明**复制到 `~/.config/dbhub/` 后**的文件。日常修改 DBHub 配置和填写数据库凭据时，使用这些运行副本；AWS SSM 本地转发在 aws-unit 中统一管理。

| 运行文件 | 作用 | 何时修改 |
| --- | --- | --- |
| `~/.config/dbhub/DBHub.toml` | 定义 9 个数据源、连接选项和工具限制；由 `--config` 显式加载 | 增删库、修改端口、超时或只读策略时 |
| `~/.config/dbhub/.env` | 供 TOML 的 `${变量名}` 引用；复制后填写真实 DSN 和密码 | 初始化或凭据轮换时 |

修改仓库模板不会自动更新这些运行副本。仓库模板更新后，需手动比较并复制需要的变更到运行目录，合并时保留真实 `.env`。

以下是相关客户端、AWS 和程序文件；它们不在本次复制范围内：

| 文件或目录 | 作用 |
| --- | --- |
| `~/.codex/config.toml` | Codex 的 MCP 注册配置，保存 `command`、`args`、`cwd` 等 |
| `~/.dsh/profiles/desktop/cordis.patch.yml` | DSH desktop profile 的插件补丁，保存 DBHub MCP 客户端行 |
| `~/.aws/config`、`~/.aws/credentials` | AWS CLI 的 profile 和认证资料，由既有登录流程维护 |
| aws-unit 的转发配置 | 维护对应环境的 AWS profile、目标节点、RDS 地址和本地监听端口 |
| 全局安装的 `@bytebase/dbhub/dist/index.js` | DBHub 的实际程序入口，由 npm 安装 |
| `node.exe` | 执行 DBHub JS 程序的 Node.js 运行时 |
| `~/.agents/skills/dbhub` | 可选的 DBHub Agent Skill，指导“先探索结构、再执行 SQL” |

## 3. 客户端到数据库的关系

```text
Codex config.toml / DSH cordis.patch.yml
    │ command + args + cwd
    ▼
DBHub 子进程（stdio）
    ├── 从 cwd（~/.config/dbhub/）寻找并加载 .env
    ├── 读取 --config 指定的 ~/.config/dbhub/DBHub.toml
    ├── 将 ${变量名} 替换为进程环境变量值
    └── 注册各数据源的 MCP 工具
            ├── Local：按完整 DSN 连接数据库
            └── UAT / PRD：127.0.0.1:2543x → aws-unit 管理的 SSM 转发 → RDS:5432
```

SSM 本地转发由 aws-unit 统一管理，查询远程数据源前需在 `dpackwebnew` 项目中启动对应环境和业务库的 Agent 转发。UAT SD、MD、YIMM 分别使用 `25435`、`25436`、`25437`；PRD SD、MD、YIMM 分别使用 `25432`、`25433`、`25434`。这些端口来自 AWS-Unite 的 `config/connections.local.json`，对应关系见[数据源和端口](DBHub配置手顺.md#数据源和端口)。转发的本地地址和端口需与 DBHub 配置一致。DBHub 仍使用 PostgreSQL 用户名密码登录；AWS 凭据用于建立转发，本套配置未开启 RDS IAM 数据库认证。

## 4. command、args 和 cwd

| 项目 | 含义 | 本套配置的例子 |
| --- | --- | --- |
| `command` | 客户端启动的程序 | Codex 为 `dbhub`；本机 DSH 为 `node.exe` 的绝对路径 |
| `args` | 传给程序的有序参数列表，每项独立传递 | `--transport`、`stdio`、`--config`、配置文件路径 |
| `--transport stdio` | 使用 MCP 标准输入输出通信 | 由 Agent 启动子进程，无 HTTP 服务端口 |
| `--config` | 指定要读取的 TOML 配置文件 | `~/.config/dbhub/DBHub.toml` |
| `cwd` / 工作目录 | DBHub 子进程的当前工作目录 | `~/.config/dbhub` |

DSH 的 `command` 是 Node.js 时，`args` 的第 1 项是 DBHub 的 JS 入口，之后才是 DBHub 参数。Codex 直接使用 `dbhub` 时不需要这一项。

`cwd` 不会因 `--config` 指向某个文件而自动切换。按本机 DBHub 1.7.0 的实现，普通安装运行时会优先查找 `cwd/.env`，另有程序安装位置的回退搜索；不会以任意 `--config` 文件所在目录作为 `.env` 的默认查找目录。因此本方案始终显式设置 `cwd`，并把真实 `.env` 放在那里。开发模式的 `.env.local` 优先规则不用于本文的普通全局安装方式。

下面的手动命令可帮助理解工作目录；日常 stdio 接入由客户端自动启动，无需额外手动运行一份服务：

```powershell
Set-Location '~/.config/dbhub'
dbhub --transport stdio --config '.\DBHub.toml'
```

官方依据：[DBHub 命令行选项](https://dbhub.ai/config/command-line)、[环境文件加载实现](https://github.com/bytebase/dbhub/blob/main/src/config/env.ts)、[Codex 配置参考](https://developers.openai.com/codex/config-reference/)。

## 5. 环境变量从哪里来

| 位置 / 字段 | 含义 | 本方案如何使用 |
| --- | --- | --- |
| `.env` | DBHub 自行读取的环境变量文件 | 存放真实 DSN 和密码 |
| TOML 中 `${SdLocalDsn}` 等 | 从 DBHub 进程环境读取对应值 | 不把真实 DSN 写进 TOML |
| Codex“环境变量” / `env` | 客户端为子进程显式设置变量 | 本方案留空 |
| Codex“环境变量传递” / `env_vars` | 允许将指定变量从客户端环境传给子进程 | 本方案无需额外设置 |
| DSH `config.env` | 向子进程附加环境变量 | 本方案无需填写 |

本机 DBHub 使用 dotenv 的默认加载方式；如果子进程环境中已有同名变量，`.env` 通常不会覆盖它。出现“已经改了 `.env`，仍使用旧值”的情况时，检查客户端或父进程是否仍提供旧的同名变量。

### ~/.config/dbhub/.env 变量清单

| 变量 | 被哪个数据源使用 | 值的形式 |
| --- | --- | --- |
| `SdLocalDsn` | `DpackWebNewSdLocal` | 完整 PostgreSQL DSN |
| `MdLocalDsn` | `DpackWebNewMdLocal` | 完整 PostgreSQL DSN |
| `YimmLocalDsn` | `DpackWebNewYimmLocal` | 完整 PostgreSQL DSN |
| `UatSdPassword` | `DpackWebNewSdUat` | 数据库密码 |
| `UatMdPassword` | `DpackWebNewMdUat` | 数据库密码 |
| `UatYimmPassword` | `DpackWebNewYimmUat` | 数据库密码 |
| `PrdSdPassword` | `DpackWebNewSdPrd` | 数据库密码 |
| `PrdMdPassword` | `DpackWebNewMdPrd` | 数据库密码 |
| `PrdYimmPassword` | `DpackWebNewYimmPrd` | 数据库密码 |

变量名区分大小写，应与 TOML 引用完全一致。示例仅展示格式：

```dotenv
SdLocalDsn=postgres://REDACTED_USER:REDACTED_PASSWORD@db.example.com:5432/example_sd
UatSdPassword=REDACTED_PASSWORD
```

这只是两个变量的格式示例，不是完整可运行的 `.env`。完整模板已从仓库 `configs/DBHub/DpackWebNew/.env` 复制到 `~/.config/dbhub/.env`，实际连接使用后者中填写的值。DSN 内的账号密码若含 `@`、`:` 等 URL 保留字符，需正确进行 URL 编码；独立 `password` 字段使用原始密码，不做 DSN URL 编码。

缺少被引用的变量会在加载 TOML 时被检测出来，`lazy = true` 不会免除变量解析。所有引用都应具备；脱敏占位值只能说明变量存在，不能用于真实认证。规则见 [DBHub 环境变量插值](https://dbhub.ai/config/toml#environment-variable-interpolation)。

## 6. ~/.config/dbhub/DBHub.toml 中的数据源

`[[sources]]` 的每一项定义一个数据库。当前配置同时使用完整 DSN 和分项连接参数两种形式：Local 使用 `dsn`，UAT / PRD 使用 `type`、`host`、`port`、`database`、`user`、`password`。

| 字段 | 作用 | 当前远程数据源的值 |
| --- | --- | --- |
| `id` | 唯一数据源标识，用于工具后缀和 `tools.source` 引用 | 例如 `DpackWebNewSdUat` |
| `description` | 帮助 Agent 识别用途和环境 | 标注 UAT / PRD、业务库及只读用途 |
| `type` | 数据库驱动类型 | `postgres` |
| `host` | 客户端连接的地址 | `127.0.0.1`，即 aws-unit 管理的本地转发入口 |
| `port` | 本机监听端口，与 aws-unit 的 Agent 路由 `local` 一致 | UAT SD / MD / YIMM 为 `25435` / `25436` / `25437`；PRD 为 `25432` / `25433` / `25434` |
| `database` | 目标 PostgreSQL 库名 | 各业务环境对应库名 |
| `user` | PostgreSQL 登录用户 | 当前直接保存在 TOML 中 |
| `password` | PostgreSQL 登录密码 | 引用 `.env` 的 `${...Password}` |
| `sslmode` | PostgreSQL TLS 设置 | `require`，加密但不校验服务器证书 |
| `lazy` | 是否推迟到首次使用时连接 | `true` |
| `connection_timeout` | 连接等待时限，单位秒 | `15` |
| `query_timeout` | 数据库查询时限，单位秒 | `180` |
| `pool_max_connections` | 每个 DBHub 进程、每个数据源的连接池上限 | `2` |

这些值依据复制到运行目录的场景模板记录，字段定义见 [DBHub Source Options](https://dbhub.ai/config/toml#source-options)。本地源未设置 `lazy`，启动时需要相应数据库可访问；远程源即使工具已经注册，也可能在首次访问时因隧道或凭据问题连接失败。

## 7. tools 与只读限制

当前所有 9 个数据源都显式启用 4 个内置工具，共 36 个 MCP 工具。启用哪些工具与 SQL 能否写入是两项配置：UAT / PRD 同样开放全部内置工具，只在 `execute_sql` 上限制只读。例如：

```toml
[[tools]]
name = "search_objects"
source = "DpackWebNewSdUat"

[[tools]]
name = "execute_sql"
source = "DpackWebNewSdUat"
readonly = true
max_rows = 200

[[tools]]
name = "explain_sql"
source = "DpackWebNewSdUat"

[[tools]]
name = "health_check"
source = "DpackWebNewSdUat"
```

`source` 必须与某个 `sources.id` 完全一致。`readonly` 和 `max_rows` 是工具级设置，放在 `[[tools]]` 中。

| 内置工具 | Local | UAT / PRD |
| --- | --- | --- |
| `search_objects` | 开放对象检索 | 开放对象检索 |
| `execute_sql` | `readonly = false`，允许读写，不设置 `max_rows` | `readonly = true`，保留 `max_rows = 200` |
| `explain_sql` | 开放执行计划 | 开放执行计划 |
| `health_check` | 开放健康检查 | 开放健康检查 |

未为某个源配置 `[[tools]]` 时，DBHub 仅默认启用 `search_objects`、`execute_sql`，不会自动开放另外两个工具；一旦某个源有任意工具配置，就只启用该源列出的工具。因此本套配置为每个源列出完整的 4 项。自定义工具需要另外定义具体 SQL，不计入上述 36 个内置工具。详见[工具默认行为](https://dbhub.ai/tools/overview)。

`explain_sql` 只生成执行计划，不执行目标 SQL；输入为原始 SQL，不添加 `EXPLAIN` 或 `ANALYZE`。`health_check` 读取连接状态和缓存命中率。二者不需要配置 `readonly` 或 `max_rows`。详见 [explain_sql](https://dbhub.ai/tools/explain-sql)和 [health_check](https://dbhub.ai/tools/health-check)。

DBHub 的 SQL 只读限制不会修改数据库账号本身的授权；Local 实际能执行哪些写入仍取决于账号权限。返回行数与只读规则见 [execute_sql](https://dbhub.ai/tools/execute-sql)。

多数据源时，DBHub 工具名称附加 source ID，例如 `execute_sql_DpackWebNewSdUat`；客户端还可能添加自己的命名空间前缀。使用前应通过 source ID 确认环境，不能只看 `execute_sql` 这个通用名称。

## 8. 四类超时要分清

| 层级 | 字段 | 单位 / 当前值 | 控制什么 |
| --- | --- | --- | --- |
| 数据库连接 | DBHub `connection_timeout` | 秒；远程源 `15` | 建立数据库连接等连接等待 |
| 数据库查询 | DBHub `query_timeout` | 秒；远程源 `180` | SQL 执行等待 |
| MCP 启动 | Codex `startup_timeout_sec` / DSH `startupTimeoutMs` | 秒 / 毫秒；本机 DSH `30000` | 启动服务、完成握手和初始发现 |
| MCP 工具调用 | Codex `tool_timeout_sec` / DSH `toolCallTimeoutMs` | 秒 / 毫秒 | 客户端等待一次工具调用完成 |

客户端等待时间过短时，即使数据库的查询超时为 180 秒，客户端仍可能提前返回超时。需要完整等待这类查询时，可按需采用 Codex `tool_timeout_sec = 240`，或 DSH `toolCallTimeoutMs: 240000`；这两项是本文给出的可选调整，不属于本机原有配置。

客户端超时不等于数据库端 SQL 已被取消。相关字段见 [Codex 官方参考](https://developers.openai.com/codex/config-reference/)、[DSH MCP Client](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/mcp/mcp-client/README.md)和 [DBHub 查询超时](https://dbhub.ai/config/toml#query-timeout)。

## 9. 修改后怎样生效

| 改动 | 操作 |
| --- | --- |
| 修改客户端启动命令、参数或 cwd | 保存客户端配置，重新启动 MCP / 客户端 |
| 修改 `~/.config/dbhub/.env` | 重新启动 MCP，确保重新加载凭据 |
| 增删数据源或启停工具 | DBHub 支持 TOML 热重载；本套 stdio 接入仍重新启动 MCP，以刷新工具列表 |
| 修改既有数据源选项 | DBHub 支持 TOML 热重载；检查日志和查询结果，必要时重启 |
| 修改 aws-unit 转发配置 | 在 aws-unit 中重启对应转发；调整本地地址或端口时同步修改 DBHub 的 `host` / `port` |

DBHub 的 TOML 热重载不意味着客户端一定立即发现新增工具，也不应据此假设真实 `.env` 已重新读取。STDIO 的工具发现限制见[官方热重载说明](https://dbhub.ai/config/toml#hot-reload)。

## 10. 对应官方资料

| 内容 | 官方资料 |
| --- | --- |
| 安装要求与全局命令 | [DBHub Installation](https://dbhub.ai/installation) |
| stdio / HTTP、启动参数 | [DBHub Command-Line Options](https://dbhub.ai/config/command-line) |
| sources、tools、插值、热重载 | [DBHub TOML Configuration](https://dbhub.ai/config/toml) |
| `.env` 搜索与加载实现 | [DBHub 官方源码 env.ts](https://github.com/bytebase/dbhub/blob/main/src/config/env.ts) |
| 对象检索 | [search_objects](https://dbhub.ai/tools/search-objects) |
| SQL、只读和返回行数 | [execute_sql](https://dbhub.ai/tools/execute-sql) |
| 执行计划 | [explain_sql](https://dbhub.ai/tools/explain-sql) |
| 连接状态和缓存命中率 | [health_check](https://dbhub.ai/tools/health-check) |
| Codex MCP 接入 | [Codex MCP](https://developers.openai.com/codex/mcp/) |
| Codex command / args / cwd / env / 超时 | [Codex Configuration Reference](https://developers.openai.com/codex/config-reference/) |
| DSH MCP 插件及配置字段 | [DSH MCP Client](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/mcp/mcp-client/README.md) |
| DSH profile / patch | [DeepSeek Harness Architecture](https://github.com/deepseek-ai/deepseek-harness/blob/master/docs/architecture.md#profiles-and-bundles) |
| Windows 命令包装器与子进程 | [Node.js Child Process](https://nodejs.org/api/child_process.html#spawning-bat-and-cmd-files-on-windows) |
| AWS SSM 隧道 | [Session Manager 远程主机端口转发](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html#sessions-remote-port-forwarding) |
| SSM 本机插件 | [安装 Session Manager Plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) |

整理日期：2026-12-14；本机 DBHub 安装版本为 1.7.0。公共文档可能随版本更新，模板初始值来自仓库 `configs/DBHub/DpackWebNew/`，实际生效值以 `~/.config/dbhub/` 中的运行配置为准。
