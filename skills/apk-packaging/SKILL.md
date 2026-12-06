---
name: apk-packaging
description: 将 H5/Web 项目打包为可安装的 Android APK（安卓安装包）。当用户提供 H5 作品、网页项目、静态站点（本地目录 / ZIP 压缩包 / 网页链接 / 前端工程源码），并要求输出 APK、"打包成App"、"生成安卓安装包"、或需要在手机上运行的 H5 应用时使用。支持两种运行模式：本地资源模式（H5 离线打包进 APK）与远程 URL 模式（APK 加载在线网页）。自动检测并下载安装缺失的构建工具链（JDK 17 / Android SDK / Gradle），生成 WebView 壳工程，配置应用名 / 包名 / 图标 / 版本，构建并验证 APK。
---

# APK Packaging

## Overview

将 H5/Web 项目打包成 Android APK。核心思路：用 WebView 壳工程包住 H5 页面，再由构建工具链（JDK 17 + Android SDK + Gradle）把壳工程编译成 APK。工具链缺失时自动下载并缓存（一次性成本，之后复用）。

**存储位置（默认全部走 D 盘，避免占用 C 盘）**：
- 工具链缓存：`D:\apk-toolchain`（无 D 盘时回退 `%USERPROFILE%\.doubao-apk-toolchain`）
- Gradle 依赖缓存：`D:\apk-toolchain\gradle-home`（GRADLE_USER_HOME，构建依赖几 GB 级别都在这）
- APK 输出：`D:\apk-output`（无 D 盘时回退 `%USERPROFILE%\Desktop\apk-output`）

## 输入识别（先判断输入类型）

| 输入 | 处理方式 |
|---|---|
| 本地目录（含 index.html） | 本地资源模式：整目录拷入 APK 的 assets，离线可用 |
| ZIP 压缩包 | 先解压，再按本地目录处理 |
| 前端工程（有 package.json 且含 build 脚本） | 先 `npm ci/install` + `npm run build` 产出 dist，再用 dist |
| 网页 URL | 远程 URL 模式：WebView 直接加载该 URL（需网络） |

**默认参数**（用户未指定时）：
- 应用名：取项目目录名（URL 模式取 H5App），超长截断到 24 字符
- 包名：`com.example.h5app`（用户指定时须为合法 Java 包名，仅小写字母/数字/下划线/点，每段不能以数字开头）
- 版本：versionName `1.0.0`，versionCode `1`
- 图标：自动生成（应用名首字符的圆角图标）；可传自定义 PNG
- 构建：默认 debug 包（自动签名、可直接安装）；用户要求正式发布时用 `-Release`（自动生成 keystore 签名）

## 工作流总览

```text
1. 解析输入        → 确定模式（assets / url）与入口 index.html
2. 准备工具链      → scripts/check_env.ps1 检查；缺失则 scripts/setup_toolchain.ps1 自动安装
3. 生成壳工程      → 从 assets/webview-template 复制并注入配置（包名/应用名/版本/URL）
4. 注入 H5 资源    → assets 模式拷入 app/src/main/assets；url 模式写入加载地址
5. 构建           → gradle assembleDebug（或 -Release 时 assembleRelease）
6. 验证           → aapt dump badging 校验包名/版本/应用名，检查 APK 大小
7. 交付           → 输出 APK 完整路径、大小、包名、版本、安装方式
```

## 执行步骤

### Step 1 解析输入

- 目录：定位 `index.html`，找不到则报错并列出目录内容。
- ZIP：`Expand-Archive` 解压到临时目录，递归找第一个 `index.html`。
- URL：校验 `http(s)://`，记为远程模式。
- 前端工程：存在 `package.json` 且含 `build` 脚本 → 有 `package-lock.json` 用 `npm ci`，否则 `npm install`，然后 `npm run build`；以 dist（或 build）下含 `index.html` 的目录为资源根。构建失败则停止并报告错误输出。

### Step 2 工具链

运行 `scripts/check_env.ps1`；若输出 `MISSING_ITEMS`，运行 `scripts/setup_toolchain.ps1` 自动下载安装（版本与 URL 清单见 `references/toolchain-setup.md`）。安装是阻塞式大下载（首次 5-20 分钟、数 GB 空间），用后台任务运行并轮询，不要卡住主流程；磁盘不足时先清理 D 盘或提示用户。

### Step 3-7 生成 / 注入 / 构建 / 验证 / 交付

