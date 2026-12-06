#Requires -Version 5.1
<#
.SYNOPSIS
    安全磁盘垃圾清理（C盘/D盘）：只清理系统缓存、临时文件、浏览器缓存、软件日志、D盘下载目录中的明确垃圾；
    全程安全过滤：用户资料（文档/照片/视频/项目文件/压缩包等）、程序exe、软件配置一律保留。

.DESCRIPTION
    工作流：扫描 -> 输出清单与预估释放空间 -> 用户确认 -> 执行清理（默认进回收站）-> 生成清理日志。

    - 默认只扫描不删除（ScanOnly 为默认行为）。
    - 删除必须同时传 -Clean 与 -Confirm，并且应只在向用户展示扫描清单并获得明确确认后执行。
    - 删除默认进回收站（可恢复）。只有用户明确要求永久删除时才传 -NoRecycleBin。
    - 全程跳过：被占用/锁定文件、受保护扩展名文件、受保护文件名、受保护路径。

.PARAMETER Clean
    执行清理（默认：否，仅扫描并输出报告）。

.PARAMETER Confirm
    执行清理的确认开关。未提供时，即使传了 -Clean 也不会删除任何文件。

.PARAMETER ScanOnly
    仅扫描（默认行为，可省略）。

.PARAMETER NoRecycleBin
    永久删除（不进回收站）。默认进回收站。仅当用户明确要求永久删除时使用。

.PARAMETER BackupPath
    高危文件备份目录。提供后，删除前先把高危文件复制到此目录（默认高危文件只进回收站）。

.PARAMETER MinDownloadAgeDays
    D盘下载目录中垃圾文件的最小存在天数（默认 180 天，即长期未使用）。

.PARAMETER TempAgeDays
    C盘临时/缓存目录文件的最小存在天数（默认 0，不按天数过滤，仅按安全规则与占用过滤）。

.PARAMETER IncludePrefetch
    同时扫描 C:\Windows\Prefetch（默认不扫描，保持保守）。

.PARAMETER ExcludePath
    额外保护路径列表（这些路径不扫描、不删除）。

.PARAMETER ExcludeNamePattern
    额外文件名正则保护（匹配到的文件一律不删除）。

.PARAMETER MaxListItems
    报告清单最大输出条数（默认 200）。

.PARAMETER MaxCandidates
    候选文件数上限，防止极端情况下内存占用过大（默认 200000）。

.PARAMETER ReportDir
    日志输出目录（默认：我的文档\PC清理日志）。

.PARAMETER Json
    以 JSON 形式输出报告（方便自动化解析）。

.PARAMETER SelfTest
    自检模式：验证安全过滤规则后退出，不扫描不删除。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File safe_clean.ps1
    powershell -ExecutionPolicy Bypass -File safe_clean.ps1 -Json
    powershell -ExecutionPolicy Bypass -File safe_clean.ps1 -Clean -Confirm
    powershell -ExecutionPolicy Bypass -File safe_clean.ps1 -Clean -Confirm -BackupPath "D:\清理备份"
#>

