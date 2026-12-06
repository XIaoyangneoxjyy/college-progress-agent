#Requires -Version 5.1
<#
.SYNOPSIS
    强制卸载指定程序：列出已安装程序 -> 匹配目标 -> 停止进程 -> 静默卸载 -> 校验残留 -> 删除残留目录与文件（回收站）-> 备份并清除注册表项 -> 生成报告。

.DESCRIPTION
    - 安全默认：执行任何变更前必须 -Confirm；删除注册表项前自动 reg export 备份；目录删除默认进回收站。
    - 黑名单（Windows 组件/杀软/驱动/运行库等）一律拒绝卸载。
    - 只处理用户明确指定的程序（-AppName）。

.PARAMETER List
    列出已安装程序（可配合 -AppName 筛选），不执行任何变更。

.PARAMETER AppName
    目标程序名称关键字（包含匹配，不区分大小写）。

.PARAMETER Confirm
    执行卸载/清理的确认开关。缺省时只展示计划，退出码 2。

.PARAMETER Force
    强制模式：标准卸载后仍有残留（注册表项/安装目录）时，停止相关进程并删除残留目录（回收站），备份并清除该程序注册表键。

.PARAMETER CleanUserData
    同时删除 %LOCALAPPDATA%/%APPDATA% 下与程序名匹配的用户数据目录（回收站）。默认不删用户数据。

.PARAMETER NoBackup
    跳过注册表备份（仅当用户明确要求）。

.PARAMETER ReportDir
    日志输出目录（默认：我的文档\卸载日志）。

.PARAMETER Json
    以 JSON 输出报告。

.PARAMETER SelfTest
    自检黑名单/保护规则后退出。

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall_app.ps1 -List
    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall_app.ps1 -AppName "QQ" -List
    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall_app.ps1 -AppName "XX软件" -Confirm
    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall_app.ps1 -AppName "XX软件" -Confirm -Force
    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall_app.ps1 -AppName "XX软件" -Confirm -Force -CleanUserData
#>

[CmdletBinding()]
param(
    [switch]$List,
    [string]$AppName = "",
    [switch]$Confirm,
    [switch]$Force,
    [switch]$CleanUserData,
    [switch]$NoBackup,
    [string]$ReportDir = "",
    [switch]$Json,
    [switch]$SelfTest
)

$ErrorActionPreference = 'Continue'
Set-StrictMode -Version 2.0

# ---------------------------------------------------------------------------
# 安全规则常量
# ---------------------------------------------------------------------------

# 黑名单关键词：匹配到就拒绝卸载（系统组件/安全软件/驱动/运行库/更新组件）
$script:Blacklist = @(
    'windows', 'windows defender', 'microsoft defender', 'security essentials',
    'visual c++', 'microsoft visual', '.net framework', '.net runtime', 'directx',
    'microsoft edge webview', 'microsoft edge update', 'microsoft update',
    'driver', 'intel', 'nvidia', 'amd', 'realtek', 'killer',
    '杀毒', '安全卫士', '电脑管家', '驱动', '显卡驱动'
)

# 黑名单路径片段：即使程序名不在黑名单，路径含这些片段也不删除
$script:ProtectedPathFragments = @(
    '\windows\', '\programdata\microsoft\windows',
    '\system32\', '\syswow64\', '\winsxs\', '\windows\installer\',
    '\microsoft\edge\', '\windows defender', 'microsoft security'
)

function Test-Blacklist([string]$Name) {
    $n = $Name.ToLower()
    foreach ($b in $script:Blacklist) {
        if ($n.Contains($b)) { return $b }
    }
    return $null
}

function Test-ProtectedPath([string]$Path) {
    $p = $Path.ToLower()
    foreach ($f in $script:ProtectedPathFragments) {
        if ($p.Contains($f)) { return $f }
    }
    return $null
}

# 安全读取对象属性（属性不存在时返回 $null，避免 StrictMode 报错）
function Get-Prop($obj, [string]$name) {
    $p = $obj.PSObject.Properties[$name]
    if ($null -ne $p) { return $p.Value }
    return $null
}

# ---------------------------------------------------------------------------
# 已安装程序枚举（HKLM 64/32 + HKCU 三个 Uninstall 键）
# ---------------------------------------------------------------------------

