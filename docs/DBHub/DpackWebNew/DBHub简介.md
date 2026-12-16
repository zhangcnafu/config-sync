# DBHub 简介

DBHub 是 Bytebase 开源的数据库 MCP Server，让 Codex、DeepSeek Harness 等 Agent 通过 MCP 检索数据库结构、执行 SQL。它支持 PostgreSQL、MySQL、MariaDB、SQL Server、Oracle、SQLite 等数据库，并能在一个进程中管理多个数据源。使用范围和安装要求见 [DBHub 官方文档](https://dbhub.ai/quickstart)及[官方仓库](https://github.com/bytebase/dbhub)。

## 能做什么

| 能力 | 使用方式 |
| --- | --- |
| 探索数据库结构 | 用 `search_objects` 检索 schema、表、视图、字段、索引等对象 |
| 执行查询 | 用 `execute_sql` 执行 SQL，返回结果 |
| 查看执行计划 | 用 `explain_sql` 查看计划，不执行目标 SQL |
| 检查数据库状态 | 用 `health_check` 查看连接状态和缓存命中率 |
| 管理多个数据库 | 在 `DBHub.toml` 中声明多个 `[[sources]]`，通过数据源 ID 区分工具 |
| 控制工具行为 | 在 `[[tools]]` 中配置 `readonly`、`max_rows` 等限制 |
| 使用网页工作台 | HTTP 模式提供 Workbench，可在浏览器中执行工具、查看请求记录 |

DBHub 当前有 4 个内置工具。默认只启用 `search_objects` 和 `execute_sql`；`explain_sql`、`health_check` 需要在每个数据源的 `[[tools]]` 中显式启用。查询时先用 `search_objects` 的 `names`、`summary`、`full` 逐步了解结构，再执行准确的 SQL；需要评估查询时可先查看执行计划。详见[工具概览](https://dbhub.ai/tools/overview)和[对象检索文档](https://dbhub.ai/tools/search-objects)。

## 本目录的配置

仓库的 `configs/DBHub/DpackWebNew/` 目录保存了一套 D-PACK PostgreSQL 配置，共 9 个数据源：Local、UAT、PRD 各包含 SD、MD、YIMM 三个数据库。

| 环境 | 连接方式 | 当前 SQL 工具设置 |
| --- | --- | --- |
| Local | 从 `.env` 中读取完整 DSN，直接连接指定数据库 | `readonly = false`，SQL 允许读写，未设置返回行数上限 |
| UAT | aws-unit 管理 Agent 转发，SD、MD、YIMM 分别使用 `25435`、`25436`、`25437` | 只读，每次最多返回 200 行 |
| PRD | aws-unit 管理 AWS SSM 转发，分别使用 `25432`、`25433`、`25434` | 只读，每次最多返回 200 行 |

这里的 Local 是配置中的环境标签，实际连接地址由 DSN 决定，不代表一定连接 `localhost`。远程环境使用 `lazy = true`，首次调用时才尝试连接。

全部 9 个数据源均显式启用 4 个内置工具，共 36 个工具；只有 `execute_sql` 按环境设置读写策略。`explain_sql` 和 `health_check` 本身用于只读分析与诊断，无需额外配置 `readonly`。

查询 UAT / PRD 前，在 aws-unit 的 `dpackwebnew` 项目下启动对应环境、业务库的 Agent 转发，并确认转发的目标 RDS 和本地端口与 `DBHub.toml` 一致。当前按 AWS-Unite 的 `config/connections.local.json` 分别配置 UAT SD、MD、YIMM 三条转发。迁移时先停止原先手动启动的转发，避免占用同一本地端口。

使用前，将仓库 `configs/DBHub/DpackWebNew/` 里面的全部文件（包括隐藏的 `.env`）直接复制到 `~/.config/dbhub/`，不要额外套一层 `DpackWebNew/`。复制命令见[配置手顺](DBHub配置手顺.md#copy-config)。文中 `~` 表示当前用户的主目录；复制后的 `.env` 仍是脱敏模板，需在 `~/.config/dbhub/.env` 中将 `REDACTED_USER`、`REDACTED_PASSWORD` 等占位值改为真实值。AWS 凭据仍由 `~/.aws/` 管理。

项目中的 `configs/DBHub/DpackWebNew/.env` 是脱敏模板，不含真实密码。包含密码的完整版请从[真实 .env 配置文件（含密码）](https://prd.ymsl.com.cn/a1share/page/site/a1stream/documentlibrary?positionedRef=workspace://SpacesStore/16ee2d12-11d1-4006-82da-b8131a11b790#target=workspace://SpacesStore/acea3e58-d012-4b2e-97db-b568e922e388)获取，再手动保存或合并到 `~/.config/dbhub/.env`；已有有效配置时先备份并合并。完整版仅用于本机运行，项目中的 `.env` 继续保留模板内容。

```text
config-sync/
├── configs/
│   └── DBHub/
│       └── DpackWebNew/
│           ├── .env                                      脱敏的凭据模板
│           └── DBHub.toml                                数据源与工具配置
└── docs/
    └── DBHub/
        └── DpackWebNew/
            ├── DBHub简介.md
            ├── DBHub配置手顺.md
            ├── DBHub配置内容说明.md
            ├── stdio配置.md
            ├── Codex配置手顺.md
            ├── DeepSeek-Harness配置手顺.md
            └── 启动DBHubHTTP服务器.md
```

## 文档入口

| 文档 | 内容 |
| --- | --- |
| [DBHub 配置手顺](DBHub配置手顺.md) | Local / UAT / PRD 的连接顺序、aws-unit 转发和端口 |
| [DBHub 配置内容说明](DBHub配置内容说明.md) | 各文件用途、`cwd`、参数、环境变量、超时及官方文档 |
| [stdio 配置](stdio配置.md) | stdio 总览，引用 Codex 与 DeepSeek Harness 的详细手顺 |
| [启动 DBHub HTTP 服务器](启动DBHubHTTP服务器.md) | 独立 HTTP 服务的启动、验证及两个客户端的接入配置 |

## 选择传输方式

| 方式 | 启动与连接 | 适用情况 |
| --- | --- | --- |
| `stdio` | Agent 客户端启动 DBHub 子进程，通过标准输入输出通信，不提供 HTTP 监听端口 | 见 [stdio 配置](stdio配置.md)及其引用的两份客户端手顺 |
| `http` | 独立启动 DBHub，客户端连接其 `/mcp` 地址 | 见[启动 DBHub HTTP 服务器](启动DBHubHTTP服务器.md)，可供两个客户端共用 |

传输方式详见[官方快速入门](https://dbhub.ai/quickstart#choose-your-transport)。两个客户端各自使用 stdio 时，会各自启动 DBHub 进程；连接池上限也分别计算。

如需体验 Workbench，可在 PowerShell 中用演示数据启动：

```powershell
dbhub --transport http --port 8080 --demo
```

浏览器访问 `http://localhost:8080/`，MCP 地址为 `http://localhost:8080/mcp`。详见 [Workbench 文档](https://dbhub.ai/workbench/overview)。

## 推荐使用流程

1. 在对话中明确环境和数据库，例如“使用 UAT 的 SD 数据源”。
2. 先检索相关表、字段和索引，再编写 SQL。
3. 先执行小范围只读查询，确认连接的数据库和查询条件。

可选安装官方 Agent Skill：

```powershell
npx skills add bytebase/dbhub
```

安装时选择需要使用的 Agent，按提示确认安装范围。安装方式见[官方 Skill 说明](https://dbhub.ai/quickstart#step-4-install-the-agent-skill-optional)。

## 参考资料

- [DBHub 官方安装文档](https://dbhub.ai/installation)
- [DBHub TOML 配置](https://dbhub.ai/config/toml)
- [DBHub 使用笔记（Notion）](https://app.notion.com/p/DBhub-41b42e5c3c63800d8e89d8527335277d)

本文于 2026-12-14 根据本机配置与官方文档整理；模板来自仓库 `configs/DBHub/DpackWebNew/`，实际数据源以复制后的 `~/.config/dbhub/DBHub.toml` 为准。
