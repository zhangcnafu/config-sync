# DeepSeek Harness（DSH）配置同步

仓库的 `configs/dsh/` 目录存放**各 profile 的配置清单**和把清单在「本机 ↔ 仓库」之间搬动的脚本。
清单来源默认是本机 `%USERPROFILE%\.dsh\profiles\<profile>\`。

```
configs/dsh/
├─ config.json               仓库配置（入库）
├─ config.local.example.json 本机覆盖模板
├─ config.local.json         本机实际值（gitignore，自己创建）
├─ sync.ps1                  status / push / pull
├─ README.md
└─ desktop/                  desktop profile 的清单
   ├─ package.json
   ├─ pnpm-lock.yaml
   ├─ pnpm-workspace.yaml
   └─ cordis.patch.yml
```

## 清单文件

| 文件 | 作用 | 谁写它 |
|---|---|---|
| `package.json` | profile 依赖（已装插件）+ `dsh.profile.bundles` 启用顺序 | 插件管理器 / `dsh plugin` |
| `pnpm-lock.yaml` | 精确版本与完整性校验，保证换机装出同一套代码 | pnpm |
| `pnpm-workspace.yaml` | `nodeLinker: hoisted`、`autoInstallPeers`、`allowBuilds` 审批 | pnpm / 插件管理器 |
| `cordis.patch.yml` | 配置覆盖层：默认模型、市场索引源、插件参数 | 你 / 配置编辑器 |
| `compatibility.json` | 版本豁免，存在才同步 | 你 / `plugin_manager` |

**不同步**：`node_modules/`（平台相关代码）、`cordis.yml`（生成物，恒为 `[]`，别手改）、
`.plugin-manager/`（安装日志）、`.dsh-market/`（市场缓存）。

DSH 的层序是：各 bundle 层 → profile 的 `cordis.patch.yml` → 启动参数 `--patch`，
所以清单只记录"你的差异"，升级 DSH 或重装插件都不会冲掉它。

## 配置

```json
{
  "profile": "desktop",
  "profileDir": "~/.dsh/profiles/{profile}",
  "repoDir": "configs/dsh/{profile}"
}
```

| 字段 | 说明 |
|---|---|
| `profile` | 默认 profile；可用 `-Profile` 覆盖 |
| `profileDir` | 本机 profile 目录。支持 `~`、`%VAR%`、相对路径（相对仓库根）、绝对路径 |
| `repoDir` | 仓库内存放该 profile 清单的目录 |

`{profile}` 会被替换成实际 profile 名。**优先级**（高 → 低）：

1. 命令行 `-Profile` / `-ProfileDir`
2. `config.local.json`（本机覆盖，**gitignore**）
3. `config.json`（入库，所有机器共用）

默认值 `~` 展开后自动适应当前用户名，用户名不同不用改。需要覆盖的典型情况：

- DSH_HOME 搬到了别的盘
- 想同步 `web` 等别的 profile
- 同一台机器上有多套数据目录

```powershell
Copy-Item configs/dsh/config.local.example.json configs/dsh/config.local.json
notepad configs/dsh/config.local.json
```

## 命令

以下命令均在仓库根目录执行。

```powershell
# 看两边差异（会打印实际解析到的路径与 profile 名）
pwsh -File configs/dsh/sync.ps1 status

# 本机 -> 仓库，并 git add
pwsh -File configs/dsh/sync.ps1 push -Stage

# 仓库 -> 本机（先备份原文件到 %TEMP%\dsh-config-backup）
pwsh -File configs/dsh/sync.ps1 pull

# 同步别的 profile
pwsh -File configs/dsh/sync.ps1 status -Profile web

# 临时指定本机目录
pwsh -File configs/dsh/sync.ps1 status -ProfileDir "D:\dsh-data\profiles\desktop"

# 预览会改哪些文件
pwsh -File configs/dsh/sync.ps1 pull -WhatIf
```

| 参数 | 默认值 | 说明 |
|---|---|---|
| `-Profile` | `config.json` 的 `profile` | 同步哪个 profile |
| `-ProfileDir` | `config.json` 的 `profileDir` | 临时覆盖本机 profile 目录 |
| `-RepoDir` | `config.json` 的 `repoDir` | 临时覆盖仓库清单目录 |
| `-Stage` | 关 | push 后 `git add` 变更文件 |
| `-Quiet` | 关 | 只输出错误（供 git 钩子调用） |

退出码：`0` 正常；`2` 本机 profile 目录不存在。

## 生效时机

- `cordis.patch.yml`：HMR 开启时保存即生效，不用重启。
- `package.json` / `pnpm-lock.yaml`：影响装配，**重启 DSH** 后才重跑安装与加载。
- 想立刻补齐依赖：`cd "$env:USERPROFILE\.dsh\profiles\desktop"; dsh plugin --profile desktop install`

## 日常流程

1. 在 DSH 里改配置（插件页开关、设置页、手改 `cordis.patch.yml`）
2. `git commit` —— pre-commit 钩子自动 `push -Stage`，改动进本次提交
3. 另一台机器：`git pull` → `pwsh -File configs/dsh/sync.ps1 pull` → 重启 DSH

## 故障排查

| 现象 | 处理 |
|---|---|
| 提示"本机 profile 目录不存在"（退出码 2） | 改 `config.json` / 建 `config.local.json` / 用 `-ProfileDir` |
| 提交时没自动带上配置 | `git config core.hooksPath` 是否指向 `.githooks`；或手动 `push` 看报错 |
| `pull` 后插件少了/没启用 | 重启 DSH；仍缺则 `dsh plugin --profile desktop install` |
| `install` 报版本不兼容 | 看 `engines.dsh` / peer 依赖；确需豁免时用 `plugin_manager set_version_exemption`，结果写进 `compatibility.json` |
| 两台机器 patch 冲突 | 按 git 合并，合并后再 `pull` 覆盖本机 |
| 想只同步部分文件 | 改 `sync.ps1` 顶部的 `$ManifestFiles` |
