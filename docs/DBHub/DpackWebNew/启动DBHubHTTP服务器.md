# 启动 DBHub HTTP 服务器

HTTP 方式将 DBHub 作为独立服务运行，Codex 和 DeepSeek Harness 通过同一个 MCP URL 接入。本文以 Windows 本机服务 `http://127.0.0.1:8090/mcp` 为例，使用 Streamable HTTP。

由客户端自动启动 DBHub 子进程的方案见 [stdio 配置](stdio配置.md)。本文的 HTTP 参数与接口已按本机 DBHub 1.7.0 实测核对；其他版本可参考[官方命令行参数](https://dbhub.ai/config/command-line)。

## 1. 准备配置和数据库连接

1. 确认已安装 Node.js 和 DBHub，可在 PowerShell 中运行 `node --version`、`Get-Command dbhub`。尚未安装时，参考 [DBHub 安装文档](https://dbhub.ai/installation)。
2. 在本仓库根目录按[复制配置到运行目录](DBHub配置手顺.md#copy-config)执行，将 `configs/DBHub/DpackWebNew/` 内的 `DBHub.toml` 和隐藏文件 `.env` 复制到 `~/.config/dbhub/`。
3. 确认运行 HTTP 服务器的机器能够访问 Local DSN 指向的数据库。
4. 查询 UAT / PRD 前，在这台机器上的 aws-unit 中启动对应业务库的 Agent 转发。

仓库中的 `.env` 是脱敏模板，复制后需在本机运行目录填写真实 DSN 和数据库密码。已有有效 `.env` 时先备份并合并，保留原有凭据；配置仓库用于同步模板，HTTP 服务实际读取本机运行副本。

| 用途 | 本机端口 |
| --- | --- |
| DBHub HTTP 服务、Workbench 和 MCP 接口 | `8090` |
| UAT SD / MD / YIMM 转发 | `25435` / `25436` / `25437` |
| PRD SD / MD / YIMM 转发 | `25432` / `25433` / `25434` |

客户端访问的是 HTTP 服务端口 `8090`。数据库转发端口由服务端的 `DBHub.toml` 使用，具体路由见[数据源和端口](DBHub配置手顺.md#数据源和端口)。

## 2. 启动 HTTP 服务器

在 PowerShell 中执行：

```powershell
$dbhubRunDir = Join-Path $env:USERPROFILE '.config/dbhub'
Set-Location -LiteralPath $dbhubRunDir
dbhub --transport http --host 127.0.0.1 --port 8090 --config '.\DBHub.toml'
```

保持这个终端运行。结束服务时在该终端按 `Ctrl+C`。其中 `--host 127.0.0.1` 将示例服务绑定到本机回环地址；`Set-Location` 让 DBHub 能从工作目录读取 `.env`，`--config` 指定数据源配置。

启动时使用上面的本机运行目录；仓库中的 `docs/DBHub/` 是文档目录，`configs/DBHub/DpackWebNew/` 是模板目录。模板更新后，先比较并合并到运行目录，再重启需要重新加载配置的服务。

| 地址 | 用途 |
| --- | --- |
| `http://127.0.0.1:8090/` | 浏览器中的 Workbench |
| `http://127.0.0.1:8090/mcp` | Codex、DeepSeek Harness 的 MCP URL |
| `http://127.0.0.1:8090/healthz` | HTTP 服务健康检查 |

如果全局 `dbhub` 命令在本机无法使用，可先按 [DeepSeek-Harness stdio 手顺](DeepSeek-Harness配置手顺.md)中的安装路径定位步骤找到 `node.exe` 和 DBHub 的 JS 入口，再使用相同 HTTP 参数启动：

```powershell
# 将下面两个路径替换为本机实际安装位置；工作目录仍为 ~/.config/dbhub。
& 'C:\path\to\node.exe' 'C:\path\to\node_modules\@bytebase\dbhub\dist\index.js' --transport http --host 127.0.0.1 --port 8090 --config '.\DBHub.toml'
```

### 可选：启用 HTTP 令牌认证

未配置 `DBHUB_AUTH_TOKEN` 或 `--auth-token` 时，DBHub 默认不要求 HTTP 令牌。如需启用，先停止服务，在启动终端中设置自己的令牌，再运行上面的 HTTP 启动命令：

```powershell
$env:DBHUB_AUTH_TOKEN = '替换为你设置的令牌'
```

客户端需要发送相同的 Bearer 令牌。该令牌用于访问 HTTP 服务，与 PostgreSQL 密码、AWS 凭据分别管理。`/healthz` 不要求令牌，具体行为见[官方 HTTP 认证说明](https://dbhub.ai/config/command-line)。

## 3. 检查服务

另开一个 PowerShell 窗口：

```powershell
Invoke-WebRequest -Uri 'http://127.0.0.1:8090/healthz' |
    Select-Object StatusCode, Content
```

正常应返回 `200` 和 `OK`，浏览器可打开 `http://127.0.0.1:8090/` 查看 Workbench。`/mcp` 用于 MCP 协议请求，客户端必须填写包含 `/mcp` 的完整 URL。

健康检查只确认 HTTP 服务可用。后面两个章节配置完客户端后，还要选择具体数据源执行查询，才能确认数据库网络和认证正常。

HTTP 服务沿用同一份 `DBHub.toml`：9 个数据源、36 个内置工具，Local SQL 允许读写，UAT / PRD SQL 只读且保留 200 行返回上限。多个客户端连接同一进程时，共用该进程中的数据源连接池。

## 4. 日常维护与排查

| 情况 | 操作 |
| --- | --- |
| 服务提示端口占用 | 确认占用来源，或选择其他 HTTP 端口，并同步修改两个客户端的 URL |
| 找不到 `.env` 或环境变量未设置 | 确认在运行配置目录启动，核对 `.env` 的变量名和内容 |
| HTTP 返回 `401` | 核对服务端是否启用令牌，以及客户端发送的令牌是否一致 |
| HTTP 返回 `403` | 核对访问主机名及服务端 `--allowed-hosts` 设置 |
| 工具可见但 UAT / PRD 查询失败 | 检查服务器机器上的 aws-unit 转发、AWS 凭据和 `25432`～`25437` 端口 |
| 修改 `.env` | 重启 HTTP 服务器，使服务端重新加载凭据 |
| 修改工具配置后客户端仍显示旧列表 | 重新连接或重启客户端 MCP，使其重新发现工具 |

若以后让其他机器接入，客户端 URL 应填写服务器可达的地址；同时按[官方 HTTP 配置](https://dbhub.ai/config/command-line)设置服务端监听、允许的主机名及认证。客户端保存 URL 和认证信息，数据库配置及 aws-unit 转发由服务器机器维护。

## 5. Codex 配置 HTTP MCP {#codex-http}

先确保上面的 HTTP 服务器已经运行，再打开 Codex 的 MCP 管理入口，选择 Streamable HTTP。填写名称 `dbhub-mcp-http` 和 URL `http://127.0.0.1:8090/mcp`，保存并重新连接；具体界面名称以当前客户端为准。

也可编辑 `~/.codex/config.toml`，添加或修改已有的 HTTP 注册项：

```toml
[mcp_servers.dbhub-mcp-http]
url = "http://127.0.0.1:8090/mcp"
enabled = true
startup_timeout_sec = 30
tool_timeout_sec = 240
```

如果已有同名表，直接修改原表。由原 stdio 方式切换时，将原来的 `dbhub-mcp` 注册项在其原配置表中设置为 `enabled = false`，避免客户端再启动一份 DBHub。HTTP 项只连接既有服务，服务进程和工作目录由前面的启动步骤管理。

如果服务端启用了 HTTP 令牌，在同一个 HTTP 配置表中增加：

```toml
bearer_token_env_var = "DBHUB_AUTH_TOKEN"
```

确保启动 Codex 的进程环境中存在该变量。Codex 不会因为服务端 `.env` 中存在这个值，就自动读取服务器的环境变量。

保存后重新连接 MCP，确认发现 36 个内置工具。选择可访问的 Local 数据源执行：

```sql
SELECT current_database() AS database_name, current_user AS user_name, now() AS checked_at;
```

核对返回数据库，并按需验证 UAT / PRD。客户端配置字段见 [Codex MCP 官方说明](https://developers.openai.com/codex/mcp/)。

## 6. DeepSeek Harness 配置 HTTP MCP {#deepseek-harness-http}

打开实际使用的 profile 配置，例如 `~/.dsh/profiles/desktop/cordis.patch.yml`。找到现有的 `id: mcp-dbhub`，将其 MCP `config` 改为 HTTP 配置；保留同一个服务的 `id` 和 `serverName`，避免同时注册两个同名服务。

```yaml
- insert:
    - id: mcp-dbhub
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: dbhub
        transport: streamable-http
        url: 'http://127.0.0.1:8090/mcp'
        startupTimeoutMs: 30000
        toolCallTimeoutMs: 240000
```

这里的传输值是 `streamable-http`。插件连接已经运行的 HTTP 服务器，本地启动程序、参数和工作目录改由服务器启动步骤负责。

如果服务端启用了 HTTP 令牌，在上面的 `config` 中增加：

```yaml
headers:
  Authorization: !!js "'Bearer ' + process.env.DBHUB_AUTH_TOKEN"
```

确保启动 DeepSeek Harness 的进程环境中存在 `DBHUB_AUTH_TOKEN`，并与服务端一致。上述 `headers` 与 `url`、`transport` 处于同一层级；未启用令牌时可省略。

保存 patch 并重启 DeepSeek Harness。确认 DBHub 的 36 个工具已出现，再选择 Local 数据源执行前一章节的只读查询；访问 UAT / PRD 前，确认 HTTP 服务器机器上的对应 Agent 转发已经运行。

插件字段及超时单位见 [DeepSeek Harness MCP Client 官方说明](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/mcp/mcp-client/README.zh.md)。
