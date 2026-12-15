# DBHub 配置手顺

本套配置包含 Local、UAT 和 PRD 三个环境，每个环境各有 SD、MD、YIMM 三个数据源。Local 使用已有 DSN；UAT / PRD 通过 AWS SSM 隧道连接，SQL 工具设为只读。

## 数据源和端口

| 环境 | 数据源 ID | 本地连接端口 | 隧道脚本 |
| --- | --- | --- | --- |
| Local | `DpackWebNewSdLocal` | 由 `SdLocalDsn` 决定 | 无，按 DSN 直接连接 |
| Local | `DpackWebNewMdLocal` | 由 `MdLocalDsn` 决定 | 无，按 DSN 直接连接 |
| Local | `DpackWebNewYimmLocal` | 由 `YimmLocalDsn` 决定 | 无，按 DSN 直接连接 |
| UAT | `DpackWebNewSdUat`、`DpackWebNewMdUat`、`DpackWebNewYimmUat` | `25435` | [Start-DpackWebNew-UAT-DB-tunnel.cmd](https://github.com/zhangcnafu/config-sync/blob/main/configs/DBHub/Start-DpackWebNew-UAT-DB-tunnel.cmd) |
| PRD | `DpackWebNewSdPrd` | `25432` | [Start-DpackWebNew-PRD-SD-DB-tunnel.cmd](https://github.com/zhangcnafu/config-sync/blob/main/configs/DBHub/Start-DpackWebNew-PRD-SD-DB-tunnel.cmd) |
| PRD | `DpackWebNewMdPrd` | `25433` | [Start-DpackWebNew-PRD-MD-DB-tunnel.cmd](https://github.com/zhangcnafu/config-sync/blob/main/configs/DBHub/Start-DpackWebNew-PRD-MD-DB-tunnel.cmd) |
| PRD | `DpackWebNewYimmPrd` | `25434` | [Start-DpackWebNew-PRD-YIMM-DB-tunnel.cmd](https://github.com/zhangcnafu/config-sync/blob/main/configs/DBHub/Start-DpackWebNew-PRD-YIMM-DB-tunnel.cmd) |

脚本位于仓库根目录下的 `configs/DBHub/`，上表链接指向仓库中的脚本源码；本机运行副本位于 `C:\Users\mid2523\.config\dbhub`。DBHub 专用端口为 `25432` 至 `25435`，与原有连接脚本的 `15432` 至 `15437` 分开，可同时运行。

## 连接步骤

1. 按 [Codex 配置手顺](Codex配置手顺.md)或 [DeepSeek Harness 配置手顺](DeepSeek-Harness配置手顺.md)接入 DBHub，确保工作目录 `cwd` 指向真实 `.env` 所在的运行目录。
2. 本同步目录的 `.env` 已脱敏。首次使用时，在本机运行副本中填写真实凭据；已有真实配置时保留原 `.env`，不要用同步模板覆盖。
3. 连接 UAT / PRD 前，安装 AWS CLI 和 Session Manager Plugin，并按既有流程刷新对应环境的 AWS 凭据。AWS 配置和凭据由用户目录下的 `.aws` 管理。
4. 在运行目录双击所需的隧道脚本，保持窗口打开。UAT 的三个库只需一个窗口；同时访问三个 PRD 数据库需开三个窗口。脚本先检查 AWS 身份，再建立隧道。
5. 在 Agent 请求中明确环境和数据源，先执行下面的只读查询核对目标库：

```sql
SELECT current_database() AS database_name, current_user AS user_name, now() AS checked_at;
```

远程数据源采用延迟连接，未启动隧道时仍可启动 MCP 并使用其他可访问的数据源；工具出现不代表远程库已经连接成功。Local 按 DSN 直接连接，可能仍需要相应网络可达。

## 认证、TLS 和工具限制

- 本套配置使用 SSM 隧道与 PostgreSQL 密码认证，未启用 RDS IAM 数据库认证。AWS 凭据和数据库密码是两套独立认证。
- 数据库密码存于运行目录的 `.env`；密码轮换后更新对应变量，再重启 MCP。不要将真实 `.env` 或含凭据的备份同步到仓库，当前同步文件仅保留脱敏占位值。
- 远程数据源的 TLS 使用 `sslmode = "require"`，加密但不校验服务器证书；需要校验时，应按实际证书和主机名要求调整 SSL 设置。
- UAT / PRD 的 `execute_sql` 工具设置 `readonly = true`、`max_rows = 200`；这不会修改数据库账号本身的权限。Local 保留默认工具设置，未显式限制只读。

完整字段解释见[配置内容说明](DBHub配置内容说明.md)。

## 修改与排查

新增数据源后重新启动 DBHub MCP 或客户端，以刷新工具发现；修改 `.env` 后重新启动 MCP。DBHub 支持 TOML 热重载，但本套 stdio 客户端对新增工具的发现仍需要重新启动。

若无法连接，依次检查：真实 `.env` 是否完整、`cwd` 是否正确、AWS 凭据是否有效、隧道窗口是否仍在运行、脚本端口与 TOML 是否一致。源运行目录中的历史备份未复制到本同步目录。

## 官方文档

- [DBHub TOML 配置与热重载](https://dbhub.ai/config/toml)
- [DBHub 只读与返回行数限制](https://dbhub.ai/tools/execute-sql)
- [AWS SSM 远程主机端口转发](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-sessions-start.html#sessions-remote-port-forwarding)
- [Session Manager Plugin 安装](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)

整理日期：2026-12-14。
