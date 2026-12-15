# DBHub 配置

DBHub 配置按使用场景分目录保存。

| 场景 | 配置目录 | 文档 |
| --- | --- | --- |
| DpackWebNew | `DpackWebNew/`：数据源配置、脱敏 `.env` 模板和四个隧道脚本 | [DpackWebNew 配置手顺](../../docs/DBHub/DpackWebNew/DBHub配置手顺.md) |

更多说明见 [DBHub 文档](../../docs/DBHub/index.md)。
使用前，手动将 `DpackWebNew/` 里面的全部文件（包括隐藏的 `.env`）复制到 `~/.config/dbhub/`，不要在目标内再创建 `DpackWebNew/` 层。`~` 表示当前用户的主目录；已有配置时先备份并合并，保留真实 `.env`。
