# stdio 配置

stdio 方式由 Codex 或 DeepSeek Harness 启动本地 DBHub 子进程，通过标准输入输出交换 MCP 消息。客户端关闭或停止该 MCP 后，对应的子进程也会结束。

本页作为 stdio 接入入口，具体客户端步骤分别维护在已有手顺中。需要独立启动一个服务，让两个客户端通过同一个 URL 接入时，使用[启动 DBHub HTTP 服务器](启动DBHubHTTP服务器.md)中的 HTTP 方案。

## 1. 共同准备

1. 在本仓库根目录按[复制配置到运行目录](DBHub配置手顺.md#copy-config)执行，将 `configs/DBHub/DpackWebNew/` 内的 `DBHub.toml` 和隐藏文件 `.env` 复制到 `~/.config/dbhub/`。
2. 确认 Node.js 和 DBHub 可用；客户端配置中的命令及程序入口使用本机实际路径。
3. 将客户端的 `cwd` 指向运行配置目录，确保 DBHub 能读取 `.env`。参数、工作目录及环境变量的关系见[配置内容说明](DBHub配置内容说明.md)。
4. 查询 UAT / PRD 前，在同一台机器上的 aws-unit 中启动对应业务库的 Agent 转发。

`~` 表示当前用户的主目录。填写客户端配置时，将文中的路径展开成当前机器的绝对路径。

仓库中的 `.env` 只保留脱敏占位值，真实 DSN 和密码在本机运行副本中填写。更新模板时按需比较、合并，保留已有有效凭据；客户端的 `--config` 和 `cwd` 指向运行目录。

## 2. 按客户端配置

| 客户端 | 详细手顺 | 启动方式 |
| --- | --- | --- |
| Codex | [Codex 配置手顺（stdio）](Codex配置手顺.md) | 配置 `command`、`args`、`cwd`，由 Codex 启动 DBHub |
| DeepSeek Harness | [DeepSeek-Harness 配置手顺（stdio）](DeepSeek-Harness配置手顺.md) | 在 MCP 插件中配置 `transport: stdio` 和本地程序入口 |

两份手顺保留原文件路径，分别说明客户端界面、配置文件及故障排查；本页引用这些内容，避免同一套步骤重复维护。

## 3. 验证连接

保存配置并重启对应 MCP / 客户端，先选择一个可访问的 Local 数据源执行只读查询，确认返回的数据库名称。

当前 DpackWebNew 配置为 9 个数据源各开启 4 个内置工具，共 36 个工具。Local SQL 允许读写，UAT / PRD 的 `execute_sql` 只读；具体以客户端加载的 `DBHub.toml` 为准。

工具已经显示，只说明完成了工具发现。远程数据源采用延迟连接，仍需启动 aws-unit 转发并执行实际查询，才能验证网络和数据库认证。

## 4. 与 HTTP 方式的区别

| 项目 | stdio | HTTP |
| --- | --- | --- |
| DBHub 由谁启动 | 每个客户端分别启动子进程 | 独立启动 HTTP 服务器 |
| 客户端连接信息 | 本地命令、参数、工作目录 | MCP URL，按需配置认证 |
| 两个客户端同时接入 | 通常各自运行一个 DBHub 进程 | 可连接同一个 HTTP 服务 |
| 配置和数据库转发所在机器 | 启动子进程的客户端机器 | 运行 HTTP 服务器的机器 |
| 网页工作台 | stdio 不提供 | HTTP 服务根路径提供 Workbench |

两种方式都使用相同的数据源和工具配置。切换接入方式时，按[HTTP 服务器手顺](启动DBHubHTTP服务器.md)调整客户端注册项，避免同时启用重复的服务。
