param(
    [string]$ToolchainRoot = ""
)

# 默认路径：优先 D 盘，避免占用 C 盘
if (-not $ToolchainRoot) {
    if (Test-Path "D:\") { $ToolchainRoot = "D:\apk-toolchain" } else { $ToolchainRoot = "$env:USERPROFILE\.doubao-apk-toolchain" }
}

$ErrorActionPreference = 'SilentlyContinue'

function Test-Jdk([string]$root) {
    $candidates = @()
    if (Test-Path "$root\jdk\bin\java.exe") { $candidates += "$root\jdk" }
    if ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\java.exe")) { $candidates += $env:JAVA_HOME }
    foreach ($adoptiumRoot in @("C:\Program Files\Eclipse Adoptium", "C:\Program Files\Java", "D:\Program Files\Eclipse Adoptium")) {
        if (Test-Path $adoptiumRoot) {
            $dirs = Get-ChildItem $adoptiumRoot -Directory -ErrorAction SilentlyContinue
            foreach ($d in $dirs) { $candidates += $d.FullName }
        }
    }
    $asJbr = "C:\Program Files\Android\Android Studio\jbr"
    if (Test-Path "$asJbr\bin\java.exe") { $candidates += $asJbr }
    $nested = Get-ChildItem $root -Directory -Filter "jdk-*" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($nested) { $candidates += $nested.FullName }
    foreach ($c in $candidates) {
        # 必须同时有 java.exe 与 javac.exe 才算 JDK（只装 JRE 的 JAVA_HOME 不算，Gradle 需要 javac）
        if ($c -and (Test-Path "$c\bin\java.exe") -and (Test-Path "$c\bin\javac.exe")) {
            $ver = ""
            $rel = Join-Path $c "release"
            if (Test-Path $rel) { $ver = ((Get-Content $rel | Select-String '^JAVA_VERSION=') -split '"')[1] }
            return @{ Present = $true; Path = $c; Version = $ver }
        }
    }
    return @{ Present = $false }
}

# Android SDK：结构支持 'platform-tools\adb.exe' + 'build-tools\<ver>\aapt.exe' + 'platforms\android-*'
# 除工具链自带 sdk 外，还探测本机全局安装（Android Studio / 独立 SDK），换电脑才有戏
function Test-Sdk([string]$root) {
    $candidates = @("$root\sdk")
    if ($env:ANDROID_HOME) { $candidates += $env:ANDROID_HOME }
    if ($env:ANDROID_SDK_ROOT) { $candidates += $env:ANDROID_SDK_ROOT }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA "Android\Sdk") }
    $candidates += "C:\Android\Sdk", "D:\Android\Sdk", "C:\Program Files (x86)\Android\android-sdk"
    foreach ($c in $candidates) {
        if (-not $c) { continue }
        if (-not (Test-Path "$c\platform-tools\adb.exe")) { continue }
        $aapt = Get-ChildItem (Join-Path $c "build-tools") -Recurse -Filter "aapt.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        $plat = Get-ChildItem (Join-Path $c "platforms") -Directory -Filter "android-*" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($aapt -and $plat) { return @{ Present = $true; Path = $c } }
    }
    return @{ Present = $false; Path = "$root\sdk" }
}

function Test-Gradle([string]$root) {
    $candidates = @()
    $candidates += "$root\gradle\bin\gradle.bat"
    if ($env:GRADLE_HOME) { $candidates += (Join-Path $env:GRADLE_HOME "bin\gradle.bat") }
    # Android Studio 自带 Gradle（离线电脑装了 AS 就能用）
    $asGradle = Get-ChildItem "C:\Program Files\Android\Android Studio\gradle" -Directory -Filter "gradle-*" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($asGradle) { $candidates += (Join-Path $asGradle.FullName "bin\gradle.bat") }
    foreach ($g in $candidates) {
        if ($g -and (Test-Path $g)) { return @{ Present = $true; Path = $g } }
    }
    $sys = Get-Command gradle -ErrorAction SilentlyContinue
    if ($sys) { return @{ Present = $true; Path = $sys.Source } }
    return @{ Present = $false }
}

$jdk = Test-Jdk $ToolchainRoot
$sdk = Test-Sdk $ToolchainRoot
$gradle = Test-Gradle $ToolchainRoot

Write-Output "ToolchainRoot : $ToolchainRoot"
Write-Output "JDK    : $(if ($jdk.Present) { "OK  $($jdk.Path)  [$($jdk.Version)]" } else { 'MISSING' })"
Write-Output "SDK    : $(if ($sdk.Present) { "OK  $($sdk.Path)" } else { 'MISSING' })"
Write-Output "Gradle : $(if ($gradle.Present) { "OK  $($gradle.Path)" } else { 'MISSING' })"
if ($jdk.Present) { Write-Output "JDK_PATH: $($jdk.Path)" }
if ($sdk.Present) { Write-Output "SDK_PATH: $($sdk.Path)" }
if ($gradle.Present) { Write-Output "GRADLE_PATH: $($gradle.Path)" }

$missing = @()
if (-not $jdk.Present) { $missing += 'JDK' }
if (-not $sdk.Present) { $missing += 'Android SDK' }
if (-not $gradle.Present) { $missing += 'Gradle' }

if ($missing.Count -gt 0) {
    Write-Output "MISSING_ITEMS: $($missing -join ',')"
    exit 1
} else {
    Write-Output "ALL_PRESENT"
    exit 0
}
