# DBHub 简介

DBHub 是 Bytebase 开源的数据库 MCP Server，让 Codex、DeepSeek Harness 等 Agent 通过 MCP 检索数据库结构、执行 SQL。它支持 PostgreSQL、MySQL、MariaDB、SQL Server、Oracle、SQLite 等数据库，并能在一个进程中管理多个数据源。使用范围和安装要求见 [DBHub 官方文档](https://dbhub.ai/quickstart)及[官方仓库](https://github.com/bytebase/dbhub)。

## 能做什么

| 能力 | 使用方式 |
| --- | --- |
| 探索数据库结构 | 用 `search_objects` 检索 schema、表、视图、字段、索引等对象 |
| 执行查询 | 用 `execute_sql` 执行 SQL，返回结果 |
| 管理多个数据库 | 在 `DBHub.toml` 中声明多个 `[[sources]]`，通过数据源 ID 区分工具 |
| 控制工具行为 | 在 `[[tools]]` 中配置 `readonly`、`max_rows` 等限制 |
| 使用网页工作台 | HTTP 模式提供 Workbench，可在浏览器中执行工具、查看请求记录 |

两个主要工具按需返回信息：先用 `search_objects` 的 `names`、`summary`、`full` 逐步了解结构，再执行准确的 SQL，避免一次加载大量无关表结构。详见[工具概览](https://dbhub.ai/tools/overview)和[对象检索文档](https://dbhub.ai/tools/search-objects)。

## 本目录的配置

仓库的 `configs/DBHub/DpackWebNew/` 目录保存了一套 D-PACK PostgreSQL 配置，共 9 个数据源：Local、UAT、PRD 各包含 SD、MD、YIMM 三个数据库。

| 环境 | 连接方式 | 当前 SQL 工具设置 |
| --- | --- | --- |
| Local | 从 `.env` 中读取完整 DSN，直接连接指定数据库 | 使用默认工具设置，未显式启用只读限制 |
| UAT | AWS SSM 隧道，共用本地端口 `25435` | 只读，每次最多返回 200 行 |
| PRD | AWS SSM 隧道，分别使用 `25432`、`25433`、`25434` | 只读，每次最多返回 200 行 |

这里的 Local 是配置中的环境标签，实际连接地址由 DSN 决定，不代表一定连接 `localhost`。远程环境使用 `lazy = true`，首次调用时才尝试连接。

使用前，将仓库 `configs/DBHub/DpackWebNew/` 里面的全部文件（包括隐藏的 `.env`）直接复制到 `~/.config/dbhub/`，不要额外套一层 `DpackWebNew/`。复制命令见[配置手顺](DBHub配置手顺.md#copy-config)。文中 `~` 表示当前用户的主目录；复制后的 `.env` 仍是脱敏模板，需在 `~/.config/dbhub/.env` 中将 `REDACTED_USER`、`REDACTED_PASSWORD` 等占位值改为真实值。AWS 凭据仍由 `~/.aws/` 管理。

项目中的 `configs/DBHub/DpackWebNew/.env` 是脱敏模板，不含真实密码。包含密码的完整版请从[真实 .env 配置文件（含密码）](https://prd.ymsl.com.cn/a1share/page/site/a1stream/documentlibrary?positionedRef=workspace://SpacesStore/16ee2d12-11d1-4006-82da-b8131a11b790#target=workspace://SpacesStore/acea3e58-d012-4b2e-97db-b568e922e388)获取，再手动保存或合并到 `~/.config/dbhub/.env`；已有有效配置时先备份并合并。完整版仅用于本机运行，项目中的 `.env` 继续保留模板内容。

```text
config-sync/
├── configs/
│   └── DBHub/
│       └── DpackWebNew/
│           ├── .env                                      脱敏的凭据模板
│           ├── DBHub.toml                                数据源与工具配置
│           ├── Start-DpackWebNew-UAT-DB-tunnel.cmd         UAT 隧道
│           ├── Start-DpackWebNew-PRD-SD-DB-tunnel.cmd      PRD SD 隧道
│           ├── Start-DpackWebNew-PRD-MD-DB-tunnel.cmd      PRD MD 隧道
│           └── Start-DpackWebNew-PRD-YIMM-DB-tunnel.cmd    PRD YIMM 隧道
└── docs/
    └── DBHub/
        └── DpackWebNew/
            ├── DBHub简介.md
            ├── DBHub配置手顺.md
            ├── DBHub配置内容说明.md
            ├── Codex配置手顺.md
            └── DeepSeek-Harness配置手顺.md
```

## 文档入口

| 文档 | 内容 |
| --- | --- |
| [DBHub 配置手顺](DBHub配置手顺.md) | Local / UAT / PRD 的连接顺序、隧道和端口 |
| [DBHub 配置内容说明](DBHub配置内容说明.md) | 各文件用途、`cwd`、参数、环境变量、超时及官方文档 |
| [Codex 配置手顺](Codex配置手顺.md) | 通过“设置 → 插件 → MCP”接入，附 TOML 配置 |
| [DeepSeek-Harness 配置手顺](DeepSeek-Harness配置手顺.md) | 在 desktop profile 中添加 DBHub 插件行 |

## 选择传输方式

| 方式 | 启动与连接 | 适用情况 |
| --- | --- | --- |
| `stdio` | Agent 客户端启动 DBHub 子进程，通过标准输入输出通信，不提供 HTTP 监听端口 | 本机客户端；本文两份配置手顺均采用此方式 |
| `http` | 独立启动 DBHub，客户端连接其 `/mcp` 地址 | 多客户端连接同一服务，需要单独维护服务进程 |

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