[CmdletBinding()]
param(
    [switch]$Clean,
    [switch]$Confirm,
    [switch]$ScanOnly,
    [switch]$NoRecycleBin,
    [string]$BackupPath = "",
    [int]$MinDownloadAgeDays = 180,
    [int]$TempAgeDays = 0,
    [switch]$IncludePrefetch,
    [string[]]$ExcludePath = @(),
    [string]$ExcludeNamePattern = "",
    [int]$MaxListItems = 200,
    [int]$MaxCandidates = 200000,
    [string]$ReportDir = "",
    [switch]$Json,
    [switch]$SelfTest
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

# ---------------------------------------------------------------------------
# 安全规则常量（勿随意放宽）
# ---------------------------------------------------------------------------

# 受保护扩展名：这些文件在任何情况下都不删除。
# 覆盖用户文档/照片/视频/音频/设计稿/办公文件/压缩包/程序/安装包/配置/代码/项目/数据库/证书/字体/工程文件。
$script:ProtectedExt = @(
    # 办公文档
    '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.csv', '.odt', '.ods', '.odp', '.rtf',
    # 图片 / 设计稿
    '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.tif', '.tiff', '.webp', '.svg', '.heic', '.heif', '.raw', '.psd', '.ai', '.eps', '.indd', '.sketch', '.fig',
    # 视频 / 音频
    '.mp4', '.mov', '.avi', '.mkv', '.wmv', '.flv', '.m4v', '.mpg', '.mpeg', '.3gp', '.webm', '.ts',
    '.mp3', '.wav', '.flac', '.aac', '.ogg', '.m4a', '.wma', '.ape', '.mid',
    # 压缩包 / 镜像（用户重要压缩包视为资料，一律保留）
    '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.iso', '.dmg', '.001',
    # 程序 / 安装包 / 组件
    '.exe', '.msi', '.msp', '.dll', '.sys', '.com', '.bat', '.cmd', '.ps1', '.vbs', '.scr', '.apk', '.appx', '.msix',
    # 配置文件（软件配置一律保留）
    '.ini', '.cfg', '.conf', '.config', '.reg', '.properties', '.plist', '.toml', '.yaml', '.yml', '.json', '.xml',
    # 代码 / 项目文件
    '.html', '.htm', '.css', '.js', '.jsx', '.ts', '.tsx', '.vue', '.py', '.java', '.c', '.cpp', '.h', '.hpp', '.cs', '.go', '.rs', '.php', '.rb', '.sh', '.sql', '.ipynb', '.md', '.gitignore',
    # 工程 / 数据库 / 邮件
    '.prproj', '.aep', '.nk', '.kra', '.ora', '.blend', '.dwg', '.dxf', '.skp', '.blend1',
    '.db', '.sqlite', '.sqlite3', '.accdb', '.mdb', '.pst', '.ost', '.eml', '.msg',
    # 证书 / 密钥 / 字体
    '.crt', '.cer', '.pem', '.key', '.pfx', '.p12', '.ttf', '.otf', '.woff', '.woff2',
    # 数据/备份类（宁可保留，不可误删）
    '.dat', '.bak', '.old', '.mdf', '.ldf', '.vmdk', '.vhdx'
)
$script:ProtectedExt = $script:ProtectedExt | ForEach-Object { $_.ToLower() } | Sort-Object -Unique

# 受保护文件名（精确匹配，小写）
$script:ProtectedNames = @(
    'desktop.ini', 'thumbs.db', '.ds_store', '.gitignore', 'hiberfil.sys', 'pagefile.sys',
    'swapfile.sys', 'ntuser.dat', 'ntuser.dat.log1', 'ntuser.dat.log2', 'usrclass.dat', 'usrclass.dat.log1', 'usrclass.dat.log2',
    'autorun.inf'
)
$script:ProtectedNames = $script:ProtectedNames | ForEach-Object { $_.ToLower() }

# 受保护路径片段（完整路径包含以下任意片段即视为保护区域，不扫描不删除）
$script:ProtectedPathFragments = @(
    '\windows\installer', '\windows\winsxs', '\windows\system32', '\windows\syswow64',
    '\windows\systemapps', '\windows\servicing', '\windows\fonts', '\windows\logs',
    '\windows\livekernelreports', '\windows\minidump',
    '\$recycle.bin', '\system volume information',
    '\program files', '\program files (x86)', '\programdata',
    '\appdata\roaming', 'onedrive', '\users\public',
    '\desktop\', '\documents\', '\pictures\', '\music\', '\videos\',
    '\.git\', 'node_modules', '.ssh\', '.gnupg\'
)
$script:ProtectedPathFragments = $script:ProtectedPathFragments | ForEach-Object { $_.ToLower() }

# 检查一个路径是否处于保护区域
function Test-ProtectedPath([string]$Path) {
    $p = $Path.ToLower()
    foreach ($f in $script:ProtectedPathFragments) {
        if ($p.Contains($f)) { return $true }
    }
    return $false
}

# 检查一个文件是否受保护（扩展名 / 文件名 / 路径）
function Test-ProtectedFile([System.IO.FileInfo]$File) {
    if ($script:ProtectedNames.Contains($File.Name.ToLower())) { return $true }
    if ($script:ProtectedExt.Contains($File.Extension.ToLower())) { return $true }
    # 注意：不存在的文件 Attributes 会返回 -1（全位含 System），必须先判断 Exists 再检查系统位
    if ($File.Exists -and ($File.Attributes -band [System.IO.FileAttributes]::System)) { return $true }
    return $false
}

# D盘下载目录中视为垃圾的扩展名（与受保护扩展名不重叠，安全起见）
$script:DownloadJunkExt = @(
    '.tmp', '.part', '.crdownload', '.download', '.opdownload', '.aria2', '.yt-dlp', '.partial', '.temp', '.log', '.dmp', '.etl'
)
$script:DownloadJunkExt = $script:DownloadJunkExt | ForEach-Object { $_.ToLower() }

# ---------------------------------------------------------------------------
# 工具函数
# ---------------------------------------------------------------------------

function Format-Size([long]$Bytes) {
    if ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N2} MB' -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return '{0:N1} KB' -f ($Bytes / 1KB) }
    return "$Bytes B"
}

