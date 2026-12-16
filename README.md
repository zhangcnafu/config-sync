# config-sync

跨机器同步软件配置的单一仓库。目前覆盖 **DeepSeek Harness（DSH）**、**VSCode** 和 **DBHub**。

```
config-sync/
├─ configs/                     软件配置与同步脚本
│  ├─ DBHub/
│  │  ├─ README.md              场景配置入口
│  │  └─ DpackWebNew/           数据源配置和脱敏凭据模板
│  ├─ dsh/
│  │  ├─ config.json            profile 名、本机路径、仓库目录
│  │  ├─ config.local.example.json 本机覆盖模板（实际值不入库）
│  │  ├─ sync.ps1               status / push / pull
│  │  ├─ README.md              指向文档站的使用说明
│  │  └─ desktop/               desktop profile 的清单
│  └─ vscode/
│     ├─ profiles/
│     │  └─ docs.code-profile   从 VSCode 导出的 docs profile
│     └─ README.md              指向文档站的使用说明
├─ docs/                        VitePress 文档
│  ├─ .vitepress/config.mts     站点配置、导航与侧边栏
│  ├─ index.md                  文档首页
│  ├─ DBHub/
│  │  ├─ index.md               DBHub 场景入口
│  │  └─ DpackWebNew/           场景配置与 stdio / HTTP 接入文档
│  ├─ dsh/index.md              DSH 配置与同步
│  └─ vscode/index.md           VSCode Profile 配置
├─ .githooks/pre-commit          提交前自动抓 DSH 清单并暂存
├─ package.json                 文档开发、构建与预览命令
├─ package-lock.json
├─ README.md
├─ .gitignore
└─ .gitattributes
```

DSH 按 profile 分目录（`configs/dsh/desktop/`），以后同步 `web` 再加 `configs/dsh/web/`；
VSCode 只存导出的 `.code-profile` 文件，命名 `configs/vscode/profiles/<profile>.code-profile`。

## 项目文档

文档入口：[config-sync 首页](docs/index.md)。

- [DBHub](docs/DBHub/index.md)：按场景组织配置与接入手顺。
- [DSH 配置与同步](docs/dsh/index.md)：profile 清单、同步命令和常见问题。
- [VSCode Profile 配置](docs/vscode/index.md)：配置的导出、导入与更新。

DBHub 的 DpackWebNew 场景按以下顺序阅读：

1. [DBHub 简介](docs/DBHub/DpackWebNew/DBHub简介.md)
2. [DBHub 配置手顺](docs/DBHub/DpackWebNew/DBHub配置手顺.md)
3. [DBHub 配置内容说明](docs/DBHub/DpackWebNew/DBHub配置内容说明.md)
4. 选择 [stdio 配置](docs/DBHub/DpackWebNew/stdio配置.md)或[启动 DBHub HTTP 服务器](docs/DBHub/DpackWebNew/启动DBHubHTTP服务器.md)，按对应章节接入 Codex / DeepSeek Harness。

在仓库根目录使用 Node.js 22 或更高版本运行：

```powershell
npm ci
npm run docs:dev
```

按终端提示打开本地文档地址。构建与预览：

```powershell
npm run docs:build
npm run docs:preview
```

构建输出位于 `docs/.vitepress/dist/`。文档统一维护在 `docs/`，DBHub 的 DpackWebNew 场景文档位于 `docs/DBHub/DpackWebNew/`，软件配置统一放在 `configs/`，其中 DBHub 数据源配置与脱敏凭据模板位于 `configs/DBHub/DpackWebNew/`。UAT / PRD 的 AWS SSM 本地转发由 aws-unit 统一管理。

## 同步模型

仓库里的 `configs/dsh/desktop/` 是**清单快照**，本机 `~/.dsh/profiles/desktop/` 是**真正生效的 profile**。
DSH 没有跨机同步，所以靠显式操作：

| 命令 | 方向 | 说明 |
|---|---|---|
| `pwsh -File configs/dsh/sync.ps1 status` | 只读 | 比对两边哈希，列出一致 / 不一致 / 只在一侧 |
| `pwsh -File configs/dsh/sync.ps1 push -Stage` | 本机 → 仓库 | 把改动过的清单写进 `configs/dsh/desktop/` 并暂存 |
| `pwsh -File configs/dsh/sync.ps1 pull` | 仓库 → 本机 | 用仓库版本覆盖本机 profile（先备份到 `%TEMP%`） |

`git config core.hooksPath .githooks` 已设置：每次 `git commit` 会先跑
`configs/dsh/sync.ps1 push -Stage -Quiet`，把本机最新清单自动带进提交——**改了配置就不会漏提交**。
停用：`git config --unset core.hooksPath`。

## 本机路径可配置

