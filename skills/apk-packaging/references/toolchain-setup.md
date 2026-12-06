# 工具链安装说明（setup_toolchain.ps1 依据）

## 版本与来源

| 组件 | 版本 | 下载地址 |
|---|---|---|
| JDK | Temurin 17（清华镜像，脚本自动取最新文件名，固定回退 17.0.20.1_1） | https://mirrors.tuna.tsinghua.edu.cn/Adoptium/17/jdk/x64/windows/ |
| Android cmdline-tools | 12.0（build 11076708） | https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip |
| Android platform | android-34 | sdkmanager 安装 |
| Android build-tools | 34.0.0 | sdkmanager 安装 |
| Gradle | 8.5 | 腾讯镜像 https://mirrors.cloud.tencent.com/gradle/gradle-8.5-bin.zip（回退华为 https://mirrors.huaweicloud.com/gradle/ 、官方 services.gradle.org） |
| Android Gradle Plugin | 8.2.2 | google() maven，构建时自动拉取 |

## 兼容性依据

- AGP 8.2 要求 Gradle ≥ 8.2 且 JDK 17：本组合 Gradle 8.5 + JDK 17 满足。
- compileSdk 34 要求 AGP ≥ 8.1.1：8.2.2 满足。
- minSdk 24 / targetSdk 34：WebView 壳工程常规组合（Android 7.0+）。

## 目录约定（默认走 D 盘，C 盘紧张）

| 用途 | 默认路径 | 说明 |
|---|---|---|
| 工具链根 | `D:\apk-toolchain` | 无 D 盘回退 `%USERPROFILE%\.doubao-apk-toolchain` |
| JDK | `<root>\jdk` | |
| Android SDK | `<root>\sdk` | 含 platform-tools / platforms / build-tools |
| Gradle | `<root>\gradle` | 发行版解压 |
| Gradle 依赖缓存 | `<root>\gradle-home` | GRADLE_USER_HOME，AGP 及依赖都缓存在这 |
| APK 输出 | `D:\apk-output` | 无 D 盘回退桌面 apk-output |

## 手动替代方案（脚本下载失败时）

1. 手动下载 JDK 17 zip 和 gradle-8.5-bin.zip，解压后分别放到 `D:\apk-toolchain\jdk`、`D:\apk-toolchain\gradle`（目录内需直接有 bin\java.exe / bin\gradle.bat）。
2. 下载 cmdline-tools zip，解压到 `D:\apk-toolchain\cmdline-tools\latest`（需直接含 bin\sdkmanager.bat）。
3. 设置环境后执行：

```powershell
$env:JAVA_HOME = "D:\apk-toolchain\jdk"
$sm = "D:\apk-toolchain\cmdline-tools\latest\bin\sdkmanager.bat"
& $sm "--sdk_root=D:\apk-toolchain\sdk" --licenses
& $sm "--sdk_root=D:\apk-toolchain\sdk" "platform-tools" "platforms;android-34" "build-tools;34.0.0"
```

## 清理与重装

- 单组件损坏：删除对应目录（或 downloads 下 zip）后重跑 `setup_toolchain.ps1`。
- Gradle 依赖损坏：删除 `D:\apk-toolchain\gradle-home\caches` 后重试。
- 释放 C 盘：若曾用旧默认路径，删除 `%USERPROFILE%\.doubao-apk-toolchain` 和 `%USERPROFILE%\.gradle`。

## 网络要求

需能访问 `mirrors.tuna.tsinghua.edu.cn`、`mirrors.cloud.tencent.com`、`dl.google.com`、`repo.maven.apache.org`（maven 依赖）。**注意**：部分网络无法访问 github.com（Adoptium 官方下载会跳转 github，因此用清华镜像）；services.gradle.org 的下载会跳转其海外 CDN，也可能失败，因此 Gradle 优先走腾讯/华为镜像。下载使用 curl.exe（带 `--retry`），无 curl 时回退 Invoke-WebRequest。

### 手动替代方案中的下载地址（镜像版）

1. 手动下载 JDK 17 zip（清华镜像目录下选 `OpenJDK17U-jdk_x64_windows_hotspot_*.zip`）和 gradle-8.5-bin.zip（腾讯镜像），解压后分别放到 `D:\apk-toolchain\jdk`、`D:\apk-toolchain\gradle`（目录内需直接有 bin\java.exe / bin\gradle.bat）。