function Get-InstalledApps {
    $keys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $apps = @()
    foreach ($k in $keys) {
        Get-ItemProperty -Path $k -ErrorAction SilentlyContinue |
            Where-Object { Get-Prop $_ 'DisplayName' } |
            ForEach-Object {
                $item = Get-Item -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
                $apps += [pscustomobject]@{
                    Name                = Get-Prop $_ 'DisplayName'
                    Version             = Get-Prop $_ 'DisplayVersion'
                    Publisher           = Get-Prop $_ 'Publisher'
                    UninstallString     = Get-Prop $_ 'UninstallString'
                    QuietUninstallString = Get-Prop $_ 'QuietUninstallString'
                    InstallLocation     = Get-Prop $_ 'InstallLocation'
                    RegKey              = $_.PSPath
                    RegName             = if ($item) { $item.PSChildName } else { '' }
                }
            }
    }
    # 按名称去重（保留第一个）
    return ($apps | Sort-Object Name | Group-Object Name | ForEach-Object { $_.Group[0] })
}

# ---------------------------------------------------------------------------
# 卸载执行
# ---------------------------------------------------------------------------

function Invoke-SilentUninstall([object]$App) {
    $cmd = ''
    $args = @()
    $script:uninstallNote = ''

    # 1) 优先 QuietUninstallString
    if ($App.QuietUninstallString) {
        $cmd, $args = Split-Command $App.QuietUninstallString
        $script:uninstallNote = "使用 QuietUninstallString: $($App.QuietUninstallString)"
    }
    # 2) UninstallString
    elseif ($App.UninstallString) {
        $cmd, $args = Split-Command $App.UninstallString
        # MSI 走 msiexec /x
        if ($cmd -match '(?i)msiexec') {
            $msiMatch = [regex]::Match($App.UninstallString, '\{[0-9A-Fa-f\-]+\}')
            if ($msiMatch.Success) {
                $cmd = 'msiexec.exe'
                $args = @('/x', $msiMatch.Value, '/qn', '/norestart')
                $script:uninstallNote = "MSI 卸载: msiexec /x $($msiMatch.Value) /qn"
            } else {
                $script:uninstallNote = "MSI 卸载串无法识别 GUID，尝试原样执行"
            }
        } else {
            # 追加常见静默参数
            $silentFlags = @('/S', '/SILENT', '/VERYSILENT', '/Q', '/quiet', '/qn')
            $hasSilent = $false
            foreach ($f in $silentFlags) {
                if (($args -join ' ').ToLower().Contains($f.ToLower())) { $hasSilent = $true; break }
            }
            if (-not $hasSilent) {
                $args += '/S'
            }
            $script:uninstallNote = "静默卸载: $cmd $($args -join ' ')"
        }
    }
    # 3) 无卸载串 → 返回 $false，走强制清理
    else {
        return $false
    }

    try {
        $p = Start-Process -FilePath $cmd -ArgumentList $args -PassThru -WindowStyle Hidden -ErrorAction Stop
        if (-not $p.WaitForExit(180000)) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue } catch {}
            $script:uninstallNote += '（卸载超时，已强制结束）'
            return $false
        }
        return $true
    } catch {
        $script:uninstallNote += "（启动卸载失败: $($_.Exception.Message)）"
        return $false
    }
}

function Split-Command([string]$CmdLine) {
    # 简单解析：处理首段带引号的可执行文件
    $c = $CmdLine.Trim()
    if ($c.StartsWith('"')) {
        $end = $c.IndexOf('"', 1)
        $exe = $c.Substring(1, $end - 1)
        $rest = $c.Substring($end + 1).Trim()
        $argArr = @()
        if ($rest) { $argArr = $rest -split '\s+' }
        return @($exe, $argArr)
    }
    $parts = $c -split '\s+', 2
    if ($parts.Count -eq 2) { return @($parts[0], ($parts[1] -split '\s+')) }
    return @($parts[0], @())
}

# ---------------------------------------------------------------------------
# 进程停止（按程序名/安装路径匹配）
# ---------------------------------------------------------------------------