不同电脑的用户名、盘符、DSH_HOME 可能不同。`configs/dsh/config.json`：

```json
{
  "profile": "desktop",
  "profileDir": "~/.dsh/profiles/{profile}",
  "repoDir": "configs/dsh/{profile}"
}
```

| 字段 | 说明 |
|---|---|
| `profile` | 默认同步哪个 profile |
| `profileDir` | 本机 profile 目录。`~` → 用户主目录，`%VAR%` → 环境变量，相对路径按仓库根解析 |
| `repoDir` | 仓库内存放清单的目录 |

`profileDir` / `repoDir` 里的 `{profile}` 会被替换成实际 profile 名，所以默认值就写成了
`~/.dsh/profiles/{profile}` 和 `configs/dsh/{profile}`。

**优先级**（高 → 低）：

1. 命令行：`-Profile web` / `-ProfileDir "D:\dsh-data\profiles\desktop"`
2. `config.local.json`（每台机器自己建，**不入库**）

   ```powershell
   Copy-Item configs/dsh\config.local.example.json configs/dsh\config.local.json
   notepad configs/dsh\config.local.json
   ```

3. `configs/dsh/config.json`（入库，所有机器共用）

默认值用 `~` 展开，所以**用户名不同**的电脑不用改任何东西；只有 DSH_HOME 被搬家、
或者要同步别的 profile 时才需要用 1 或 2。

## 每台机器第一次

```powershell
git clone <repo-url> D:\Code\config-sync
cd D:\Code\config-sync
git config core.hooksPath .githooks
pwsh -File configs/dsh/sync.ps1 status     # 确认找到了本机 profile
pwsh -File configs/dsh/sync.ps1 pull       # 用仓库版本覆盖本机清单（首次按需）
```

`pull` 会把被覆盖的原文件备份到 `%TEMP%\dsh-config-backup\<时间戳>\`。
如果 `pull` 后 `package.json` / `pnpm-lock.yaml` 变了，在 profile 目录执行
`dsh plugin --profile desktop install` 补齐依赖，并重启 DSH。

## 日常

| 场景 | 操作 |
|---|---|
| 查差异 | `pwsh -File configs/dsh/sync.ps1 status` |
| 改了 DSH 配置要入库 | `git commit` 即可（钩子自动抓取），或先 `push -Stage` |
| 拉到别机器的改动 | `git pull` → `pwsh -File configs/dsh/sync.ps1 pull` → 重启 DSH |
| 同步别的 profile | `-Profile web`（或改 `config.json` 的 `profile`） |

## VSCode

只存 VSCode 自己导出的 `.code-profile` 文件，没有脚本、不自动同步：

```
configs/vscode/profiles/docs.code-profile
```

| 步骤 | 操作 |
|---|---|
| 导出 | VSCode → Profiles → 选中 profile → `...` → **Export...** → 存到 `configs/vscode/profiles/<profile>.code-profile` |
| 导入 | VSCode → Profiles → `New Profile` 下拉 → **Import Profile...** → 选这个文件 |
| 更新 | 改完配置重新 Export 一次覆盖，`git diff` 里能看到设置和扩展的变化 |

`.code-profile` 是自包含的单行 JSON（profile 名、settings、extensions、可选的 keybindings/tasks/snippets/mcp），
导入不依赖本机路径。细节见 [VSCode 文档](docs/vscode/index.md)。

## 永不入库

profile 内的运行态：`node_modules/`、`cordis.yml`（生成物，恒为 `[]`）、`.plugin-manager/`、`.dsh-market/`。
`~/.dsh` 下的其他目录（`sessions/`、`attachments/`、`storages/`、`whale-*`、`.credentials.yaml`）
本来就不在 profile 里，也不在同步范围。

> 另一种做法是让 `DSH_HOME` 直接指向仓库（profile 住在仓库里，零拷贝）。已评估并放弃：
> 会把会话、附件、账号凭据一起搬进仓库目录，隐私与误提交风险大，且每台机器都要以
> `DSH_HOME=...` 的方式启动 DSH。当前方案只同步清单，本机数据不动。

## 注意事项

- 建议**私有仓库**：`cordis.patch.yml` 含本机路径，`pnpm-lock.yaml` 暴露完整依赖树。
- 多机同时改同一份 patch 会冲突：按 git 合并，合并后 `pull` 覆盖本机。
- 本机路径差异（如 `bskPath: 'D:\computerTool\browser-skill'`）可以改成
  `!!js process.env.BSK_PATH`，避免每台机器各自改 patch。
- DSH 升级后 `package.json` 里的 bundle 版本号会变，正常提交即可。

VSCode 部分见 [VSCode 文档](docs/vscode/index.md)，DSH 细节见 [DSH 文档](docs/dsh/index.md)。
