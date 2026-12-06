---
name: safe-junk-cleaner
description: 安全清理 Windows 电脑 C盘/D盘垃圾：系统缓存、临时文件、浏览器缓存、软件日志、D盘下载目录中的长期未使用垃圾，全程安全过滤，绝不删除用户资料/程序/软件配置。当用户要求清理磁盘垃圾、释放磁盘空间、清理C盘D盘缓存/临时文件/浏览器缓存/软件日志/下载目录垃圾，且要求（或隐含要求）不能误删个人文件时使用。Use when the user asks to clean junk on Windows C/D drives (temp files, system cache, browser cache, software logs, download-folder junk) safely without ever deleting personal files, and wants a scan report + confirmed cleanup + cleanup log.
---

# C盘D盘安全垃圾清理（safe-junk-cleaner）

Windows 上安全清理 C/D 盘垃圾的工具技能。核心目标：**只清理明确的无用垃圾，绝不触碰用户资料**。

## 工作流总览

1. 预检环境（Windows、用户目录、C/D 盘是否存在）
2. 扫描（只读）→ 得到候选垃圾清单、预估释放空间
3. 向用户展示清单 → 获得明确确认（逐项/整体均可，必须确认）
4. 执行清理（默认进回收站；高危文件先备份）
5. 生成并展示清理日志（数量、释放空间、保护目录清单）

## 安全铁律（不可违反）

- **先扫描报告，再等待确认，最后才删除**。任何一步跳过即视为违规。
- 用户资料文件（文档/照片/视频/设计稿/压缩包/项目文件/数据库/邮件等）、程序 exe、安装包、软件配置文件、系统关键目录——**一律不删**。完整保护清单见 `references/safety-rules.md`。
- 只扫描白名单目录（C:\Windows\Temp、%TEMP%、浏览器缓存目录、CrashDumps、D 盘明确命名的下载目录）。**绝不遍历** Desktop/Documents/Pictures/Program Files/System32 等用户或系统目录。
- D 盘只扫下载目录，且只清理长期未使用（默认 ≥180 天）且匹配垃圾模式的文件；`.zip/.rar/.exe/.msi` 等一律保留。
- 删除默认进回收站（可恢复）；只有用户明确要求"永久删除"时才用永久删除。
- 拿不准的文件 → 保留。宁可少清理，不可误删。

## 执行步骤

### 1. 预检

1. 确认操作系统为 Windows（PowerShell 可用）。
2. 确认用户资料目录与盘符：`Test-Path C:\`、`Test-Path D:\`。
3. 阅读 `references/safety-rules.md` 确认保护清单（如有疑问再对照脚本常量）。

### 2. 扫描（只读）

运行脚本（默认就是只扫描，不删任何文件）：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\safe_clean.ps1" -MaxListItems 200
```

- 输出包含：扫描根目录白名单、候选文件数、预估释放空间、分类统计、候选清单（按大小降序）、保护目录清单。
- 如需机器可读结果给用户呈现，加 `-Json`。
- 需要看全部候选时调大 `-MaxListItems`；候选极多时注意输出长度，只向用户呈现摘要 + 最大的前几十项。

### 3. 向用户展示并确认

把扫描结果整理给用户，必须包含：
- 候选垃圾文件数与预估释放空间（按分类列出）；
- 删除方式说明：默认进回收站，可恢复；被占用文件自动跳过；
- 保护目录清单（本次不会碰的区域）。

**未得到用户明确确认前，不得执行清理。** 用户可能指定保留某些文件/目录，此时用：

```powershell
# 保留指定路径（多个用逗号分隔）
... -ExcludePath "C:\Windows\Temp\某子目录"
# 按文件名正则保留
... -ExcludeNamePattern "keepme|donttouch"
```

### 4. 执行清理（已确认后）

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\safe_clean.ps1" -Clean -Confirm
```

- `-Clean` 不带 `-Confirm` 会被脚本拦截（退出码 2），这是安全机制，不是故障。
- 用户要求额外保险时加备份目录：`-BackupPath "D:\清理备份"`（删除前先复制高危文件）。
- 仅当用户明确要求"永久删除、不进回收站"时才加 `-NoRecycleBin`，并在执行前向用户说明不可恢复。
- 清理后脚本会输出：回收站/永久删除/跳过数量、释放空间、C/D 盘可用空间变化、日志文件路径。

### 5. 报告与验证

1. 打开日志文件（默认在我的文档\PC清理日志\CleanupReport_时间戳.txt），核对：清理文件数量、释放空间、保护目录清单、删除明细。
2. 用明细 CSV 抽查若干文件路径，确认没有删除用户资料（全部应为 tmp/log/cache 类）。
3. 向用户汇报：清理数量、释放空间（含各盘可用空间变化）、跳过的保护目录、日志位置。

## 参数速查

| 参数 | 作用 | 默认 |
|---|---|---|
| （无） | 只扫描输出报告 | - |
| -Clean -Confirm | 执行清理（两者必须同时出现） | 关闭 |
| -Json | 输出 JSON 报告 | 关闭 |
| -MinDownloadAgeDays | D盘下载垃圾最小存在天数 | 180 |
| -TempAgeDays | 临时/缓存文件最小存在天数 | 0 |
| -IncludePrefetch | 扫描 Prefetch（保守默认关闭） | 关闭 |
| -ExcludePath | 额外保护路径 | 无 |
| -ExcludeNamePattern | 额外文件名正则保护 | 无 |
| -BackupPath | 删除前的高危文件备份目录 | 无 |
| -NoRecycleBin | 永久删除（需用户明确要求） | 关闭 |
| -MaxListItems / -MaxCandidates | 输出条数 / 候选上限 | 200 / 200000 |
| -ReportDir | 日志输出目录 | 我的文档\PC清理日志 |
| -SelfTest | 运行安全过滤自检（16 项断言） | 关闭 |

## 自检与验证

每次交付前（或脚本被修改后）运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\safe_clean.ps1" -SelfTest
```

必须 16 项全部 PASS 才能交付。验证"无确认不可删除"机制：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\safe_clean.ps1" -Clean
# 期望：打印"安全拦截"，退出码 2，不删除任何文件
```

## 边界与注意

- 无 D 盘或 D 盘无下载目录：脚本自动跳过，正常现象。
- 浏览器缓存中部分文件被占用：自动跳过，无需用户关闭浏览器。
- 删除全程进回收站优先；若用户回收站容量小，超大文件可能被跳过。
- 不要在未经确认的情况下给用户"永久删除"方案；默认永远先给回收站方案。
