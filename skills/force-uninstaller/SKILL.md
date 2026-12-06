---
name: force-uninstaller
description: 强制卸载指定程序并删除残留文件、清除该程序占用的注册表项。当用户要求卸载/删除某个已安装软件、强制卸载、卸载不干净、清理软件残留文件、删除软件注册表项、卸载后仍有文件占空间时使用。安全设计：系统组件黑名单拒绝卸载、注册表删除前自动导出备份、残留目录默认进回收站、必须用户确认。
---

# 强制卸载指定程序 + 清残留 + 清注册表（force-uninstaller）

Windows 上强制卸载指定程序并清理残留的工具技能。目标：**卸载干净（程序本体 + 残留文件 + 注册表项），且不伤系统与其他软件**。

## 工作流总览

1. 预检环境（Windows、PowerShell 5.1+）
2. 列出已安装程序 / 匹配用户指定程序（只读）
3. 向用户展示匹配项与卸载计划 → 获得明确确认
4. 停止该程序相关进程
5. 优先调用程序自带静默卸载（UninstallString / msiexec /x）
6. 校验残留（注册表项、安装目录、用户数据）
7. 有残留且已授权 → 强制删除残留目录（默认进回收站）+ 备份后清除注册表项
8. 生成卸载报告（数量、位置、注册表备份路径）

## 安全铁律（不可违反）

* **黑名单组件一律拒绝卸载**：Windows 系统组件、杀毒/安全软件、驱动、运行库（Visual C++/.NET Framework/DirectX）、更新组件、Edge WebView 等。匹配即拒绝并说明。
* **必须先确认**：执行任何变更（停进程/卸载/删目录/删注册表）前必须获得用户对该程序的明确确认。
* **注册表先备份**：删除任何注册表项前，先用 `reg export` 导出 .reg 备份到日志目录。
* **目录删除默认进回收站**：只有用户明确要求永久删除时才用永久删除。
* **用户数据默认不删**：程序在 AppData 下的个人数据目录默认保留；只有用户明确要求（-CleanUserData）才删。
* **只处理用户点名的程序**：不做"猜你想要卸载什么"的批量操作；-List 仅用于查看。

## 执行步骤

### 1. 预检

1. 确认 Windows 与 PowerShell 可用。
2. 阅读 `references/safety-rules.md` 核对黑名单与保护路径。

### 2. 列出 / 匹配程序（只读）

列出全部已安装程序：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -List
```

按名称关键字筛选（先确认程序全名与卸载状态）：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -AppName "程序关键字" -List
```

输出字段：名称 / 版本 / 发布者 / 卸载串 / 安装位置 / 注册表键。

### 3. 展示并确认

向用户展示：匹配到的程序全名、版本、安装位置、要执行的步骤（停进程→静默卸载→删残留目录→备份并清注册表）。**用户明确确认后才能继续。**

### 4. 执行卸载（已确认）

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -AppName "程序名" -Confirm
```

* 默认行为：停止相关进程 → 调用程序自带静默卸载（自动追加 /S /VERYSILENT /qn 等静默参数；MSI 走 `msiexec /x {GUID} /qn`）→ 校验。
* 静默卸载后仍有残留（注册表项或安装目录还在）时，需要强制模式：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -AppName "程序名" -Confirm -Force
```

强制模式会：再次停止残留进程 → 删除安装目录（回收站）→ 导出注册表备份 → 删除该程序的 Uninstall 注册表键与软件注册表键（HKLM/HKCU\Software\<程序名>）。

* 用户明确要求连个人数据一起删时：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -AppName "程序名" -Confirm -Force -CleanUserData
```

（删除 %LOCALAPPDATA%/%APPDATA% 下与程序名匹配的目录，同样进回收站。）

* 仅当用户明确要求"永久删除、不进回收站"时才用永久删除并明确提示不可恢复。
* 默认自动备份注册表；用户明确要求跳过备份时才加 -NoBackup。

### 5. 报告与验证

1. 打开日志（默认 `我的文档\卸载日志\UninstallReport_时间戳.txt`）核对：卸载结果、删除的目录/文件、跳过项、注册表备份 .reg 路径。
2. 用明细 CSV 抽查：确认只删了目标程序相关路径，黑名单程序未动。
3. 向用户汇报：卸载是否成功、删除的残留、注册表备份位置、剩余需手动处理项（如有）。

## 参数速查

| 参数 | 作用 | 默认 |
|---|---|---|
| -List | 只列出已安装程序（配合 -AppName 筛选） | 关闭 |
| -AppName | 目标程序名称关键字（包含匹配） | 空 |
| -Confirm | 执行卸载的确认开关（缺省则只展示计划） | 关闭 |
| -Force | 强制模式：卸载后仍残留则停进程+删目录+清注册表 | 关闭 |
| -CleanUserData | 连 AppData 用户数据目录一起删（回收站） | 关闭 |
| -NoBackup | 跳过注册表备份（需用户明确要求） | 关闭 |
| -ReportDir | 日志输出目录 | 我的文档\卸载日志 |
| -Json | JSON 输出 | 关闭 |
| -SelfTest | 自检黑名单/保护规则 | 关闭 |

## 自检与验证

修改脚本后运行：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -SelfTest
```

验证"无确认不执行"：

```
powershell -NoProfile -ExecutionPolicy Bypass -File "<技能目录>\scripts\uninstall_app.ps1" -AppName "某程序"
# 期望：只展示计划，不执行任何删除/卸载，退出码 2
```

## 边界与注意

* 无卸载串的程序（绿色软件/手动安装）：脚本直接进入强制清理（停进程→删目录→清注册表），但同样需要 -Confirm。
* 卸载串带引号/参数复杂时，脚本做解析；解析失败的用原样执行（会弹出卸载界面，属正常）。
* 杀软/系统组件在黑名单中，直接拒绝。
* 被占用无法删除的文件：自动跳过并在报告中列出（通常是服务/后台进程，停掉后再试）。
