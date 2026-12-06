param(
    [string]$ToolchainRoot = ""
)

# 默认路径：优先 D 盘，避免占用 C 盘
if (-not $ToolchainRoot) {
    if (Test-Path "D:\") { $ToolchainRoot = "D:\apk-toolchain" } else { $ToolchainRoot = "$env:USERPROFILE\.doubao-apk-toolchain" }
}

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# ---- 版本与下载地址（国内网络适配：github 常不可达，全部走镜像）----
$JdkMirrorList = "https://mirrors.tuna.tsinghua.edu.cn/Adoptium/17/jdk/x64/windows/"
$JdkPinnedName = "OpenJDK17U-jdk_x64_windows_hotspot_17.0.20.1_1.zip"
$CmdlineToolsUrl = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
$GradleUrls = @(
    "https://mirrors.cloud.tencent.com/gradle/gradle-8.5-bin.zip",
    "https://mirrors.huaweicloud.com/gradle/gradle-8.5-bin.zip",
    "https://services.gradle.org/distributions/gradle-8.5-bin.zip"
)
$PlatformVer = "android-34"
$BuildToolsVer = "34.0.0"

New-Item -ItemType Directory -Force -Path $ToolchainRoot | Out-Null
$tmp = Join-Path $ToolchainRoot "downloads"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

# 从清华镜像目录列出最新 JDK17 文件名；失败回退固定版本
function Resolve-JdkUrl {
    try {
        $html = (& curl.exe -s --max-time 25 $JdkMirrorList 2>$null) -join "`n"
        $name = $null
        foreach ($line in ($html -split "`n")) {
            if ($line -match 'OpenJDK17U-jdk_x64_windows_hotspot_[0-9._]+\.zip') { $name = $matches[0] }
        }
        if ($name) { return $JdkMirrorList + $name }
    } catch { }
    return $JdkMirrorList + $JdkPinnedName
}

function Download([string[]]$urls, [string]$dest) {
    if ((Test-Path $dest) -and ((Get-Item $dest).Length -gt 0)) { Write-Output "cached : $dest"; return }
    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    $lastErr = "no source tried"
    foreach ($u in $urls) {
        Write-Output "download: $u"
        if ($curl) {
            & curl.exe -L --fail --retry 2 -sS -o $dest $u 2>$null
            if ($LASTEXITCODE -eq 0) { break }
            $lastErr = "curl exit=$LASTEXITCODE"
        } else {
            try { Invoke-WebRequest -Uri $u -OutFile $dest -TimeoutSec 900; break }
            catch { $lastErr = $_.Exception.Message }
        }
        if (Test-Path $dest) { Remove-Item $dest -Force }
    }
    if (-not (Test-Path $dest) -or (Get-Item $dest).Length -eq 0) {
        throw "⚠ 工具链下载失败（$lastErr）。当前环境可能是离线/无网络，无法自动下载。请在有网络的电脑上把整个 D:\apk-toolchain 文件夹拷贝到本机 D 盘后，再重新点击打包。"
    }
}

function InstallFromZip([string]$zip, [string]$destDir, [string]$marker, [string]$label) {
    # destDir 不存在则解压并按实际情况摆放：zip 内有单层总目录(含 marker)则整体移动，否则把内容平铺
    if (Test-Path $marker) { Write-Output "$label ready: $destDir"; return }
    if (-not (Test-Path $zip)) { throw "缺少压缩包: $zip" }
    $ex = "$zip.extract"
    if (Test-Path $ex) { Remove-Item $ex -Recurse -Force }
    Write-Output "extract : $zip"
    Expand-Archive -Path $zip -DestinationPath $ex -Force
    $inner = Get-ChildItem $ex -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($inner -and (Test-Path (Join-Path $inner.FullName $marker.Replace($destDir, '').TrimStart('\')))) {
        $parent = Split-Path $destDir -Parent
        if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
        Move-Item $inner.FullName $destDir -Force
    } else {
        New-Item -ItemType Directory -Force -Path $destDir | Out-Null
        Get-ChildItem $ex -Force | Move-Item -Destination $destDir -Force
    }
    if (-not (Test-Path $marker)) { throw "$label 安装失败：未找到 $marker" }
    Write-Output "$label ready: $destDir"
}

# ---- JDK 17 ----
$jdkZip = Join-Path $tmp "jdk17.zip"
$jdkUrl = Resolve-JdkUrl
Download -urls @($jdkUrl) -dest $jdkZip
$jdkDir = Join-Path $ToolchainRoot "jdk"
InstallFromZip -zip $jdkZip -destDir $jdkDir -marker "$jdkDir\bin\java.exe" -label "JDK"

# ---- Android cmdline-tools ----
$ctZip = Join-Path $tmp "cmdline-tools.zip"
Download -urls @($CmdlineToolsUrl) -dest $ctZip
$ctDir = Join-Path $ToolchainRoot "cmdline-tools\latest"
InstallFromZip -zip $ctZip -destDir $ctDir -marker "$ctDir\bin\sdkmanager.bat" -label "cmdline-tools"

# ---- SDK 组件（platform-tools / platform / build-tools）----
$sdk = Join-Path $ToolchainRoot "sdk"
New-Item -ItemType Directory -Force -Path $sdk | Out-Null
$env:JAVA_HOME = $jdkDir
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
$env:PATH = "$jdkDir\bin;$env:PATH"
$sm = Join-Path $ctDir "bin\sdkmanager.bat"

Write-Output "accepting SDK licenses..."
("y`n" * 30) | & $sm "--sdk_root=$sdk" --licenses 2>$null
Write-Output "installing SDK packages (platform-tools, platforms;$PlatformVer, build-tools;$BuildToolsVer)..."
& $sm "--sdk_root=$sdk" "platform-tools" "platforms;$PlatformVer" "build-tools;$BuildToolsVer" 2>$null
if ($LASTEXITCODE -ne 0) { throw "sdkmanager 安装失败 (exit=$LASTEXITCODE)，重试前可删除 $sdk" }

# ---- Gradle ----
$gZip = Join-Path $tmp "gradle.zip"
Download -urls $GradleUrls -dest $gZip
$gDir = Join-Path $ToolchainRoot "gradle"
InstallFromZip -zip $gZip -destDir $gDir -marker "$gDir\bin\gradle.bat" -label "Gradle"

Write-Output "TOOLCHAIN_READY: $ToolchainRoot"
Write-Output "JDK    : $jdkDir"
Write-Output "SDK    : $sdk"
Write-Output "Gradle : $gDir"
