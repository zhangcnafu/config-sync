# VSCode Profile 配置

仓库的 `configs/vscode/` 目录存放从 VSCode 导出的 `.code-profile` 文件，不做脚本同步。

```
configs/vscode/
├─ profiles/
│  └─ docs.code-profile     ← 从 docs profile 导出
└─ README.md
```

命名约定：`profiles/<profile 名>.code-profile`。

## 怎么导出

VSCode → 左下角齿轮 → **Profiles** → 选中 profile（如 `docs`）→ 右侧 `...` → **Export...**，
保存到 `configs/vscode/profiles/<profile 名>.code-profile`。

## 怎么导入

VSCode → **Profiles** → `New Profile` 下拉 → **Import Profile...** → 选择仓库里的
`.code-profile` 文件。导入会带回该 profile 的设置、快捷键、Tasks、MCP Servers、Snippets 和扩展清单。

## 文件里有什么

`.code-profile` 是 VSCode 自己的导出格式（单行 JSON），包含：

| 字段 | 内容 |
|---|---|
| `name` | profile 名，如 `docs` |
| `settings` | 该 profile 的 `settings.json`（转义后的字符串） |
| `extensions` | 扩展清单（id、uuid、是否 disabled 等） |
| `keybindings` / `tasks` / `snippets` / `mcp` | 有内容时才会出现 |

它是自包含的，导入时不依赖本机路径，所以换机器直接可用。

## 注意

- 不复用 `configs/dsh/sync.ps1` 的自动抓取：profile 不会随本机改动自动更新，改完配置要重新导出一次覆盖。
- 每次重新导出后，`git diff` 会显示变化（设置项、扩展增删），按需提交。
- `.code-profile` 里可能含本机绝对路径（例如某些设置的路径值），提交前看一眼 diff，必要时先删掉。
