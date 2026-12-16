# DBHub

本章节按使用场景整理 DBHub 的配置和客户端接入手顺。各场景的配置保存在仓库 `configs/DBHub/` 下的同名目录中。

## DpackWebNew

DpackWebNew 场景覆盖 Local、UAT、PRD 的 PostgreSQL 数据源，以及 Codex 和 DeepSeek Harness 客户端接入。

UAT / PRD 的 AWS SSM 本地转发由 aws-unit 统一管理；DBHub 连接其提供的本地端口。

全部 9 个数据源各启用对象检索、SQL 执行、执行计划和健康检查 4 个内置工具，共 36 个工具。Local SQL 允许读写，UAT / PRD 的 SQL 执行保留只读限制。

仓库模板目录：`configs/DBHub/DpackWebNew/`。使用前，将该子目录里面的全部文件（含隐藏的 `.env`）复制到 `~/.config/dbhub/`，不要额外套一层 `DpackWebNew/`；`~` 表示当前用户的主目录。复制步骤见[配置手顺](./DpackWebNew/DBHub配置手顺.md#copy-config)。

按以下顺序阅读：

1. [DBHub 简介](./DpackWebNew/DBHub简介.md)
2. [DBHub 配置手顺](./DpackWebNew/DBHub配置手顺.md)
3. [DBHub 配置内容说明](./DpackWebNew/DBHub配置内容说明.md)

## 选择接入方式

| 方式 | 入口 | 客户端配置 |
| --- | --- | --- |
| stdio | [stdio 配置](./DpackWebNew/stdio配置.md) | 引用 Codex、DeepSeek Harness 的详细手顺，由客户端启动本地 DBHub |
| HTTP | [启动 DBHub HTTP 服务器](./DpackWebNew/启动DBHubHTTP服务器.md) | 独立启动服务，文档末尾分别说明两个客户端的 HTTP MCP 配置 |
