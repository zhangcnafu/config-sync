# DeepSeek Harness 接入 DBHub 配置手顺（stdio）

本文参考本机 DeepSeek Harness Desktop 的 `desktop` profile 和 [Notion 配置记录](https://app.notion.com/p/dsh-Dbhub-43642e5c3c63800bb1e9e2578b414057)。采用 `@deepseek-ai/dsh-mcp-client` 插件，通过 stdio 启动 DBHub。

本页属于 [stdio 配置](stdio配置.md)。连接独立 HTTP 服务时，使用 [HTTP 服务器文档中的 DeepSeek Harness 配置](启动DBHubHTTP服务器.md#deepseek-harness-http)。

**可以让 agent 根据本文档配置。** 可将本文路径交给 Agent，并使用以下提示：

> 请根据本文档为本机 DeepSeek Harness 配置 DBHub MCP。先确认当前使用的 profile、Node.js 与 DBHub 入口路径；合并现有 cordis.patch.yml，不覆盖其他插件。先把仓库 configs/DBHub/DpackWebNew/ 内的全部文件（含隐藏 .env）复制到 ~/.config/dbhub/，将文中的 ~ 展开成当前用户主目录。保留 cwd，不把真实 DSN 或密码写进 patch。已有运行目录 .env 不要用脱敏模板覆盖；缺少凭据时提示我在本机填写。完成后检查工具发现，并用选定 Local 数据源执行只读查询验证。

## 1. 安装和准备配置

需要已安装并能使用 DeepSeek Harness Desktop。确认 Node.js 至少为 22.5.0，并安装 DBHub：

```powershell
node --version
npm install -g @bytebase/dbhub@latest
```

先将仓库 `configs/DBHub/DpackWebNew/` **里面的全部文件**复制到 `~/.config/dbhub/`，包括隐藏的 `.env`，不要再套一层 `DpackWebNew/`。具体命令见[复制配置到运行目录](DBHub配置手顺.md#copy-config)。已有运行配置时先本地备份并合并，保留真实 `.env`；首次安装需在运行目录中填入真实凭据。

项目中的 `configs/DBHub/DpackWebNew/.env` 是脱敏模板，不含真实密码。包含密码的完整版请从[真实 .env 配置文件（含密码）](https://prd.ymsl.com.cn/a1share/page/site/a1stream/documentlibrary?positionedRef=workspace://SpacesStore/16ee2d12-11d1-4006-82da-b8131a11b790#target=workspace://SpacesStore/acea3e58-d012-4b2e-97db-b568e922e388)获取，再手动保存或合并到 `~/.config/dbhub/.env`；已有有效配置时先备份并合并。完整版仅用于本机运行，项目中的 `.env` 继续保留模板内容。

文中 `~` 表示当前用户的主目录。复制后，在 `~/.config/dbhub/.env` 中填写真实 DSN 和密码；后续加载的是该运行目录内的配置，文件和变量用途见[配置内容说明](DBHub配置内容说明.md)。

## 2. 定位 node.exe 和 DBHub 入口

下面以用户目录中的 fnm 安装为例，使用 `~` 表示当前用户主目录：

```text
Node:  ~/AppData/Roaming/fnm/aliases/default/node.exe
DBHub: ~/AppData/Roaming/fnm/aliases/default/node_modules/@bytebase/dbhub/dist/index.js
```

其他机器、Node.js 版本或全局安装方式可能不同。使用准备运行 DBHub 的 Node.js 环境执行：

```powershell
node -p "process.execPath"
npm root -g
Get-Command dbhub
```

DBHub 的入口为 `npm root -g` 返回目录下的 `@bytebase\dbhub\dist\index.js`。将查到的绝对路径填写到下一节，确认两者存在且属于预期安装环境。

Windows 上 `dbhub.cmd` / `dbhub.ps1` 是命令包装器。本机 DSH 曾在直接使用包装器时出现 `ENOENT` / `EINVAL`，因此使用 `node.exe` 加真实 JS 入口。Windows 批处理启动限制见 [Node.js 官方文档](https://nodejs.org/api/child_process.html#spawning-bat-and-cmd-files-on-windows)。

## 3. 编辑 desktop profile 的 patch

desktop profile 的配置文件：

```text
~/.dsh/profiles/desktop/cordis.patch.yml
```

其他 profile 应修改其实际使用的文件，不能把 `desktop` 路径机械套用到 `web` 或其他 profile。编辑前在本机备份原文件。

若尚无同名行，在现有 YAML 顶层列表中追加以下块；若已有 `id: mcp-dbhub`，修改已有行，不重复插入。同一个注册范围内保持 `serverName: dbhub` 唯一。

```yaml
- insert:
    - id: mcp-dbhub
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: dbhub
        transport: stdio
        command: '~/AppData/Roaming/fnm/aliases/default/node.exe'
        args:
          - '~/AppData/Roaming/fnm/aliases/default/node_modules/@bytebase/dbhub/dist/index.js'
          - '--transport'
          - 'stdio'
          - '--config'
          - '~/.config/dbhub/DBHub.toml'
        cwd: '~/.config/dbhub'
        startupTimeoutMs: 30000
```

这是配置模板，保存前将所有 `~` 展开成当前用户主目录的绝对路径，并将 Node.js 与 DBHub 入口替换为上一节实际查到的路径。不要假定 YAML 字符串会自动展开 `~`。运行目录和 TOML 路径可在 PowerShell 中用 `(Resolve-Path '~/.config/dbhub').Path` 和 `(Resolve-Path '~/.config/dbhub/DBHub.toml').Path` 获取。YAML 使用空格缩进；这里的单引号字符串无需转义反斜杠。

| 项目 | 作用 |
| --- | --- |
| `id` | Loader 行标识，供 patch 定位插件行 |
| `name` | MCP 客户端插件包名 |
| `serverName` | MCP 服务名称，用于工具命名，不能与同范围其他服务冲突 |
| `command` | 实际启动的 Node.js 可执行文件 |
| `args` 第 1 项 | DBHub 的 JS 入口；后续项才是 DBHub 的参数 |
| `cwd` | DBHub 工作目录，设为实际存放 `.env` 的目录 |
| `startupTimeoutMs` | 启动和初始工具发现预算，单位为毫秒；这里是 30 秒 |

字段依据见 [DSH MCP Client 官方文档](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/mcp/mcp-client/README.md)，profile 与 patch 的关系见[官方架构文档](https://github.com/deepseek-ai/deepseek-harness/blob/master/docs/architecture.md)。

如果需要配合 DBHub 远程查询的 180 秒超时，可按需在 `config` 下增加 `toolCallTimeoutMs: 240000`。这是可选调整，不是本机现有插件行中的字段；其单位和 Codex 的 `tool_timeout_sec` 不同。

## 4. 保留 cwd，避免面板编辑丢失

`cwd` 必须指向运行配置目录，例如 `~/.config/dbhub`。仅指定 `--config` 的绝对路径，不能保证 DBHub 读取该文件旁的 `.env`。

按本机配置记录，所用 `dsh-mcp-studio` 扩展面板会显示 `@deepseek-ai/dsh-mcp-client` 行并提供启停，但当时的编辑表单没有工作目录字段，编辑保存可能删除 `cwd`。因此这条配置优先在 patch 文件中维护；若通过面板保存，随后核对 `cwd` 是否仍存在。这属于本机面板版本的使用记录，不能视为所有 DSH 版本的固定行为。

## 5. 重载并验证

1. 保存 patch，重启 DeepSeek Harness Desktop，使新配置加载。
2. 检查 DBHub 工具是否出现；名称通常带有 `mcp__dbhub__` 命名空间和数据源后缀，以当前客户端实际显示为准。
3. 选择一个可访问的 Local 数据源，执行：

```sql
SELECT current_database() AS database_name, current_user AS user_name, now() AS checked_at;
```

4. 验证 UAT / PRD 前，先在 aws-unit 中启动对应环境的转发并核对本地端口，在请求中明确目标数据源。

Notion 原记录验证的是 3 个 Local 数据源、6 个工具；当前模板为 9 个数据源各启用 `search_objects`、`execute_sql`、`explain_sql`、`health_check`，共 36 个内置工具。启用新增工具后重启 MCP，以刷新工具发现；不能再以“恰好 6 个工具”作为验收标准。远程源设置了延迟连接，必须实际查询才能验证网络和认证。

UAT 使用 SD `25435`、MD `25436`、YIMM `25437`；PRD 使用 SD `25432`、MD `25433`、YIMM `25434`，对应 aws-unit 中 `dpackwebnew` 项目的 Agent 转发。验证执行计划时向 `explain_sql` 传入 `SELECT 1`；验证健康检查时调用 `health_check`，无需参数。

## 6. 常见问题

| 现象 | 检查内容 |
| --- | --- |
| 没有 DBHub 工具 | 检查当前 profile、YAML 缩进、插件名称及加载日志 |
| `ENOENT` / `EINVAL` | 检查 `command` 是否误写为 `dbhub` 包装器，以及 Node.js / JS 入口路径是否存在 |
| 缺少 `SdLocalDsn` 等变量 | 检查 `cwd`、运行目录 `.env` 和变量名；特别检查面板编辑是否删除 `cwd` |
| 服务名称冲突 | 查找是否重复注册 `serverName: dbhub`，合并为一条 |
| 工具可见但数据库访问失败 | 检查真实凭据、目标数据库、aws-unit 中对应转发的运行状态和本地端口 |
| Node.js 升级后无法启动 | 重新定位 Node.js 与全局 DBHub 入口，更新 patch 的绝对路径 |

改动 `.env` 后重启 DBHub / DSH；增删数据源或启停工具后也重新发现工具。当前配置在三个环境均开放全部 4 个内置工具，UAT / PRD 的 SQL 工具只读，Local 的 SQL 显式配置为允许读写。

## 参考资料

- [DeepSeek Harness 官方仓库](https://github.com/deepseek-ai/deepseek-harness)
- [MCP Client 官方字段说明](https://github.com/deepseek-ai/deepseek-harness/blob/master/packages/mcp/mcp-client/README.md)
- [Profiles 与 patches](https://github.com/deepseek-ai/deepseek-harness/blob/master/docs/architecture.md#profiles-and-bundles)
- [DBHub 安装文档](https://dbhub.ai/installation)
- [本机 DSH / DBHub 配置记录（Notion）](https://app.notion.com/p/dsh-Dbhub-43642e5c3c63800bb1e9e2578b414057)

整理日期：2026-12-14。本文仅提供配置手顺，不包含真实凭据。
