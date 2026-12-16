# Codex 接入 DBHub 配置手顺（stdio）

本文以 Windows 版 Codex 的“设置 → 插件 → MCP”操作为主，参考本机已启用的 `dbhub-mcp` 配置，采用 stdio 方式接入。

本页属于 [stdio 配置](stdio配置.md)。连接独立 HTTP 服务时，使用 [HTTP 服务器文档中的 Codex 配置](启动DBHubHTTP服务器.md#codex-http)。

**可以让 agent 根据本文档配置。** 可直接将本文路径交给 Agent，并使用以下提示：

> 请根据本文档为本机 Codex 配置 DBHub MCP。先确认 Node.js、DBHub 安装位置和现有 MCP 配置；保留其他 MCP，避免重复注册。先把仓库 configs/DBHub/DpackWebNew/ 内的全部文件（含隐藏 .env）复制到 ~/.config/dbhub/，将文中的 ~ 展开成当前用户主目录，保留工作目录 cwd。仓库模板目录的 .env 仅作为脱敏模板；已有真实 .env 不要覆盖，缺少凭据时提示我在本机填写。完成后用只读查询验证，不在对话或文档中输出密码。

## 1. 安装并确认 DBHub

在 PowerShell 中检查 Node.js 并安装 DBHub。当前官方要求 Node.js 至少为 22.5.0；本机参考配置使用全局安装。

```powershell
node --version
npm install -g @bytebase/dbhub@latest
Get-Command dbhub
```

官方依据：[DBHub 安装文档](https://dbhub.ai/installation)。如果 Codex 早于安装启动，重启 Codex，使其获得更新后的 PATH。

## 2. 准备本机运行配置

先将仓库 `configs/DBHub/DpackWebNew/` **里面的全部文件**复制到 `~/.config/dbhub/`，包括隐藏的 `.env`，不要再套一层 `DpackWebNew/`。具体命令见[复制配置到运行目录](DBHub配置手顺.md#copy-config)。已有配置时先备份并合并，保留真实 `.env`。

项目中的 `configs/DBHub/DpackWebNew/.env` 是脱敏模板，不含真实密码。包含密码的完整版请从[真实 .env 配置文件（含密码）](https://prd.ymsl.com.cn/a1share/page/site/a1stream/documentlibrary?positionedRef=workspace://SpacesStore/16ee2d12-11d1-4006-82da-b8131a11b790#target=workspace://SpacesStore/acea3e58-d012-4b2e-97db-b568e922e388)获取，再手动保存或合并到 `~/.config/dbhub/.env`；已有有效配置时先备份并合并。完整版仅用于本机运行，项目中的 `.env` 继续保留模板内容。

复制后，在 `~/.config/dbhub/.env` 中填写 3 个 Local DSN 和 6 个 UAT / PRD 密码；各文件作用见[配置内容说明](DBHub配置内容说明.md)。

文中 `~` 表示当前用户的主目录。下表及 TOML 示例使用 `~` 简写展示路径；实际填写界面或保存配置前，必须把它替换为当前机器的绝对路径。复制完成后，在 PowerShell 中执行以下命令获得参数和工作目录：

```powershell
(Resolve-Path '~/.config/dbhub/DBHub.toml').Path
(Resolve-Path '~/.config/dbhub').Path
```

若改用其他运行目录，`--config` 和 `cwd` 两处必须一起调整。

## 3. 通过设置界面添加 MCP

1. 打开 Codex **设置 → 插件 → MCP**。
2. 新增本地 STDIO MCP；已有 `dbhub-mcp` 时直接编辑该项。
3. 按下表填写配置，保存后重新启动该 MCP；若工具列表未刷新，重启 Codex 并新建会话。

界面名称以当前客户端为准；这里按本机界面字段说明，截图仅作参考。

| 界面字段 | 填写内容 | 说明 |
| --- | --- | --- |
| 名称 / 标识 | `dbhub-mcp` | 本机现有注册名，避免再新增一个重复实例 |
| 传输方式 | STDIO | 由 Codex 启动本地 DBHub 子进程 |
| 启动命令 | `dbhub` | 使用全局安装提供的命令 |
| 参数第 1 项 | `--transport` | 指定传输方式的选项名 |
| 参数第 2 项 | `stdio` | 上一项的值 |
| 参数第 3 项 | `--config` | 指定 TOML 配置文件 |
| 参数第 4 项 | `~/.config/dbhub/DBHub.toml` | 配置文件的完整路径 |
| 环境变量 | 留空 | 本方案由 DBHub 自行加载运行目录中的 `.env` |
| 环境变量传递 | 留空 | 本方案无需额外转发变量；不添加空变量项 |
| 工作目录 | `~/.config/dbhub` | 对应 `cwd`，使 DBHub 能找到 `.env` |

**四个参数分别占一项。** 不把整条命令放进“启动命令”，也不把四个参数合并成一项；路径字段无需额外包裹引号。

工作目录不是文档目录、代码仓库目录或 Node.js 安装目录。DBHub 从进程工作目录寻找 `.env`，`--config` 只决定读取哪个 TOML 文件。字段含义见 [Codex 官方配置参考](https://developers.openai.com/codex/config-reference/)；加载过程详见[配置内容说明](DBHub配置内容说明.md)。

## 4. 对应的 config.toml

界面配置对应用户级文件 `~/.codex/config.toml`。以下为路径模板；保存前将 `~` 展开为当前用户主目录的绝对路径：

```toml
[mcp_servers.dbhub-mcp]
command = "dbhub"
args = ["--transport", "stdio", "--config", '~/.config/dbhub/DBHub.toml']
cwd = '~/.config/dbhub'
```

可以通过界面配置，也可以编辑该文件，选择一种方式完成即可。已有同名表时修改原表，不能重复添加 `[mcp_servers.dbhub-mcp]`。TOML 的单引号字符串可直接书写 Windows 反斜杠路径。

若启动较慢，或需要等待远程查询完成，可按需在该表内增加：

```toml
startup_timeout_sec = 30
tool_timeout_sec = 240
```

这是可选调整，本机现有表未显式设置这两个值。当前 DBHub 远程数据源的 `query_timeout` 为 180 秒；客户端工具调用若仍使用较短超时，会先于数据库结束等待。不同超时的作用见[配置内容说明](DBHub配置内容说明.md)。

## 5. 验证配置

1. 确认 MCP 已启用，并能发现 DBHub 的 `search_objects_*`、`execute_sql_*` 工具。
2. 先选择一个可访问的 Local 数据源，执行下面的只读 SQL：

```sql
SELECT current_database() AS database_name, current_user AS user_name, now() AS checked_at;
```

3. 核对结果确实属于选定环境。可给 Agent 下达：“使用 `DpackWebNewSdLocal` 执行上述只读查询，并报告数据库名称。”
4. 验证 UAT / PRD 前，按[数据库连接配置说明](DBHub配置手顺.md)在 aws-unit 中启动对应环境的转发，核对本地端口，再显式选择相应数据源。

当前配置包含 9 个数据源，每个数据源均提供 `search_objects`、`execute_sql`、`explain_sql`、`health_check`，共 36 个内置工具；实际显示名称包含客户端添加的命名空间前缀。启用新增工具后重启 MCP，以刷新发现结果。Local SQL 允许读写，UAT / PRD SQL 只读；远程数据源延迟连接，工具出现不等于转发、凭据和数据库连接已经验证成功。

可再选择同一数据源调用 `explain_sql`，输入 `SELECT 1` 查看计划；调用 `health_check` 时无需参数。UAT 使用 SD `25435`、MD `25436`、YIMM `25437`；PRD 使用 SD `25432`、MD `25433`、YIMM `25434`，应在 aws-unit 中选择对应的 Agent 转发。

## 6. 常见问题

| 现象 | 检查内容 |
| --- | --- |
| 找不到 `dbhub` / `ENOENT` | 检查全局安装、Codex 的 PATH；重启客户端后重试 |
| Windows 命令包装器启动失败 | 可参照下方替代配置，使用 `node.exe` 加 DBHub 真实入口 |
| 提示 `unset environment variable(s)` | 检查工作目录、`.env` 是否存在、变量名大小写及是否填写完整 |
| 数据库认证失败 | 检查是否仍为 `REDACTED_*`、凭据是否已轮换；修改运行目录 `.env` 后重启 MCP |
| 远程连接拒绝或超时 | 检查 AWS 凭据、aws-unit 中对应转发的运行状态、目标 RDS 和本地端口 |
| 修改配置后看不到新工具 | 重启 DBHub MCP，必要时重启 Codex / 新建会话 |

本机 Codex 的 `command = "dbhub"` 已有配置参考；如果另一台机器无法启动命令包装器，可改为原生可执行文件方式。下面以用户目录中的 fnm 安装为例，使用前将 `~` 展开，并确认 Node.js 和 DBHub 的实际安装位置：

```toml
[mcp_servers.dbhub-mcp]
command = '~/AppData/Roaming/fnm/aliases/default/node.exe'
args = [
  '~/AppData/Roaming/fnm/aliases/default/node_modules/@bytebase/dbhub/dist/index.js',
  "--transport", "stdio", "--config",
  '~/.config/dbhub/DBHub.toml',
]
cwd = '~/.config/dbhub'
```

此配置替换原来的同名表。定位安装路径的方法见 [DeepSeek Harness 配置手顺](DeepSeek-Harness配置手顺.md)。

## 官方文档与参考

- [Codex MCP 配置](https://developers.openai.com/codex/mcp/)
- [Codex 配置字段参考](https://developers.openai.com/codex/config-reference/)
- [DBHub 命令行参数](https://dbhub.ai/config/command-line)
- [DBHub TOML 配置](https://dbhub.ai/config/toml)

整理日期：2026-12-14。本文记录配置步骤，不包含真实账号密码。