直接调用 `scripts/build_apk.ps1` 一个脚本完成 3-7（参数见下）。脚本内部：复制模板 → 移动 MainActivity 到包名目录 → 替换占位符 → 生成图标 → 拷贝 H5 资源 → （release 时生成 keystore）→ Gradle 构建 → aapt 校验 → 复制出带应用名的 APK。

## build_apk.ps1 参数

| 参数 | 必填 | 说明 |
|---|---|---|
| `-ProjectPath` | 是 | H5 项目目录 / ZIP 路径 / URL |
| `-OutDir` | 否 | 输出目录，默认 `D:\apk-output` |
| `-AppName` | 否 | 应用名（显示在手机桌面上） |
| `-PackageName` | 否 | 包名，默认 `com.example.h5app` |
| `-VersionName` | 否 | 版本名，默认 1.0.0 |
| `-VersionCode` | 否 | 版本号，默认 1 |
| `-Icon` | 否 | 自定义图标 PNG 路径 |
| `-ToolchainRoot` | 否 | 工具链根目录，默认 `D:\apk-toolchain` |
| `-Release` | 否 | 切换 release 签名构建（自动生成 keystore） |
| `-NoClean` | 否 | 保留已有中间构建目录 |
| `-Install` | 否 | 检测到连接的设备/模拟器时自动 adb 安装 |

## 约束与注意

- 中文/空格路径：工具链缓存与输出目录避免纯中文路径（Gradle 对部分中文字符敏感）；用户项目本身在中文路径时先复制到工作区再构建。
- 大体积 H5（>200MB）会显著拖慢构建，先提示用户。
- `http://` 明文资源：manifest 已开 `android:usesCleartextTraffic="true"`；`https://` 无需处理。
- Vite 等前端框架打包后需 `base: './'`（相对路径），否则 `file://` 下白屏，见 `references/troubleshooting.md`。
- WebView 已开 JS / DOM Storage / MixedContent；`tel:`、`mailto:` 等非 http 链接跳系统浏览器。
- **外部浏览器跳转**：资产模式（离线 H5）下，页面内 `http/https` 链接（如官网、搜索引擎）自动跳系统浏览器打开；URL 模式（加载远程网页）下 `http/https` 留在 WebView 内加载。由 MainActivity 的 `%%OPEN_EXTERNAL%%` 占位符控制，build_apk.ps1 按模式自动注入。
- **返回手势/返回键（壳工程已内置）**：MainActivity 统一在 `onBackPressed()`（全版本兼容手势/导航条/实体键）+ `onKeyDown` 兜底中调用 H5 的 `window.__appBack()`——返回 `true` 留在 APP（H5 负责逐级返回），`false` 才退出 APP。**H5 必须实现 `window.__appBack()`**（建议配合页面级返回栈），否则系统返回会直接退出应用。注意：不使用 `enableOnBackInvokedCallback`/预测性返回反射（曾导致部分 ROM 启动闪退），换取最大兼容性。
- **沉浸式全屏（壳工程已内置）**：状态栏透明，页面内容延伸到状态栏下；H5 通过 `window.AndroidBridge.getStatusBarHeight()` 获取状态栏高度（onload 时读取并设置 `--safe-top`，页面顶部留白用 `calc(14px + var(--safe-top))` 类写法适配）。
- **自适应图标（gen_icon.py 已内置）**：`--custom` 时同时生成 legacy PNG + adaptive icon（`mipmap-anydpi-v26/ic_launcher.xml` + 前景 60% 缩放 + 纯白背景），Android 8.0+ 桌面/微信等自动圆角裁切，无需手动加黑边；自定义校徽类圆标默认白底最干净，可用 `--bg` 指定背景色。

## Resources

### scripts/
- `check_env.ps1`：检查 JDK / Android SDK / Gradle，缺哪项输出 `MISSING_ITEMS`（exit 1）
- `setup_toolchain.ps1`：下载安装缺失工具链（Temurin JDK 17、cmdline-tools、platform 34、build-tools 34.0.0、Gradle 8.5）
- `build_apk.ps1`：主流程，从输入解析到 APK 交付
- `gen_icon.py`：PIL 生成图标（legacy + adaptive icon；可指定文字或自定义图，自定义默认白底）

### references/
- `toolchain-setup.md`：工具链版本、下载地址、安装细节与手动替代方案
- `troubleshooting.md`：常见报错与处理（sdkmanager 许可、Gradle 网络、白屏、签名、包名冲突等）

### assets/
- `webview-template/`：Android WebView 壳工程模板（Gradle 工程文件 + MainActivity + 资源），`_PKG_` 目录是包名占位，由 build_apk.ps1 替换
