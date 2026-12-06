# 常见问题排查

## 1. 工具链

- **sdkmanager 卡在许可确认**：脚本已自动应答 y；手动时运行 `sdkmanager --licenses` 全部输 y。
- **sdkmanager 报 Java 错误**：确认 `JAVA_HOME` 指向 JDK 17 根目录且 `java -version` 可用。
- **下载失败/超时**：需能访问 services.gradle.org、dl.google.com、api.adoptium.net；脚本带重试仍失败时用 toolchain-setup.md 的手动方案。
- **磁盘空间**：工具链整体数 GB，默认在 D 盘；C 盘不足时不要手动把目录挪回 C。

## 2. Gradle 构建

- **中文/特殊字符路径报错**：输出目录和项目路径避免中文；构建脚本会把项目复制到工作区，仍报错就把 `-OutDir` 指到纯英文路径。
- **首次构建慢**：AGP 与依赖需下载数百 MB（缓存于 `D:\apk-toolchain\gradle-home`），属正常；后续复用。
- **Could not resolve / SSL 报错**：删除 `D:\apk-toolchain\gradle-home\caches\modules-2` 重试；企业网络需代理时在 gradle.properties 增加 `systemProp.http.proxyHost` / `systemProp.http.proxyPort`（https 同理）。
- **Java 版本冲突**：脚本已固定 JDK 17；若用户机器有其他 JDK 干扰，以脚本内 `$env:JAVA_HOME` 为准。

## 3. 白屏 / 加载问题

- **file:// 下白屏**：Vite 打包需 `base: './'`（vite.config.js 中设置）后重新 `npm run build`；检查 index.html 内资源均为相对路径。
- **http 请求被拦**：manifest 已开 `android:usesCleartextTraffic="true"`；自定义 manifest 时保留该属性。
- **JS 不执行**：WebView 已开 `setJavaScriptEnabled(true)`；真机调试用 `chrome://inspect`（手机需开 USB 调试）。
- **远程 URL 模式打不开**：确认手机联网、URL 公网可访问；优先 https。

## 4. 安装 / 签名

- **安装失败 -505 / 签名不一致**：旧包与新包同名但签名不同（debug vs release），先卸载旧应用再装。
- **release 签名**：构建时自动生成 `release.keystore`（密码 doubao2026，仅供本机演示；正式上架必须换强密码并妥善保管 keystore，丢了无法更新）。
- **包名冲突**：换 `-PackageName`。
- **minSdk 24**：Android 7.0 以下无法安装（2026 年已极罕见）。

## 5. 其他

- **aapt 未找到**：build-tools 未装全，重跑 setup_toolchain.ps1。
- **图标生成失败**：确认 Python 与 PIL 可用（`python -c "import PIL"`）；无 PIL 时技能退回纯文本提示，可改用 `-Icon` 传 PNG。
