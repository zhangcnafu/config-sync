# vscode —— VSCode 配置

本目录用来放跨机器一致的 VSCode 配置。目前只有说明，内容待补充。

## 建议放什么

Windows 上这些文件在 `%APPDATA%\Code\User\`：

| 本目录 | 来源 | 说明 |
|---|---|---|
| `settings.json` | `%APPDATA%\Code\User\settings.json` | 用户设置 |
| `keybindings.json` | `%APPDATA%\Code\User\keybindings.json` | 快捷键 |
| `snippets\` | `%APPDATA%\Code\User\snippets\` | 自定义代码片段（每语言一个 json） |
| `extensions.txt` | `code --list-extensions` 的输出 | 已装插件清单 |
| `profiles\*.code-profile` | 命令面板 → Profiles → Export Profile | VSCode 原生 profile 导出包（可选） |

**不要放**：`workspaceStorage\`、`globalStorage\`、`state.vscdb`、`logs\`、`Backups\`——这些是运行态，跟着机器和会话走，还会带出隐私数据。

## 导出与恢复

```powershell
# 导出
Copy-Item "$env:APPDATA\Code\User\settings.json"   .\vscode\settings.json -Force
Copy-Item "$env:APPDATA\Code\User\keybindings.json" .\vscode\keybindings.json -Force
Copy-Item "$env:APPDATA\Code\User\snippets"        .\vscode\snippets -Recurse -Force
code --list-extensions > .\vscode\extensions.txt

# 恢复（新机器）
Copy-Item .\vscode\settings.json    "$env:APPDATA\Code\User\settings.json"   -Force
Copy-Item .\vscode\keybindings.json "$env:APPDATA\Code\User\keybindings.json" -Force
Copy-Item .\vscode\snippets         "$env:APPDATA\Code\User\snippets" -Recurse -Force
Get-Content .\vscode\extensions.txt | ForEach-Object { code --install-extension $_ }
```

`settings.json` 里如果有本机绝对路径（比如某台机器独有的解释器、最近的 workspace 列表），换机后按需删改。

## 与 VSCode 自带同步的关系

VSCode 本身有 **Settings Sync**（绑定 GitHub / Microsoft 账号）和 **Profiles**。两者和本仓库并不冲突：

- Settings Sync：省事，但同步粒度是全量、且依赖账号，历史不可审计、回滚不方便。
- 本仓库：能看 diff、能按机器分文件、能放进同一套配置管理体系。
- 原生 Profiles 导出（`.code-profile`）可以一起放进 `profiles\`，相当于一份可导入的快照。

之前对话里确认过：DSH 的插件和账号登录都不跨机同步，VSCode 的 Settings Sync 只解决 VSCode 自己的配置，别指望它覆盖 DSH。

## 待办

等文件放进来后，可以照 `dsh/sync.ps1` 的模式加一个 `vscode/sync.ps1`（push / pull / status），
并把 `.githooks/pre-commit` 里再加一行调用，实现"提交前自动抓取本机 VSCode 配置"。
