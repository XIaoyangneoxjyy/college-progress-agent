# 技能索引

共 15 个技能。每个目录至少包含一个 `SKILL.md`，本地 Agent 读取其中的 `name` 和 `description` 就能看到技能简介。

| # | 技能 | 功能简介 | 来源/类型 | 路径 |
|---|------|----------|-----------|------|
| 1 | `adobe-master` | 用 Adobe 全家桶做真机修图、剪辑、动效和工程文件交付 | 自建/官方文档参考 | `skills/adobe-master/` |
| 2 | `apk-packaging` | 把 H5/网页项目打包成 Android APK | 自建 | `skills/apk-packaging/` |
| 3 | `apk-to-harmony` | 安卓应用源码级迁移到 HarmonyOS NEXT | 自建/官方文档参考 | `skills/apk-to-harmony/` |
| 4 | `force-uninstaller` | 强制卸载 Windows 软件并清理残留 | 自建 | `skills/force-uninstaller/` |
| 5 | `h5-design-studio` | 制作 H5 活动页、邀请函、宣传页 | 自建/平台规范参考 | `skills/h5-design-studio/` |
| 6 | `harmony-hdstabs-floating-material` | HarmonyOS HdsTabs 悬浮 Dock 与系统材质玻璃 | 自建/官方文档参考 | `skills/harmony-hdstabs-floating-material/` |
| 7 | `hbuilderx-master` | HBuilder X 开发、调试和云打包 | 自建/官方文档参考 | `skills/hbuilderx-master/` |
| 8 | `jianying-editor` | 剪映分镜、剪辑、字幕、调色和导出 | 自建/官方文档参考 | `skills/jianying-editor/` |
| 9 | `liquid-glass-ui` | 液态玻璃、毛玻璃、折射高光 UI | 自建/通用前端写法 | `skills/liquid-glass-ui/` |
| 10 | `m3e-canvas-designer` | Material 3 界面草图与 AI 编码提示词；参考 lnkiai/m3e-canvas（MIT） | 参考开源（MIT） | `skills/m3e-canvas-designer/` |
| 11 | `r3f-3d-web` | React Three Fiber 网页 3D 交互 | 自建/通用前端写法 | `skills/r3f-3d-web/` |
| 12 | `safe-junk-cleaner` | 安全清理 Windows C/D 盘垃圾 | 自建 | `skills/safe-junk-cleaner/` |
| 13 | `shader-gradient-bg` | 动态渐变、极光、Mesh 背景 | 自建/通用前端写法 | `skills/shader-gradient-bg/` |
| 14 | `video-script-master` | 视频脚本提取、仿写、润色和续写 | 自建 | `skills/video-script-master/` |
| 15 | `wps-allrounder` | WPS 文字/表格/演示/PDF 全场景 | 自建/官方文档参考 | `skills/wps-allrounder/` |

## 部署

- 给本地 Agent：看 `AGENT_DEPLOY.md`
- Windows：`powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -TargetDir "<技能目录>"`
- macOS/Linux：`bash ./scripts/install.sh "<技能目录>"`

## 来源说明

完整声明见 `NOTICE.md`。`m3e-canvas-designer` 参考/使用 [lnkiai/m3e-canvas](https://github.com/lnkiai/m3e-canvas)（MIT），本仓库不打包其源码。若认为内容侵权或相似，请在仓库 Issues 留言，我们会删除、替换或补充注释。
