#requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "本地 Agnet 的技能目录")]
    [string]$TargetDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Get-FrontmatterValue {
    param([string]$Text, [string]$Key)
    $pattern = "(?m)^" + [regex]::Escape($Key) + ":\s*(.+)$"
    if ($Text -match $pattern) { return $matches[1].Trim().Trim('"').Trim("'") }
    return ""
}

$RepoRoot = Split-Path -Parent $PSScriptRoot
$SkillsDir = Join-Path $RepoRoot "skills"
$CatalogPath = Join-Path $RepoRoot "catalog.json"

if (-not (Test-Path -LiteralPath $SkillsDir -PathType Container)) {
    throw "找不到 skills 目录：$SkillsDir"
}
if (-not (Test-Path -LiteralPath $CatalogPath -PathType Leaf)) {
    throw "找不到 catalog.json：$CatalogPath"
}

$catalog = Get-Content -LiteralPath $CatalogPath -Raw -Encoding UTF8 | ConvertFrom-Json
$skillDirs = @(Get-ChildItem -LiteralPath $SkillsDir -Directory | Sort-Object Name)

if ($skillDirs.Count -eq 0) { throw "skills 目录为空。" }
if ($catalog.skill_count -ne $skillDirs.Count) {
    Write-Warning "catalog.json 记录 $($catalog.skill_count) 个技能，但 skills 目录有 $($skillDirs.Count) 个，继续按实际目录部署。"
}

$TargetDir = [System.IO.Path]::GetFullPath($TargetDir)
$targetRoot = [System.IO.Path]::GetPathRoot($TargetDir)
if ($TargetDir.TrimEnd('\', '/') -eq $targetRoot.TrimEnd('\', '/')) {
    throw "目标目录不能是磁盘根目录：$TargetDir"
}
New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupRoot = Join-Path $TargetDir ".backup-$stamp"
$rows = @()

foreach ($dir in $skillDirs) {
    $name = $dir.Name
    $source = $dir.FullName
    $dest = Join-Path $TargetDir $name
    $entry = $catalog.skills | Where-Object { $_.name -eq $name } | Select-Object -First 1

    if (Test-Path -LiteralPath $dest) {
        New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
        $backupDest = Join-Path $backupRoot $name
        Copy-Item -LiteralPath $dest -Destination $backupDest -Recurse -Force
        Remove-Item -LiteralPath $dest -Recurse -Force
    }

    Copy-Item -LiteralPath $source -Destination $dest -Recurse -Force

    $skillMd = Join-Path $dest "SKILL.md"
    if (-not (Test-Path -LiteralPath $skillMd -PathType Leaf)) {
        throw "部署后缺少 SKILL.md：$skillMd"
    }

    $text = Get-Content -LiteralPath $skillMd -Raw -Encoding UTF8
    $skillName = Get-FrontmatterValue -Text $text -Key "name"
    if ([string]::IsNullOrWhiteSpace($skillName)) { $skillName = $name }
    $description = if ($entry -and $entry.description) { $entry.description } else { Get-FrontmatterValue -Text $text -Key "description" }
    $summary = if ($entry -and $entry.summary) { $entry.summary } else { $description }
    $category = if ($entry -and $entry.category) { $entry.category } else { "未分类" }
    $sourceNote = if ($entry -and $entry.source) { $entry.source } else { "未标注" }

    $rows += [PSCustomObject]@{
        Name        = $skillName
        Category    = $category
        Summary     = $summary
        Source      = $sourceNote
        Description = $description
        Path        = $dest
    }
    Write-Host ("[OK] {0} - {1}" -f $skillName, $summary) -ForegroundColor Green
}

$indexJson = Join-Path $TargetDir "AGNET_SKILLS_INDEX.json"
$rows | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $indexJson -Encoding UTF8

$indexMd = Join-Path $TargetDir "AGNET_SKILLS_INDEX.md"
$lines = @(
    "# 本地 Agnet 技能索引",
    "",
    "部署时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
    "",
    "| 技能 | 分类 | 功能简介 | 来源/类型 | 本地路径 |",
    "|---|---|---|---|---|"
)
foreach ($row in $rows) {
    $safeSummary = ($row.Summary -replace '\|', '/')
    $safeSource = ($row.Source -replace '\|', '/')
    $lines += "| ``$($row.Name)`` | $($row.Category) | $safeSummary | $safeSource | ``$($row.Path)`` |"
}
$lines += ""
$lines += "本文件由 install.ps1 生成。若技能列表不完整，请重新运行部署脚本。"
$lines | Set-Content -LiteralPath $indexMd -Encoding UTF8

if (Test-Path -LiteralPath $backupRoot) {
    Write-Host "同名技能备份：$backupRoot" -ForegroundColor Yellow
}
Write-Host ""
Write-Host "部署完成：$($rows.Count) 个技能 -> $TargetDir" -ForegroundColor Cyan
Write-Host "技能简介索引：$indexMd"
Write-Host "请重启或刷新本地 Agnet，然后让它列出技能并说明每个技能是做什么的。"
