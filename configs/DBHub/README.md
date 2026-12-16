# DBHub 配置

DBHub 配置按使用场景分目录保存。

| 场景 | 配置目录 | 文档 |
| --- | --- | --- |
| DpackWebNew | `DpackWebNew/`：数据源配置和脱敏 `.env` 模板 | [DpackWebNew 配置手顺](../../docs/DBHub/DpackWebNew/DBHub配置手顺.md) |

更多说明见 [DBHub 文档](../../docs/DBHub/index.md)。

客户端接入可选择 [stdio 配置](../../docs/DBHub/DpackWebNew/stdio配置.md)，或[启动 DBHub HTTP 服务器](../../docs/DBHub/DpackWebNew/启动DBHubHTTP服务器.md)后让 Codex、DeepSeek Harness 共用服务。

使用前，手动将 `DpackWebNew/` 里面的全部文件（包括隐藏的 `.env`）复制到 `~/.config/dbhub/`，不要在目标内再创建 `DpackWebNew/` 层。`~` 表示当前用户的主目录；已有配置时先备份并合并，保留真实 `.env`。

UAT / PRD 的 AWS SSM 本地转发由 aws-unit 统一管理。查询远程数据库前，在 aws-unit 中启动 `dpackwebnew` 项目下对应环境和业务库的 Agent 转发，并确认本地端口与 `DBHub.toml` 一致：UAT SD、MD、YIMM 分别使用 `25435`、`25436`、`25437`；PRD SD、MD、YIMM 分别使用 `25432`、`25433`、`25434`。

9 个数据源均显式启用 `search_objects`、`execute_sql`、`explain_sql`、`health_check`，共 36 个内置 MCP 工具。本地 SQL 允许读写；UAT / PRD 的 SQL 只读，并保留每次最多返回 200 行。具体工具策略与端口路由见[配置内容说明](../../docs/DBHub/DpackWebNew/DBHub配置内容说明.md)。
