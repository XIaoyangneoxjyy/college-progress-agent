# 给本地 Agnet 的自动部署说明

本文件是给“下载仓库后负责部署的 Agent”看的。目标是：把本仓库 `skills/` 下的 15 个技能复制到本地 Agnet 的技能目录，并让本地 Agent 能看到每个技能的简介。

## 0. 先确认仓库完整

1. 确认当前目录是仓库根目录，能看到：
   - `skills/`
   - `catalog.json`
   - `scripts/install.ps1`
   - `scripts/install.sh`
2. 读取 `catalog.json`，确认 `skill_count` 是 15，并且 `skills/` 下有 15 个目录。
3. 如果有缺失，先重新下载仓库 ZIP，不要继续部署。

## 1. 选择目标目录

优先使用用户指定的目录。用户没有指定时，按本地 Agent 类型选择：

| 本地 Agent | 常见技能目录 |
|---|---|
| 豆包工作 | `C:\Users\<用户名>\AppData\Local\DoubaoWork\User Data\Default\.doubaowork\agent_mode\workspace\.user_skills` |
| Claude Code | `~/.claude/skills` |
| Codex | `~/.codex/skills` |
| 其他支持 `SKILL.md` 的 Agent | 以该 Agent 的设置或文档为准 |

不要猜一个不存在的目录。目标目录不确定时，先问用户；用户要求“自动部署”时，可以用脚本的 `-TargetDir` 参数指定已确认的目录。

## 2. 用脚本部署（推荐）

### Windows

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -TargetDir "<目标技能目录>"
```

### macOS / Linux

```bash
bash ./scripts/install.sh "<目标技能目录>"
```

脚本会：

- 逐个复制 `skills/<名称>/` 整个目录，保留 `references/`、`assets/`、`scripts/`；
- 目标目录已有同名技能时，先复制到 `.backup-<时间戳>/`，再覆盖；
- 检查每个目标目录是否有 `SKILL.md`；
- 生成 `AGNET_SKILLS_INDEX.md` 和 `AGNET_SKILLS_CATALOG.json`，让本地 Agent 能看到技能简介；
- 输出每个技能的 `name` 和 `description`。

## 3. 手动部署（脚本不可用时）

逐个复制 `skills/<名称>/` 到目标目录，保持目录结构，不要只复制 `SKILL.md`。每个目标目录必须满足：

```text
<目标技能目录>/<名称>/SKILL.md
```

复制后读取 `SKILL.md` 开头 frontmatter 的 `name` 和 `description`；如果缺失，停止并报告是哪个技能。

## 4. 部署后验证

1. 目标目录下应有 15 个技能目录。
2. 每个技能目录都有 `SKILL.md`。
3. 打开 `AGNET_SKILLS_INDEX.md`，确认 15 行技能简介都存在。
4. 让本地 Agent 重新加载技能列表；如果 Agent 需要重启，按它的要求重启。
5. 对本地 Agent 说：

> 列出你当前能看到的技能，并说明每个技能是做什么的。

确认它至少能读出这 15 个技能的简介，而不是只看到目录名。

## 5. 注意事项

- 不要删除目标目录里不属于本仓库的技能。
- 覆盖同名技能前必须备份；备份失败就停止。
- 技能里的卸载、清理、注册表、打包和迁移脚本会修改系统，部署后也要提醒用户先阅读再运行。
- 如果用户只想安装其中几个技能，按用户点名的目录复制，不要一次性覆盖全部。
