# 大学生进步Agnet

> 面向大学生学习、创作与开发的技能库。当前收录 15 个技能，覆盖设计、H5、安卓/鸿蒙、视频、办公和 Windows 系统维护。

这是一个学习阶段的个人项目，不是任何软件或平台的官方项目。每个技能都是独立目录，可以单独下载，也可以交给本地 Agnet 自动部署。

## 一键交给本地 Agnet 部署

把仓库链接和下面这段话发给你的本地 Agent（Agnet）：

> 读取这个仓库的 `AGENT_DEPLOY.md`，把 `skills/` 下的 15 个技能部署到我的本地 Agnet 技能目录。部署前先备份同名目录，部署后逐个读取 `SKILL.md` 的简介并列出结果，确认本地能看到每个技能是做什么的。

Agent 会按 `AGENT_DEPLOY.md` 执行：

1. 读取 `catalog.json`，核对 15 个技能；
2. 复制整个技能目录，保留 `references/`、`assets/`、`scripts/`；
3. 检查每个目录里是否有 `SKILL.md`；
4. 在目标目录生成 `AGNET_SKILLS_INDEX.md`，让本地 Agent 能直接看到技能简介和路径。

Windows 也可以直接运行：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -TargetDir "<你的技能目录>"
```

macOS / Linux：

```bash
bash ./scripts/install.sh "<你的技能目录>"
```

## 手动安装

1. 下载仓库 ZIP，或克隆仓库；
2. 把 `skills/<技能名>/` 整个目录复制到本地 Agent 的技能目录；
3. 重启或刷新 Agent，确认它能读取每个目录下的 `SKILL.md`。

常见技能目录：

- 豆包工作：`C:\Users\<用户名>\AppData\Local\DoubaoWork\User Data\Default\.doubaowork\agent_mode\workspace\.user_skills`
- Claude Code：`~/.claude/skills`
- Codex：`~/.codex/skills`
- 其他 Agent：以它自己的技能目录设置为准

## 技能清单（15）

| # | 技能 | 功能备注 | 来源/类型 |
|---|------|----------|-----------|
| 1 | [adobe-master](skills/adobe-master/SKILL.md) | 用 Photoshop、Illustrator、Premiere Pro、After Effects 等做真机修图、剪辑、动效，交付 `.psd`/`.prproj`/`.aep`/`.ai` 工程文件 | 自建/官方文档参考 |
| 2 | [apk-packaging](skills/apk-packaging/SKILL.md) | 把 H5、网页或前端项目打包成 Android APK，支持本地资源与远程 URL，自动检测或安装 JDK、Android SDK、Gradle | 自建 |
| 3 | [apk-to-harmony](skills/apk-to-harmony/SKILL.md) | 把安卓单机或轻量应用做源码级迁移到 HarmonyOS NEXT，生成 HAP 并在模拟器或真机验证 | 自建/官方文档参考 |
| 4 | [force-uninstaller](skills/force-uninstaller/SKILL.md) | 强制卸载 Windows 软件并清理残留文件、注册表项，带系统组件黑名单、备份和确认 | 自建 |
| 5 | [h5-design-studio](skills/h5-design-studio/SKILL.md) | 用墨刀、人人秀等平台或自主代码制作 H5 活动页、邀请函、宣传页，支持批量创建和导出 | 自建/平台规范参考 |
| 6 | [harmony-hdstabs-floating-material](skills/harmony-hdstabs-floating-material/SKILL.md) | 在 HarmonyOS ArkUI 中配置 HdsTabs 悬浮 Dock、系统材质玻璃、深浅色和材质等级 | 自建/官方文档参考 |
| 7 | [hbuilderx-master](skills/hbuilderx-master/SKILL.md) | HBuilder X 项目创建、uni-app/H5 开发、真机调试、云打包和常见报错排查 | 自建/官方文档参考 |
| 8 | [jianying-editor](skills/jianying-editor/SKILL.md) | 剪映分镜、剪辑结构、节奏卡点、转场、字幕、调色、音效和导出参数 | 自建/官方文档参考 |
| 9 | [liquid-glass-ui](skills/liquid-glass-ui/SKILL.md) | iOS 26 风格液态玻璃、毛玻璃、折射高光、鼠标跟随和 Q 弹悬浮效果 | 自建/通用前端写法 |
| 10 | [m3e-canvas-designer](skills/m3e-canvas-designer/SKILL.md) | 拖拽画 Material 3 界面草图，连接多页面流程，导出 AI 编码提示词；参考 lnkiai/m3e-canvas（MIT） | 参考开源（MIT） |
| 11 | [r3f-3d-web](skills/r3f-3d-web/SKILL.md) | 用 React Three Fiber 做网页 3D 模型展示、鼠标交互、光影材质和粒子效果 | 自建/通用前端写法 |
| 12 | [safe-junk-cleaner](skills/safe-junk-cleaner/SKILL.md) | 安全清理 Windows C/D 盘缓存、临时文件、浏览器缓存、软件日志和下载目录垃圾，不删个人资料 | 自建 |
| 13 | [shader-gradient-bg](skills/shader-gradient-bg/SKILL.md) | 做动态渐变、极光、Mesh 渐变背景，支持多色流动、鼠标交互和玻璃拟态搭配 | 自建/通用前端写法 |
| 14 | [video-script-master](skills/video-script-master/SKILL.md) | 视频脚本提取、仿写、生成、润色、续写，输出口播词、分镜脚本和短视频文案 | 自建 |
| 15 | [wps-allrounder](skills/wps-allrounder/SKILL.md) | WPS 文字、表格、演示、PDF 的排版写作、公式函数、图表、模板和格式转换 | 自建/官方文档参考 |

## 目录结构

```text
college-progress-agent/
├─ skills/                 # 15 个独立技能，每个至少含 SKILL.md
├─ catalog.md              # 中文技能索引
├─ catalog.json            # 给 Agent 读取的机器可读索引（含完整简介）
├─ AGENT_DEPLOY.md         # 给本地 Agnet 的自动部署说明
├─ scripts/install.ps1     # Windows 部署脚本
├─ scripts/install.sh      # macOS / Linux 部署脚本
├─ NOTICE.md               # 来源、第三方与侵权处理声明
└─ LICENSE                 # 原创部分的使用许可
```

## 声明与来源

本仓库的技能主要在学习阶段整理和开发，期间参考过公开文档、教程和开源项目，并在此基础上做了自主改写、组合和优化；不是对任何项目的官方复刻，也不代表原作者或软件厂商背书。

- `m3e-canvas-designer` 参考并使用 [lnkiai/m3e-canvas](https://github.com/lnkiai/m3e-canvas)（MIT License），本仓库不打包它的源码，只保留使用说明和入口；相关版权归原作者。
- HarmonyOS、Adobe、WPS、剪映、HBuilder X 等名称、接口和商标归各自权利人；相关技能是操作指南，不是官方文档。
- 其余技能为自建流程、脚本或通用前端写法；其中可能包含学习阶段参考过的公开示例，具体以各技能文件和 `NOTICE.md` 为准。

如果你认为某个技能或片段与你的作品相似、涉及侵权，请在本仓库的 [Issues](https://github.com/XIaoyangneoxjyy/college-progress-agent/issues) 留言，附上具体文件路径和原作品链接；我们会删除、替换，或在文件中补充来源和注释。

## 使用与授权

- 作者原创部分采用 MIT License，见 `LICENSE`；可以学习、修改和再分发，但请保留版权与许可声明。
- 第三方项目、文档、商标和素材仍按各自许可证或权利人的要求使用；本仓库不会因为整体采用 MIT 就重新授权这些内容。
- 技能里的卸载、清理、打包、迁移脚本会修改本机环境。运行前请先读脚本、备份数据，并只在你自己有权操作的电脑上使用。

## 维护说明

- `catalog.md` 和 `catalog.json` 由 `skills/` 目录生成/维护，新增或删除技能时一起更新。
- 提交前确认每个 `skills/<名称>/SKILL.md` 都有 `name` 和 `description`，否则本地 Agent 可能看不到技能简介。
