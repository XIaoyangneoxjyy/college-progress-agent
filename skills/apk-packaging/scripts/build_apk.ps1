param(
    [Parameter(Mandatory = $true)][string]$ProjectPath,
    [string]$OutDir = "",
    [string]$AppName = "",
    [string]$PackageName = "com.example.h5app",
    [string]$VersionName = "1.0.0",
    [int]$VersionCode = 1,
    [string]$Icon = "",
    [string]$ToolchainRoot = "",
    [switch]$Release,
    [switch]$NoClean,
    [switch]$Install
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---- 默认路径：优先 D 盘，避免占用 C 盘 ----
if (-not $ToolchainRoot) {
    if (Test-Path "D:\") { $ToolchainRoot = "D:\apk-toolchain" } else { $ToolchainRoot = "$env:USERPROFILE\.doubao-apk-toolchain" }
}
if (-not $OutDir) {
    if (Test-Path "D:\") { $OutDir = "D:\apk-output" } else { $OutDir = "$env:USERPROFILE\Desktop\apk-output" }
}

$skillRoot = Split-Path -Parent $PSScriptRoot
$template = Join-Path $skillRoot "assets\webview-template"

function Info([string]$m) { Write-Output "[apk] $m" }

# ---------- 0.1 SDK / Gradle 探测（工具链目录优先，其次本机全局安装，换电脑/离线也能用） ----------
function Find-Sdk {
    $cands = @("$ToolchainRoot\sdk")
    if ($env:ANDROID_HOME) { $cands += $env:ANDROID_HOME }
    if ($env:ANDROID_SDK_ROOT) { $cands += $env:ANDROID_SDK_ROOT }
    if ($env:LOCALAPPDATA) { $cands += (Join-Path $env:LOCALAPPDATA "Android\Sdk") }
    $cands += "C:\Android\Sdk", "D:\Android\Sdk", "C:\Program Files (x86)\Android\android-sdk"
    foreach ($c in $cands) {
        if (-not $c) { continue }
        if (-not (Test-Path "$c\platform-tools\adb.exe")) { continue }
        $aapt = Get-ChildItem (Join-Path $c "build-tools") -Recurse -Filter "aapt.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        $plat = Get-ChildItem (Join-Path $c "platforms") -Directory -Filter "android-*" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($aapt -and $plat) { return $c }
    }
    return ""
}
function Find-Gradle {
    $cands = @("$ToolchainRoot\gradle\bin\gradle.bat")
    if ($env:GRADLE_HOME) { $cands += (Join-Path $env:GRADLE_HOME "bin\gradle.bat") }
    $asGradle = Get-ChildItem "C:\Program Files\Android\Android Studio\gradle" -Directory -Filter "gradle-*" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($asGradle) { $cands += (Join-Path $asGradle.FullName "bin\gradle.bat") }
    foreach ($g in $cands) { if ($g -and (Test-Path $g)) { return $g } }
    $sys = Get-Command gradle -ErrorAction SilentlyContinue
    if ($sys) { return $sys.Source }
    return ""
}
$sdk = Find-Sdk
$gradle = Find-Gradle
if (-not $sdk) {
    throw "⚠ 未找到 Android SDK（需要含 platform-tools\adb.exe + build-tools\*\aapt.exe + platforms\android-*）。请在打包窗口把工具链目录指向已有 SDK 的文件夹（如 D:\apk-toolchain），或安装 Android SDK 后重试。"
}
if (-not $gradle) {
    throw "⚠ 未找到 Gradle。请在工具链目录中放 gradle\bin\gradle.bat，或安装 Gradle / Android Studio 后重试。"
}
Info "using SDK: $sdk"
Info "using Gradle: $gradle"

# ---------- 0. 工具链 ----------
# 探测可用 JDK（须含 javac，区分 JDK/JRE；本机 Adoptium / Android Studio jbr 也算）
function Find-Jdk {
    $cands = @("$ToolchainRoot\jdk")
    $nested = Get-ChildItem $ToolchainRoot -Directory -Filter "jdk-*" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($nested) { $cands += $nested.FullName }
    if ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\javac.exe")) { $cands += $env:JAVA_HOME }
    $adoptium = Get-ChildItem "C:\Program Files\Eclipse Adoptium" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($adoptium -and (Test-Path "$adoptium.FullName\bin\javac.exe")) { $cands += $adoptium.FullName }
    $asJbr = "C:\Program Files\Android\Android Studio\jbr"
    if (Test-Path "$asJbr\bin\javac.exe") { $cands += $asJbr }
    foreach ($c in $cands) {
        if ($c -and (Test-Path "$c\bin\java.exe") -and (Test-Path "$c\bin\javac.exe")) { return $c }
    }
    return ""
}
$jdkHome = Find-Jdk
if (-not $jdkHome) {
    Info "toolchain incomplete, installing (first run may take 5-20 min)..."
    & (Join-Path $PSScriptRoot "setup_toolchain.ps1") -ToolchainRoot $ToolchainRoot
    if ($LASTEXITCODE -ne 0) {
        throw "⚠ 工具链安装失败。当前环境可能是离线/无网络，无法自动下载 JDK。请在有网络的电脑上把整个 D:\apk-toolchain 文件夹拷贝到本机 D 盘（或执行过一次打包后），再重新点击打包。"
    }
    $jdkHome = Find-Jdk
    if (-not $jdkHome) { throw "JDK 安装后仍不可用，请手动检查 D:\apk-toolchain\jdk 目录" }
}
Info "using JDK: $jdkHome"
$env:JAVA_HOME = $jdkHome
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:PATH = "$jdkHome\bin;$env:PATH"
$gradleHome = Join-Path $ToolchainRoot "gradle-home"
New-Item -ItemType Directory -Force -Path $gradleHome | Out-Null
$env:GRADLE_USER_HOME = $gradleHome

# ---------- 1. 解析输入 ----------
Info "resolving input: $ProjectPath"
$mode = "assets"
$url = ""
$h5Dir = ""
if ($ProjectPath -match '^https?://') {
    $mode = "url"
    $url = $ProjectPath
} elseif (Test-Path -LiteralPath $ProjectPath -PathType Container) {
    $h5Dir = (Resolve-Path -LiteralPath $ProjectPath).Path
} elseif (Test-Path -LiteralPath $ProjectPath -PathType Leaf) {
    if ($ProjectPath -match '\.zip$') {
        $extractDir = Join-Path $env:TEMP "apk-h5-src"
        if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
        Expand-Archive -LiteralPath $ProjectPath -DestinationPath $extractDir -Force
        $idx = Get-ChildItem $extractDir -Recurse -Filter index.html | Select-Object -First 1
        if (-not $idx) { throw "ZIP 中未找到 index.html" }
        $h5Dir = $idx.DirectoryName
    } else {
        throw "输入必须是目录、ZIP 或 URL: $ProjectPath"
    }
} else {
    throw "路径不存在: $ProjectPath"
}

# 前端工程 -> npm build 出 dist
if ($mode -eq "assets") {
    $pkgJson = Join-Path $h5Dir "package.json"
    if (Test-Path $pkgJson) {
        $pkg = Get-Content $pkgJson -Raw | ConvertFrom-Json
        $hasBuild = $pkg.scripts -and $pkg.scripts.build
        if ($hasBuild) {
            Info "detected frontend project (has build script), running npm build..."
            Push-Location $h5Dir
            try {
                if (Test-Path (Join-Path $h5Dir "package-lock.json")) { & npm ci } else { & npm install }
                if ($LASTEXITCODE -ne 0) { throw "npm install failed" }
                & npm run build
                if ($LASTEXITCODE -ne 0) { throw "npm run build failed" }
            } finally { Pop-Location }
            foreach ($d in @("dist", "build")) {
                $cand = Join-Path $h5Dir $d
                if (Test-Path $cand) {
                    $dIdx = Get-ChildItem $cand -Recurse -Filter index.html | Select-Object -First 1
                    if ($dIdx) { $h5Dir = $dIdx.DirectoryName; break }
                }
            }
        }
    }
    $entry = Get-ChildItem $h5Dir -Filter index.html | Select-Object -First 1
    if (-not $entry) { throw "目录中未找到 index.html: $h5Dir" }
}

# 默认应用名
if (-not $AppName) {
    $AppName = if ($mode -eq "url") { "H5App" } else { Split-Path $h5Dir -Leaf }
}
if ($AppName.Length -gt 24) { $AppName = $AppName.Substring(0, 24) }
$appNameXml = $AppName.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;').Replace("'", '&apos;')

if ($PackageName -notmatch '^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$') {
    throw "非法包名: $PackageName （需形如 com.example.app）"
}
if ($VersionName -notmatch '^[0-9][0-9.]*$') { throw "非法版本名: $VersionName" }

# ---------- 2. 生成壳工程 ----------
# AGP 拒绝在含非 ASCII 字符的路径下构建（b.android.com/95744），
# 输出目录含中文等字符时自动改用 ASCII 暂存目录构建，成功后再把 APK 复制回用户指定目录
$workBase = Join-Path $OutDir "work"
$staging = ""
if ($workBase -match '[^\x00-\x7F]') {
    $staging = if (Test-Path "D:\") { "D:\apk-output-staging" } else { Join-Path $env:TEMP "apk-output-staging" }
    $workBase = Join-Path $staging "work"
    Info "OutDir 含非 ASCII 字符，改用 ASCII 暂存目录构建: $staging"
}
New-Item -ItemType Directory -Force -Path $workBase | Out-Null
$buildDir = Join-Path $workBase "H5Shell"
if (Test-Path $buildDir) {
    if ($NoClean) { $buildDir = Join-Path $workBase ("H5Shell-" + [DateTime]::Now.ToString("HHmmss")) }
    else { Remove-Item $buildDir -Recurse -Force }
}
Info "scaffolding project at $buildDir"
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
Copy-Item -Path (Join-Path $template "*") -Destination $buildDir -Recurse -Force

$pkgRel = $PackageName.Replace('.', '\')
$pkgJavaDir = Join-Path $buildDir ("app\src\main\java\" + $pkgRel)
New-Item -ItemType Directory -Force -Path $pkgJavaDir | Out-Null
$srcActivity = Join-Path $buildDir "app\src\main\java\_PKG_\MainActivity.java"
Move-Item $srcActivity (Join-Path $pkgJavaDir "MainActivity.java") -Force
Remove-Item (Join-Path $buildDir "app\src\main\java\_PKG_") -Recurse -Force

# ---------- 3. 注入配置 ----------
$launchUrl = if ($mode -eq "url") { $url } else { "file:///android_asset/index.html" }

function Replace-InFile([string]$path, [hashtable]$map) {
    $c = [System.IO.File]::ReadAllText($path)
    foreach ($k in $map.Keys) { $c = $c.Replace($k, [string]$map[$k]) }
    [System.IO.File]::WriteAllText($path, $c, (New-Object System.Text.UTF8Encoding $false))
}

Replace-InFile (Join-Path $buildDir "app\build.gradle") @{
    "%%APPLICATION_ID%%" = $PackageName
    "%%VERSION_CODE%%"   = $VersionCode
    "%%VERSION_NAME%%"   = $VersionName
}
Replace-InFile (Join-Path $buildDir "app\src\main\res\values\strings.xml") @{
    "%%APP_NAME%%" = $appNameXml
}
Replace-InFile (Join-Path $pkgJavaDir "MainActivity.java") @{
    "package %%PACKAGE%%;" = "package $PackageName;"
    "%%LAUNCH_URL%%"       = $launchUrl
    "%%OPEN_EXTERNAL%%"    = if ($mode -eq "url") { "false" } else { "true" }
}

# ---------- 4. 图标 ----------
$iconOut = Join-Path $buildDir "app\src\main\res"
$pyCmd = if (Get-Command python -ErrorAction SilentlyContinue) { "python" } else { "py" }
if ($Icon) {
    if (-not (Test-Path -LiteralPath $Icon)) { throw "图标文件不存在: $Icon" }
    Info "using custom icon: $Icon"
    & $pyCmd (Join-Path $PSScriptRoot "gen_icon.py") --out $iconOut --custom (Resolve-Path -LiteralPath $Icon).Path
} else {
    $ch = $AppName.Substring(0, 1)
    Info "generating icon (first char: $ch)"
    & $pyCmd (Join-Path $PSScriptRoot "gen_icon.py") --out $iconOut --text $ch
}
if ($LASTEXITCODE -ne 0) { throw "图标生成失败" }

# ---------- 5. 注入 H5 资源 ----------
if ($mode -eq "assets") {
    Info "copying H5 assets into APK..."
    $assetsDir = Join-Path $buildDir "app\src\main\assets"
    New-Item -ItemType Directory -Force -Path $assetsDir | Out-Null
    Copy-Item -Path (Join-Path $h5Dir "*") -Destination $assetsDir -Recurse -Force
    $assetsMB = [Math]::Round((Get-ChildItem $assetsDir -Recurse -File | Measure-Object Length -Sum).Sum / 1MB, 1)
    Info "H5 assets size: $assetsMB MB"
}

# ---------- 6. release keystore ----------
if ($Release) {
    # keystore 持久化在工具链目录：同一把签名可跨版本升级安装（无需卸载重装）
    $ks = Join-Path $ToolchainRoot "release.keystore"
    if (-not (Test-Path $ks)) {
        Info "generating release keystore..."
        # PS5.1 下 keytool 的 stderr 会被 EAP=Stop 当终止错误，临时切 Continue
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        & "$jdkHome\bin\keytool.exe" -genkeypair -v -keystore $ks -alias h5app -keyalg RSA -keysize 2048 -validity 10000 -storepass doubao2026 -keypass doubao2026 -dname "CN=H5App, OU=H5App, O=H5App, L=City, ST=State, C=CN" 2>$null | Out-Null
        $ktExit = $LASTEXITCODE
        $ErrorActionPreference = $prevEap
        if ($ktExit -ne 0) { throw "keystore 生成失败 (exit=$ktExit)" }
    } else {
        Info "reusing release keystore: $ks"
    }
    # build.gradle 从工程根目录读取 release.keystore，复制一份进去
    Copy-Item $ks (Join-Path $buildDir "release.keystore") -Force
}

# ---------- 7. 构建 ----------
$task = if ($Release) { "assembleRelease" } else { "assembleDebug" }
$logFile = Join-Path $OutDir "build_log.txt"
Info "building: gradle $task (log: $logFile)"
Push-Location $buildDir
try {
    # PS5.1 下 $ErrorActionPreference='Stop' 会把 gradle 的 stderr 当终止错误，构建失败时反而看不到日志
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    & $gradle $task --no-daemon --console=plain *>&1 | Tee-Object -FilePath $logFile
    $ErrorActionPreference = $prevEap
    if ($LASTEXITCODE -ne 0) {
        if (Test-Path $logFile) { Get-Content $logFile -Tail 30 | ForEach-Object { Write-Output "LOG> $_" } }
        throw "Gradle 构建失败 (exit=$LASTEXITCODE)，完整日志: $logFile"
    }
} finally { Pop-Location }

$relDir = if ($Release) { "release" } else { "debug" }
$apk = Join-Path $buildDir ("app\build\outputs\apk\" + $relDir + "\app-" + $relDir + ".apk")
if (-not (Test-Path $apk)) { throw "未找到构建产物: $apk" }

# ---------- 8. 验证 ----------
Info "verifying APK..."
$aapt = Get-ChildItem (Join-Path $sdk "build-tools") -Recurse -Filter aapt.exe -ErrorAction SilentlyContinue | Select-Object -First 1
if ($aapt) {
    $badging = & $aapt.FullName dump badging $apk
    foreach ($pat in @("package: name=", "versionName=", "application-label:")) {
        $line = $badging | Select-String $pat | Select-Object -First 1
        if ($line) { Info "badging: $($line.Line.Trim())" }
    }
} else {
    Info "WARN: aapt 未找到，跳过 badging 校验（请重跑 setup_toolchain.ps1）"
}

# ---------- 9. 交付 ----------
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$outName = ($AppName + "-v" + $VersionName + ".apk") -replace '[\\/:*?"<>|]', '_'
$finalApk = Join-Path $OutDir $outName
Copy-Item $apk $finalApk -Force
if ($staging -and -not $NoClean) {
    Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
    Info "staging 目录已清理: $staging"
}
$sizeMB = [Math]::Round((Get-Item $finalApk).Length / 1MB, 2)

Write-Output ""
Write-Output "========== APK 打包完成 =========="
Write-Output "APK      : $finalApk"
# 机器可读输出（UTF-8 + base64）：避免中文路径在控制台代码页下变乱码，前端解析这行拿真实路径与大小
Write-Output ("APKFILE64:" + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($finalApk)))
Write-Output ("APKSIZE:" + (Get-Item $finalApk).Length)
Write-Output "Size     : $sizeMB MB"
Write-Output "Package  : $PackageName"
Write-Output "Version  : $VersionName ($VersionCode)"
Write-Output "AppName  : $AppName"
Write-Output "Mode     : $mode"
if ($mode -eq "url") { Write-Output "URL      : $url" }
Write-Output "BuildDir : $buildDir"
Write-Output "Log      : $logFile"
Write-Output "----------------------------------"
Write-Output "安装方式: 把 APK 拷贝到手机后点击安装（需允许未知来源），或 adb install -r `"$finalApk`""

if ($Install) {
    $adb = Get-Command adb -ErrorAction SilentlyContinue
    if ($adb) {
        $devices = & adb devices
        if ($devices -match "`tdevice$") { & adb install -r $finalApk; Info "adb install finished" }
        else { Info "未检测到在线设备，跳过自动安装" }
    } else { Info "adb 不在 PATH（SDK platform-tools 未装或未加入 PATH），跳过自动安装" }
}
