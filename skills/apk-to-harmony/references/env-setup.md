# 环境准备（env-setup）

## 目录

- [1. 环境清单](#1-环境清单)
- [2. 安装 DevEco Studio](#2-安装-deveco-studio)
- [3. 安装鸿蒙内置智能体（CodeArts）](#3-安装鸿蒙内置智能体codearts)
- [4. 环境变量配置](#4-环境变量配置)
- [5. 登录与验证](#5-登录与验证)

---

## 1. 环境清单

| 组件 | 要求 | 用途 |
|---|---|---|
| 操作系统 | Windows 10/11 x64，或 macOS 12+（含 Apple Silicon） | 开发环境 |
| DevEco Studio | 6.0.0 及以上 | 鸿蒙官方 IDE（内置 SDK、Node.js、Hvigor、ohpm 工具链） |
| 鸿蒙内置智能体（华为云 CodeArts 代码智能体） | 26.9.1 及以上客户端 | AI 辅助把安卓工程改造为鸿蒙工程 |
| Python | 3.x | 智能体依赖 |
| Node.js | 21 或以上 | 鸿蒙工具链依赖 |
| Git | 任意版本 | 工程管理 |
| 华为账号 | 已实名认证 | DevEco Studio 登录、真机调试、打包 |

**说明**：DevEco Studio 从 NEXT Developer Beta 起内置打包 SDK/Node.js/Hvigor/ohpm，安装后免单独配置大部分工具链。

## 2. 安装 DevEco Studio

1. 打开官方下载中心：华为开发者联盟 → 下载中心 → DevEco Studio（需登录华为账号）
2. 下载对应系统安装包，按完整性校验指导校验
3. Windows：运行安装程序，建议装到非中文路径（如 `D:\DevEco Studio`）
4. 首次启动：勾选组件（SDK 等），等待下载完成

**易错点**：安装路径含中文可能导致工具链报错；版本过旧（<6.0）缺少鸿蒙迁移相关能力，先升级。

## 3. 安装鸿蒙内置智能体（CodeArts）

1. 华为云码道 CodeArts 官网下载客户端（26.9.1+），按"快速启动"安装
2. 安装后登录华为云账号（需实名认证）
3. 验证客户端可用：新建/打开一个空文件夹作为项目目录

**易错点**：智能体改造 Android 应用的能力依赖 DevEco Studio 环境，两者都要装；登录账号不一致会导致权限问题。

## 4. 环境变量配置

新增用户/系统变量（Windows 操作示例）：

```
变量名：DEVECO_HOME
变量值：DevEco Studio 安装目录（如 D:\DevEco Studio）
```

- Windows：设置 → 系统 → 高级系统设置 → 环境变量 → 新建
- macOS：在 shell 配置（.zshrc）中 export DEVECO_HOME=/Applications/DevEco Studio.app/Contents/MacOS
- 配置后重启终端/IDE 生效

**易错点**：环境变量不生效 → 未重启 IDE 或变量值写错；Node.js 不在 PATH 会导致 hvigor 构建失败。

## 5. 登录与验证

1. 打开 DevEco Studio → 使用已实名认证的华为账号登录
2. 验证工具链：新建一个空白 HarmonyOS 工程 → 构建 → 确认能生成 HAP（见 `build-publish.md`）
3. 配置模拟器：DevEco Studio → 设备管理器 → 创建/启动模拟器（鸿蒙模拟器随 IDE 提供）

**易错点**：不登录无法真机调试和打包；模拟器首次启动需下载系统镜像，时间较长属正常。

---

**官方入口**：下载 DevEco Studio 与完整性校验：developer.huawei.com（搜索"DevEco Studio 下载"）；CodeArts 智能体：华为云码道官网。版本细节以官方下载页为准。