function Stop-AppProcesses([string]$AppName, [string]$InstallLocation) {
    $stopped = @()
    $procs = Get-Process -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        $kill = $false
        try {
            $pn = $p.ProcessName
            if ($pn -and $pn.ToLower().Contains($AppName.ToLower().Replace(' ', '').ToLower()) -and $pn.Length -gt 2) { $kill = $true }
            if (-not $kill -and $p.Path -and $InstallLocation) {
                if ($p.Path.ToLower().StartsWith($InstallLocation.ToLower())) { $kill = $true }
            }
        } catch { $kill = $false }
        if ($kill) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction Stop; $stopped += $p.ProcessName } catch {}
        }
    }
    return ($stopped | Select-Object -Unique)
}

# ---------------------------------------------------------------------------
# 安全删除（目录/文件，默认回收站）
# ---------------------------------------------------------------------------

function Remove-Safe([string]$Path, [bool]$Recycle) {
    $result = [pscustomobject]@{ Path = $Path; Status = 'Skipped'; Detail = '路径不存在' }
    if (-not (Test-Path -LiteralPath $Path)) { return $result }
    $prot = Test-ProtectedPath $Path
    if ($prot) {
        $result.Status = 'Protected'
        $result.Detail = "受保护路径片段: $prot"
        return $result
    }
    try {
        Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue | Out-Null
        $item = Get-Item -LiteralPath $Path -Force
        if ($item.PSIsContainer) {
            if ($Recycle) {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
            } else {
                Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
            }
        } else {
            if ($Recycle) {
                [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
            } else {
                Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
            }
        }
        $result.Status = 'Deleted'
        $result.Detail = '进入回收站' -f @($Recycle)
        if (-not $Recycle) { $result.Detail = '永久删除' }
    } catch {
        $result.Status = 'Locked'
        $result.Detail = $_.Exception.Message
    }
    return $result
}

# ---------------------------------------------------------------------------
# 注册表备份 + 删除
# ---------------------------------------------------------------------------

function Remove-RegistryKey([string]$PSPath, [string]$BackupDir) {
    $result = [pscustomobject]@{ Key = $PSPath; Status = 'Skipped'; Backup = ''; Detail = '' }
    if (-not (Test-Path -LiteralPath $PSPath)) { return $result }
    # 转换为 reg.exe 路径
    $regPath = $PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_LOCAL_MACHINE', 'HKLM' `
                          -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_CURRENT_USER', 'HKCU' `
                          -replace '^Microsoft\.PowerShell\.Core\\Registry::HKEY_USERS', 'HKU'
    $safeName = ($regPath -replace '[\\/:*?"<>|]', '_')
    $backupFile = Join-Path $BackupDir ("reg_{0}.reg" -f $safeName)
    try {
        if (-not $NoBackup) {
            & reg.exe export $regPath $backupFile /y 2>$null | Out-Null
            if (Test-Path -LiteralPath $backupFile) { $result.Backup = $backupFile }
        }
        Remove-Item -LiteralPath $PSPath -Recurse -Force -ErrorAction Stop
        $result.Status = 'Deleted'
    } catch {
        $result.Status = 'Locked'
        $result.Detail = $_.Exception.Message
    }
    return $result
}

# ---------------------------------------------------------------------------
# 自检
# ---------------------------------------------------------------------------

if ($SelfTest) {
    $pass = 0; $fail = 0
    function Assert-Check([object]$Cond, [string]$Name) {
        if ($Cond) { Write-Host "  [PASS] $Name"; $script:pass++ } else { Write-Host "  [FAIL] $Name"; $script:fail++ }
    }
    Write-Host "===== 黑名单 / 保护规则自检 ====="
    Assert-Check (Test-Blacklist 'Microsoft Windows 10') 'Windows 必须拒绝'
    Assert-Check (Test-Blacklist 'Windows Defender') 'Defender 必须拒绝'
    Assert-Check (Test-Blacklist 'Visual C++ 2015 Redistributable') 'VC 运行库必须拒绝'
    Assert-Check (Test-Blacklist '杀毒软件') '杀毒必须拒绝'
    Assert-Check (Test-Blacklist 'NVIDIA 显卡驱动') '显卡驱动必须拒绝'
    Assert-Check (-not (Test-Blacklist 'QQ')) 'QQ 可卸载'
    Assert-Check (-not (Test-Blacklist '网易云音乐')) '网易云可卸载'
    Assert-Check (Test-ProtectedPath 'C:\Windows\System32\a.dll') 'System32 必须保护'
    Assert-Check (Test-ProtectedPath 'C:\Program Files\Windows Defender\x.exe') 'Defender 路径必须保护'
    Assert-Check (-not (Test-ProtectedPath 'D:\软件目录\XXApp\app.exe')) '普通程序路径可删'
    Write-Host ""
    Write-Host "自检结果：$pass 通过，$fail 失败"
    if ($fail -gt 0) { exit 1 }
    exit 0
}

# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------

Write-Host "===== 强制卸载助手 ====="
Write-Host "时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "主机：$env:COMPUTERNAME / 用户：$env:USERNAME"
Write-Host ""

# 1) 列出 / 匹配
$apps = Get-InstalledApps
if ($AppName) {
    $matches = @($apps | Where-Object { $_.Name -like "*$AppName*" })
    Write-Host "--- 匹配 '$AppName' 的程序 ---"
    if ($matches.Count -eq 0) {
        Write-Host "未找到匹配程序。可先运行 -List 查看全部已安装程序。"
        if ($List) { exit 0 }
        exit 3
    }
    foreach ($m in $matches) {
        Write-Host ("  * {0}  v{1}  [{2}]" -f $m.Name, $m.Version, $m.Publisher)
        Write-Host ("      卸载串: {0}" -f $m.UninstallString)
        Write-Host ("      安装位置: {0}" -f $m.InstallLocation)
        Write-Host ("      注册表: {0}" -f $m.RegKey)
    }
    if ($List) { exit 0 }

    # 黑名单拦截
    $blocked = @()
    foreach ($m in $matches) {
        $b = Test-Blacklist $m.Name
        if ($b) { $blocked += ("{0}（命中黑名单: {1}）" -f $m.Name, $b) }
    }
    if ($blocked.Count -gt 0) {
        Write-Host ""
        Write-Host "安全拦截：以下程序属系统组件/安全软件/驱动/运行库，拒绝卸载："
        foreach ($x in $blocked) { Write-Host "  - $x" }
        exit 4
    }

    # 无确认 → 只展示计划
    if (-not $Confirm) {
        Write-Host ""
        Write-Host "安全提示：未提供 -Confirm，本次仅展示计划，未执行任何变更。"
        Write-Host "确认执行请追加 -Confirm；需要清理残留+注册表请追加 -Force。"
        exit 2
    }
} else {
    Write-Host "--- 已安装程序（共 $($apps.Count) 个，前 100 个） ---"
    $apps | Select-Object -First 100 | ForEach-Object {
        Write-Host ("  {0}  v{1}  [{2}]" -f $_.Name, $_.Version, $_.Publisher)
    }
    if ($apps.Count -gt 100) { Write-Host "  ... 其余 $($apps.Count - 100) 个未列出" }
    Write-Host ""
    Write-Host "用法：-AppName \"程序名\" 指定目标；-Confirm 确认执行；-Force 强制清残留。"
    exit 0
}

# 2) 执行卸载
$results = New-Object System.Collections.Generic.List[object]
foreach ($app in $matches) {
    Write-Host ""
    Write-Host "===== 处理：$($app.Name) ====="
    $note = ''

    # 2.1 停止相关进程
    $stopped = Stop-AppProcesses -AppName $app.Name -InstallLocation $app.InstallLocation
    if ($stopped.Count -gt 0) {
        Write-Host "已停止进程：$($stopped -join ', ')"
        $note += "停止进程: $($stopped -join ', '); "
    }

    # 2.2 静默卸载
    $uninstalled = Invoke-SilentUninstall $app
    Write-Host ($script:uninstallNote)
    $note += $script:uninstallNote + '; '
    Start-Sleep -Seconds 2

    # 2.3 校验
    $regStill = Test-Path -LiteralPath $app.RegKey
    $dirStill = $false
    if ($app.InstallLocation -and (Test-Path -LiteralPath $app.InstallLocation)) { $dirStill = $true }

    if ($regStill -or $dirStill) {
        if ($Force) {
            Write-Host "检测到残留（注册表=$regStill 目录=$dirStill），进入强制清理..."
            # 再次停进程
            $stopped2 = Stop-AppProcesses -AppName $app.Name -InstallLocation $app.InstallLocation
            if ($stopped2.Count -gt 0) { Write-Host "再次停止进程：$($stopped2 -join ', ')"; $note += "再次停止: $($stopped2 -join ', '); " }
            Start-Sleep -Seconds 1

            # 删除安装目录（回收站）
            if ($app.InstallLocation -and (Test-Path -LiteralPath $app.InstallLocation)) {
                $prot = Test-ProtectedPath $app.InstallLocation
                if ($prot) {
                    Write-Host "安装位置含受保护路径片段（$prot），跳过目录删除。"
                    $note += "安装目录受保护，跳过; "
                } else {
                    $r = Remove-Safe $app.InstallLocation $true
                    Write-Host ("删除安装目录：{0}（{1}）" -f $r.Status, $r.Detail)
                    $results.Add([pscustomobject]@{ Type='目录'; Path=$app.InstallLocation; Status=$r.Status; Detail=$r.Detail })
                }
            }

            # 删除用户数据目录（可选）
            if ($CleanUserData) {
                $nameKey = ($app.Name -replace '[\\/:*?"<>|]', '')
                foreach ($base in @($env:LOCALAPPDATA, $env:APPDATA, "$env:USERPROFILE\Documents")) {
                    if (-not $base) { continue }
                    $cand = Join-Path $base $nameKey
                    if (Test-Path -LiteralPath $cand) {
                        $r = Remove-Safe $cand $true
                        Write-Host ("删除用户数据：{0}（{1}）" -f $r.Status, $r.Detail)
                        $results.Add([pscustomobject]@{ Type='用户数据'; Path=$cand; Status=$r.Status; Detail=$r.Detail })
                    }
                }
            }

            # 备份并删除注册表项
            if (-not $ReportDir) { $ReportDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) '卸载日志' }
            if (-not (Test-Path -LiteralPath $ReportDir)) { New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null }
            $r = Remove-RegistryKey -PSPath $app.RegKey -BackupDir $ReportDir
            Write-Host ("清除注册表项：{0}（备份: {1}）" -f $r.Status, $r.Backup)
            $results.Add([pscustomobject]@{ Type='注册表'; Path=$app.RegKey; Status=$r.Status; Detail=$r.Backup })
        } else {
            Write-Host "卸载后仍有残留（注册表=$regStill 目录=$dirStill）。"
            Write-Host "如需强制清理残留目录与注册表，请追加 -Force 再次执行。"
            $note += "残留未清（未启用 -Force）; "
        }
    } else {
        Write-Host "卸载成功，未发现残留。"
        $note += "卸载成功，无残留; "
    }
    $results.Add([pscustomobject]@{ Type='卸载'; Path=$app.Name; Status='Uninstalled'; Detail=$note })
}

# 3) 报告
$reportDir = $ReportDir
if (-not $reportDir) { $reportDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) '卸载日志' }
if (-not (Test-Path -LiteralPath $reportDir)) { New-Item -ItemType Directory -Force -Path $reportDir | Out-Null }
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$csvPath = Join-Path $reportDir "UninstallDetail_$stamp.csv"
$txtPath = Join-Path $reportDir "UninstallReport_$stamp.txt"
$results | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('===== 强制卸载报告 =====')
[void]$sb.AppendLine("时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
[void]$sb.AppendLine("目标：$AppName")
[void]$sb.AppendLine('')
foreach ($r in $results) {
    [void]$sb.AppendLine(("{0}  [{1}]  {2}  {3}" -f $r.Status, $r.Type, $r.Path, $r.Detail))
}
[void]$sb.AppendLine('')
[void]$sb.AppendLine("明细 CSV: $csvPath")
[System.IO.File]::WriteAllText($txtPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding $true))

Write-Host ""
Write-Host "报告：$txtPath"
Write-Host "明细：$csvPath"
Write-Host ""
Write-Host "===== 完成 ====="