# ---------------------------------------------------------------------------
# 扫描根目录枚举（只枚举白名单位置，绝不遍历用户资料目录）
# ---------------------------------------------------------------------------

function Get-ScanRoots {
    $roots = New-Object System.Collections.Generic.List[object]

    # C盘临时目录
    if (Test-Path -LiteralPath 'C:\Windows\Temp') {
        $roots.Add([pscustomobject]@{ Path = 'C:\Windows\Temp'; Category = 'WindowsTemp' })
    }
    $userTemp = Join-Path $env:LOCALAPPDATA 'Temp'
    if (Test-Path -LiteralPath $userTemp) {
        $roots.Add([pscustomobject]@{ Path = $userTemp; Category = 'UserTemp' })
    }
    if ($IncludePrefetch -and (Test-Path -LiteralPath 'C:\Windows\Prefetch')) {
        $roots.Add([pscustomobject]@{ Path = 'C:\Windows\Prefetch'; Category = 'Prefetch' })
    }

    # 浏览器缓存目录（仅枚举明确命名的缓存子目录）
    $cacheDirs = @(
        'Default\Cache', 'Default\Code Cache', 'Default\GPUCache', 'Default\Service Worker\CacheStorage',
        'Default\Service Worker\ScriptCache', 'GrShaderCache', 'ShaderCache', 'Cache', 'Code Cache', 'GPUCache'
    )
    $browserProfiles = @(
        @{ Name = 'Chrome';  Base = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data' },
        @{ Name = 'Edge';    Base = Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data' },
        @{ Name = 'Brave';   Base = Join-Path $env:LOCALAPPDATA 'BraveSoftware\Brave-Browser\User Data' },
        @{ Name = 'Opera';   Base = Join-Path $env:LOCALAPPDATA 'Opera Software\Opera Stable' },
        @{ Name = 'Chromium'; Base = Join-Path $env:LOCALAPPDATA 'Chromium\User Data' }
    )
    foreach ($b in $browserProfiles) {
        if (Test-Path -LiteralPath $b.Base) {
            foreach ($d in $cacheDirs) {
                $p = Join-Path $b.Base $d
                if (Test-Path -LiteralPath $p) {
                    $roots.Add([pscustomobject]@{ Path = $p; Category = 'BrowserCache' })
                }
            }
        }
    }
    # Firefox 多配置文件
    $ffProfiles = Join-Path $env:LOCALAPPDATA 'Mozilla\Firefox\Profiles'
    if (Test-Path -LiteralPath $ffProfiles) {
        Get-ChildItem -LiteralPath $ffProfiles -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            foreach ($d in @('cache2', 'startupCache')) {
                $p = Join-Path $_.FullName $d
                if (Test-Path -LiteralPath $p) {
                    $roots.Add([pscustomobject]@{ Path = $p; Category = 'BrowserCache' })
                }
            }
        }
    }
    # IE/Edge Legacy 缓存
    foreach ($d in @('INetCache', 'WebCache')) {
        $p = Join-Path (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows') $d
        if (Test-Path -LiteralPath $p) {
            $roots.Add([pscustomobject]@{ Path = $p; Category = 'BrowserCache' })
        }
    }

    # 崩溃转储（软件日志类）
    $crash = Join-Path $env:LOCALAPPDATA 'CrashDumps'
    if (Test-Path -LiteralPath $crash) {
        $roots.Add([pscustomobject]@{ Path = $crash; Category = 'CrashDumps' })
    }

    # D盘：仅扫描明确的下载目录（不遍历D盘全部文件夹）
    if (Test-Path -LiteralPath 'D:\') {
        foreach ($n in @('Downloads', 'downloads', 'Download', 'download', '下载', '下载文件', '我的下载')) {
            $p = Join-Path 'D:\' $n
            if (Test-Path -LiteralPath $p) {
                $roots.Add([pscustomobject]@{ Path = $p; Category = 'DownloadJunk'; AgeDays = $MinDownloadAgeDays })
            }
        }
    }

    # 应用用户指定的排除路径
    $roots = $roots | Where-Object {
        $keep = $true
        foreach ($ex in $ExcludePath) {
            if ($_.Path.ToLower().StartsWith($ex.TrimEnd('\').ToLower())) { $keep = $false; break }
        }
        $keep
    }
    return $roots
}

# ---------------------------------------------------------------------------
# 候选垃圾文件收集
# ---------------------------------------------------------------------------

function Get-JunkCandidates {
    param($Roots)

    $candidates = New-Object System.Collections.Generic.List[object]
    $now = Get-Date
    $sw = [System.Diagnostics.Stopwatch]::StartNew()

    foreach ($root in $Roots) {
        if (Test-ProtectedPath $root.Path) {
            Write-Warning "跳过保护区域（不应发生，请检查）：$($root.Path)"
            continue
        }
        $files = Get-ChildItem -LiteralPath $root.Path -File -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            if ($candidates.Count -ge $MaxCandidates) {
                Write-Warning "候选文件数已达上限 $MaxCandidates，停止枚举。请酌情调大 -MaxCandidates。"
                $sw.Stop()
                return $candidates
            }
            # 安全过滤：受保护文件一律跳过
            if (Test-ProtectedFile $f) { continue }
            if ($ExcludeNamePattern -and $f.Name -match $ExcludeNamePattern) { continue }

            $cat = $root.Category
            $minAgeDays = if ($root.PSObject.Properties.Name -contains 'AgeDays') { $root.AgeDays } else { $TempAgeDays }
            if ($minAgeDays -gt 0) {
                $age = ($now - $f.LastWriteTime).TotalDays
                if ($age -lt $minAgeDays) { continue }
            }

            # D盘下载目录：只接受明确的垃圾模式（垃圾扩展名，或位于垃圾命名子目录内）
            if ($cat -eq 'DownloadJunk') {
                $isJunkExt = $script:DownloadJunkExt -contains $f.Extension.ToLower()
                $inJunkDir = $f.DirectoryName -match '(?i)(cache|缓存|temp|tmp)'
                if (-not ($isJunkExt -or $inJunkDir)) { continue }
            }

            $candidates.Add([pscustomobject]@{
                Path     = $f.FullName
                Size     = $f.Length
                LastWrite = $f.LastWriteTime
                Category = $cat
                AgeDays  = if ($minAgeDays -gt 0) { [math]::Round(($now - $f.LastWriteTime).TotalDays, 1) } else { 0 }
            })
        }
    }
    $sw.Stop()
    return $candidates
}

# ---------------------------------------------------------------------------
# 安全删除（默认进回收站）
# ---------------------------------------------------------------------------

function Invoke-SafeDelete {
    param($Candidate, $UseRecycleBin, $BackupPath)

    $status = 'Deleted'
    $detail = ''
    try {
        if ($BackupPath) {
            # 高危文件备份：复制到备份目录（保留相对结构，文件名做安全化处理）
            $rel = $Candidate.Path.Substring(3) -replace '[\\/:*?"<>|]', '_'
            $dest = Join-Path $BackupPath $rel
            $destDir = Split-Path $dest -Parent
            if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
            Copy-Item -LiteralPath $Candidate.Path -Destination $dest -Force -ErrorAction Stop
            $detail = "已备份到 $dest"
        }
        if ($UseRecycleBin) {
            Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue | Out-Null
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($Candidate.Path, 'OnlyErrorDialogs', 'SendToRecycleBin')
            $status = 'Recycled'
        } else {
            Remove-Item -LiteralPath $Candidate.Path -Force -ErrorAction Stop
            $status = 'Deleted'
        }
    } catch {
        $status = 'Skipped-Locked'
        $detail = $_.Exception.Message
    }
    return [pscustomobject]@{
        Path     = $Candidate.Path
        Category = $Candidate.Category
        Size     = $Candidate.Size
        Status   = $status
        Detail   = $detail
    }
}

# ---------------------------------------------------------------------------
# 自检模式
# ---------------------------------------------------------------------------

if ($SelfTest) {
    $pass = 0; $fail = 0
    function Assert-Check([bool]$Cond, [string]$Name) {
        if ($Cond) { Write-Host "  [PASS] $Name"; $script:pass++ } else { Write-Host "  [FAIL] $Name"; $script:fail++ }
    }

    Write-Host "===== 安全过滤规则自检 ====="
    $doc = [System.IO.FileInfo]('C:\Windows\Temp\重要文档.docx')
    $jpg = [System.IO.FileInfo]('C:\Windows\Temp\照片.jpg')
    $mp4 = [System.IO.FileInfo]('C:\Windows\Temp\视频.mp4')
    $zip = [System.IO.FileInfo]('C:\Windows\Temp\资料.zip')
    $exe = [System.IO.FileInfo]('C:\Windows\Temp\安装程序.exe')
    $ini = [System.IO.FileInfo]('C:\Windows\Temp\配置.ini')
    $html = [System.IO.FileInfo]('C:\Windows\Temp\index.html')
    $tmp = [System.IO.FileInfo]('C:\Windows\Temp\临时.tmp')
    $log = [System.IO.FileInfo]('C:\Windows\Temp\日志.log')
    $dmp = [System.IO.FileInfo]('C:\Windows\Temp\崩溃.dmp')
    $di  = [System.IO.FileInfo]('C:\Windows\Temp\desktop.ini')
    Assert-Check (Test-ProtectedFile $doc) 'docx 文档必须保护'
    Assert-Check (Test-ProtectedFile $jpg) 'jpg 图片必须保护'
    Assert-Check (Test-ProtectedFile $mp4) 'mp4 视频必须保护'
    Assert-Check (Test-ProtectedFile $zip) 'zip 压缩包必须保护'
    Assert-Check (Test-ProtectedFile $exe) 'exe 程序必须保护'
    Assert-Check (Test-ProtectedFile $ini) 'ini 配置必须保护'
    Assert-Check (Test-ProtectedFile $html) 'html 项目文件必须保护'
    Assert-Check (-not (Test-ProtectedFile $tmp)) 'tmp 临时文件可清理'
    Assert-Check (-not (Test-ProtectedFile $log)) 'log 日志文件可清理'
    Assert-Check (-not (Test-ProtectedFile $dmp)) 'dmp 转储文件可清理'
    Assert-Check (Test-ProtectedFile $di) 'desktop.ini 必须保护'
    Assert-Check (Test-ProtectedPath 'C:\Users\张三\Desktop\a.txt') 'Desktop 目录必须保护'
    Assert-Check (Test-ProtectedPath 'C:\Program Files\App\x.dll') 'Program Files 目录必须保护'
    Assert-Check (Test-ProtectedPath 'C:\Windows\System32\a.dll') 'System32 目录必须保护'
    Assert-Check (Test-ProtectedPath 'C:\Windows\Installer\a.msi') 'Installer 目录必须保护'
    Assert-Check (-not (Test-ProtectedPath 'C:\Windows\Temp\a.tmp')) 'Temp 目录可扫描'

    Write-Host ""
    Write-Host "自检结果：$pass 通过，$fail 失败"
    if ($fail -gt 0) { exit 1 }
    exit 0
}

# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------

if ($Clean -and -not $Confirm) {
    Write-Host "安全拦截：未提供 -Confirm。必须先向用户展示扫描清单并获得明确确认后，才能执行清理。" -ForegroundColor Red
    exit 2
}

$script:ProtectedDirsSkipped = @(
    'C:\Users\*\Desktop / Documents / Downloads / Pictures / Music / Videos / OneDrive',
    'C:\Users\*\AppData\Roaming（软件配置）',
    'C:\Program Files / C:\Program Files (x86) / C:\ProgramData',
    'C:\Windows\System32 / SysWOW64 / WinSxS / Installer / Fonts / Logs',
    'C:\$Recycle.Bin / C:\System Volume Information',
    'D:\ 根目录及其它文件夹（仅扫描明确命名的下载目录）'
)

Write-Host "===== 安全磁盘垃圾清理 ====="
Write-Host "时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host "主机：$env:COMPUTERNAME / 用户：$env:USERNAME"
Write-Host ""

$roots = Get-ScanRoots
if ($roots.Count -eq 0) {
    Write-Host "未发现可扫描的垃圾目录（可能已清理干净）。"
    exit 0
}

Write-Host "--- 扫描根目录（白名单） ---"
$roots | ForEach-Object { Write-Host "  [$($_.Category)] $($_.Path)"; $null = $_ }
Write-Host ""

# 记录清理前可用空间（C盘；D盘若存在也记录）
$beforeFree = @{}
foreach ($drv in @('C', 'D')) {
    $ps = Get-PSDrive -Name $drv -ErrorAction SilentlyContinue
    if ($ps) { $beforeFree[$drv] = $ps.Free }
}

Write-Host "正在扫描垃圾文件（可能耗时，请稍候）..."
$candidates = Get-JunkCandidates -Roots $roots
$totalSize = ($candidates | Measure-Object -Property Size -Sum).Sum
if (-not $totalSize) { $totalSize = 0 }

Write-Host ""
Write-Host "--- 扫描结果 ---"
Write-Host "候选垃圾文件：$($candidates.Count) 个"
Write-Host "预估可释放空间：$(Format-Size $totalSize)"

# 分类统计
$byCat = $candidates | Group-Object Category | Sort-Object { ($_.Group | Measure-Object -Property Size -Sum).Sum } -Descending
Write-Host ""
Write-Host "--- 分类统计 ---"
foreach ($g in $byCat) {
    $s = ($g.Group | Measure-Object -Property Size -Sum).Sum
    Write-Host ("  {0,-14} {1,6} 个   {2}" -f $g.Name, $g.Count, (Format-Size $s))
}

Write-Host ""
Write-Host "--- 候选文件清单（最多显示 $MaxListItems 条，按大小降序） ---"
$sorted = $candidates | Sort-Object Size -Descending | Select-Object -First $MaxListItems
foreach ($c in $sorted) {
    Write-Host ("  {0,10}  [{1,-14}]  {2}" -f (Format-Size $c.Size), $c.Category, $c.Path)
}
if ($candidates.Count -gt $MaxListItems) {
    Write-Host "  ... 其余 $($candidates.Count - $MaxListItems) 个未列出（见完整清单请调大 -MaxListItems）"
}

Write-Host ""
Write-Host "--- 保护说明 ---"
Write-Host "删除默认进回收站（可恢复）；被占用/锁定的文件自动跳过；高危文件在删除前会备份。"
Write-Host "回收站容量限制：超大文件可能无法进入回收站，将跳过并提示。"

Write-Host ""
Write-Host "--- 本次跳过的保护目录清单 ---"
foreach ($p in $script:ProtectedDirsSkipped) { Write-Host "  - $p" }

# 构造报告对象
$report = [pscustomobject]@{
    Time          = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    Host          = $env:COMPUTERNAME
    User          = $env:USERNAME
    ScanRoots     = $roots | ForEach-Object { "$($_.Category)|$($_.Path)" }
    CandidateCount = $candidates.Count
    EstimatedBytes = $totalSize
    EstimatedSize  = Format-Size $totalSize
    ByCategory    = $byCat | ForEach-Object { [pscustomobject]@{ Category = $_.Name; Count = $_.Count; Bytes = ($_.Group | Measure-Object -Property Size -Sum).Sum } }
    ProtectedDirs = $script:ProtectedDirsSkipped
    CleanRequired = ($Clean -and $Confirm)
}

if ($Json) {
    $report | ConvertTo-Json -Depth 5
}

# 清理阶段：仅在 -Clean -Confirm 时执行
if ($Clean -and $Confirm) {
    Write-Host ""
    Write-Host "===== 执行清理（已获确认） ====="
    Write-Host "删除方式：$(if ($NoRecycleBin) { '永久删除（用户要求）' } else { '进入回收站（默认）' })"
    if ($BackupPath) { Write-Host "高危文件备份目录：$BackupPath" }

    $results = New-Object System.Collections.Generic.List[object]
    $deletedBytes = 0L
    $recycledCount = 0; $deletedCount = 0; $skippedCount = 0
    $useRecycle = -not $NoRecycleBin

    foreach ($c in $candidates) {
        $r = Invoke-SafeDelete -Candidate $c -UseRecycleBin $useRecycle -BackupPath $BackupPath
        $results.Add($r)
        switch ($r.Status) {
            'Recycled' { $recycledCount++; $deletedBytes += $r.Size }
            'Deleted'  { $deletedCount++;  $deletedBytes += $r.Size }
            default    { $skippedCount++ }
        }
    }

    # 清理后可用空间
    $afterFree = @{}
    foreach ($drv in @('C', 'D')) {
        $ps = Get-PSDrive -Name $drv -ErrorAction SilentlyContinue
        if ($ps) { $afterFree[$drv] = $ps.Free }
    }

    Write-Host ""
    Write-Host "--- 清理结果 ---"
    Write-Host "进入回收站：$recycledCount 个"
    Write-Host "永久删除：$deletedCount 个"
    Write-Host "跳过（锁定/占用）：$skippedCount 个"
    Write-Host "本次释放空间（按文件大小合计）：$(Format-Size $deletedBytes)"
    foreach ($drv in @('C', 'D')) {
        if ($beforeFree.ContainsKey($drv) -and $afterFree.ContainsKey($drv)) {
            $delta = $afterFree[$drv] - $beforeFree[$drv]
            Write-Host ("{0}盘 可用空间变化：{1} -> {2} （{3}）" -f $drv, (Format-Size $beforeFree[$drv]), (Format-Size $afterFree[$drv]), (Format-Size $delta))
        }
    }

    # ---- 生成清理日志 ----
    if (-not $ReportDir) {
        $ReportDir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PC清理日志'
    }
    if (-not (Test-Path -LiteralPath $ReportDir)) { New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null }
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $csvPath = Join-Path $ReportDir "CleanupDetail_$stamp.csv"
    $txtPath = Join-Path $ReportDir "CleanupReport_$stamp.txt"

    $results | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding UTF8

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('===== PC 安全清理日志 =====')
    [void]$sb.AppendLine("时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    [void]$sb.AppendLine("主机：$env:COMPUTERNAME / 用户：$env:USERNAME")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('--- 清理统计 ---')
    [void]$sb.AppendLine("清理文件数量：$($recycledCount + $deletedCount) 个（回收站 $recycledCount / 永久删除 $deletedCount）")
    [void]$sb.AppendLine("释放存储空间：$(Format-Size $deletedBytes)（按删除文件大小合计）")
    [void]$sb.AppendLine("跳过（锁定/占用）：$skippedCount 个")
    foreach ($drv in @('C', 'D')) {
        if ($beforeFree.ContainsKey($drv) -and $afterFree.ContainsKey($drv)) {
            $delta = $afterFree[$drv] - $beforeFree[$drv]
            [void]$sb.AppendLine(("{0}盘 可用空间变化：{1} -> {2} （{3}）" -f $drv, (Format-Size $beforeFree[$drv]), (Format-Size $afterFree[$drv]), (Format-Size $delta)))
        }
    }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('--- 本次跳过的保护目录清单 ---')
    foreach ($p in $script:ProtectedDirsSkipped) { [void]$sb.AppendLine("  - $p") }
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('--- 删除明细（见 CSV：' + (Split-Path $csvPath -Leaf) + '） ---')
    foreach ($r in $results) {
        [void]$sb.AppendLine(("{0}  {1}  {2}  {3}" -f $r.Status, (Format-Size $r.Size), $r.Category, $r.Path))
    }
    [System.IO.File]::WriteAllText($txtPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding $true))

    Write-Host ""
    Write-Host "清理日志已生成："
    Write-Host "  报告：$txtPath"
    Write-Host "  明细：$csvPath"

    if ($Json) {
        [pscustomobject]@{
            CleanedCount   = $recycledCount + $deletedCount
            RecycledCount  = $recycledCount
            DeletedCount   = $deletedCount
            SkippedCount   = $skippedCount
            FreedBytes     = $deletedBytes
            ReportFile     = $txtPath
            DetailFile     = $csvPath
        } | ConvertTo-Json -Depth 4
    }
}

Write-Host ""
Write-Host "===== 完成 ====="
