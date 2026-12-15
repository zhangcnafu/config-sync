#Requires -Version 5.1
<#
.SYNOPSIS
    在“本机 DSH profile”和“仓库 configs/dsh/<profile>/”之间同步配置清单。

.DESCRIPTION
    默认同步 desktop profile：
        本机  %USERPROFILE%\.dsh\profiles\desktop\
        仓库  configs/dsh\desktop\

    两个路径都来自 configs/dsh/config.json，里面的 {profile} 会被替换成实际 profile 名；
    不同电脑路径不同时，用 config.local.json 覆盖（不入库），或用参数临时指定。

    只同步纯文本清单：package.json、pnpm-lock.yaml、pnpm-workspace.yaml、cordis.patch.yml
    （存在时含 compatibility.json）。node_modules、cordis.yml、.plugin-manager、.dsh-market
    属于运行态/生成物，永远不同步。

.PARAMETER Action
    status  只比较两边的哈希，不写文件
    push    本机 profile -> 仓库（-Stage 时顺带 git add）
    pull    仓库 -> 本机 profile（覆盖前备份到 %TEMP%）

.PARAMETER Profile
    同步哪个 profile，默认取 config.json 的 profile（desktop）；同步 web 时传 web

.PARAMETER ProfileDir
    临时指定本机 profile 目录，优先于配置文件；支持 ~、%VAR% 和 {profile}

.EXAMPLE
    pwsh -File configs/dsh/sync.ps1 status

.EXAMPLE
    pwsh -File configs/dsh/sync.ps1 push -Stage

.EXAMPLE
    pwsh -File configs/dsh/sync.ps1 status -Profile web

.EXAMPLE
    pwsh -File configs/dsh/sync.ps1 pull -ProfileDir "D:\dsh-data\profiles\desktop"
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'push', 'pull')]
    [string]$Action = 'status',

    [string]$Profile,
    [string]$ProfileDir,
    [string]$RepoDir,
    [switch]$Stage,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$ConfigPath = Join-Path $PSScriptRoot 'config.json'
$LocalConfigPath = Join-Path $PSScriptRoot 'config.local.json'

$ManifestFiles = @('package.json', 'pnpm-lock.yaml', 'pnpm-workspace.yaml', 'cordis.patch.yml')
$OptionalFiles = @('compatibility.json')

function Read-JsonFile {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
    $raw | ConvertFrom-Json
}

# 对象逐键递归合并，其余类型由 override 覆盖
function Merge-ConfigObject {
    param($Base, $Override)
    if ($null -eq $Override) { return $Base }
    if ($null -eq $Base) { return $Override }
    $isObject = ($Base -is [System.Management.Automation.PSCustomObject]) -and ($Override -is [System.Management.Automation.PSCustomObject])
    if (-not $isObject) { return $Override }
    $merged = [ordered]@{}
    foreach ($p in $Base.PSObject.Properties) { $merged[$p.Name] = $p.Value }
    foreach ($p in $Override.PSObject.Properties) {
        if ($merged.Contains($p.Name)) { $merged[$p.Name] = Merge-ConfigObject $merged[$p.Name] $p.Value }
        else { $merged[$p.Name] = $p.Value }
    }
    [pscustomobject]$merged
}

# ~ / %VAR% / 相对路径（相对仓库根目录）
function Resolve-ConfigPath {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    $v = [Environment]::ExpandEnvironmentVariables($Value.Trim())
    if ($v -eq '~') { $v = $env:USERPROFILE }
    elseif ($v.StartsWith('~/') -or $v.StartsWith('~\')) { $v = Join-Path $env:USERPROFILE $v.Substring(2) }
    if (-not [System.IO.Path]::IsPathRooted($v)) { $v = Join-Path $RepoRoot $v }
    [System.IO.Path]::GetFullPath($v)
}

function Expand-ProfileTemplate {
    param([string]$Value, [string]$Name)
    if ([string]::IsNullOrWhiteSpace($Value)) { return $null }
    $Value.Replace('{profile}', $Name)
}

function Write-Line {
    param([string]$Text)
    if (-not $Quiet) { Write-Host $Text }
}

function Get-Entry {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    [pscustomobject]@{
        Hash     = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
        Modified = (Get-Item -LiteralPath $Path).LastWriteTime
    }
}

$config = Read-JsonFile $ConfigPath
if ($null -eq $config) { throw "找不到配置文件：$ConfigPath" }
$config = Merge-ConfigObject $config (Read-JsonFile $LocalConfigPath)

# profile 名
if ([string]::IsNullOrWhiteSpace($Profile)) { $Profile = [string]$config.profile }
if ([string]::IsNullOrWhiteSpace($Profile)) { $Profile = 'desktop' }
$Profile = $Profile.Trim()

# 本机 profile 目录：命令行 > 配置 > 默认
$localTemplate = if (-not [string]::IsNullOrWhiteSpace($ProfileDir)) { $ProfileDir } else { [string]$config.profileDir }
if ([string]::IsNullOrWhiteSpace($localTemplate)) { $localTemplate = '~/.dsh/profiles/{profile}' }
$ProfileDir = Resolve-ConfigPath (Expand-ProfileTemplate $localTemplate $Profile)

# 仓库清单目录：命令行 > 配置 > 默认
$repoTemplate = if (-not [string]::IsNullOrWhiteSpace($RepoDir)) { $RepoDir } else { [string]$config.repoDir }
if ([string]::IsNullOrWhiteSpace($repoTemplate)) { $repoTemplate = 'configs/dsh/{profile}' }
$RepoDir = Resolve-ConfigPath (Expand-ProfileTemplate $repoTemplate $Profile)

# 仓库内相对路径（用于 git add）
$RepoRel = $RepoDir.Substring($RepoRoot.Length).TrimStart('\', '/') -replace '\\', '/'

$Files = @($ManifestFiles) + @($OptionalFiles | Where-Object { Test-Path -LiteralPath (Join-Path $RepoDir $_) })

if ($Action -eq 'status') {
    Write-Line ("profile      : {0}" -f $Profile)
    Write-Line ("本机 profile : {0}" -f $ProfileDir)
    Write-Line ("仓库清单     : {0}" -f $RepoDir)

    $rows = foreach ($name in $Files) {
        $local = Get-Entry (Join-Path $ProfileDir $name)
        $repo = Get-Entry (Join-Path $RepoDir $name)
        $state =
        if ($local -and $repo) { if ($local.Hash -eq $repo.Hash) { '一致' } else { '不一致' } }
        elseif ($repo) { '仅仓库有（可 pull）' }
        elseif ($local) { '仅本机有（可 push）' }
        else { '两边都没有' }

        [pscustomobject]@{
            文件         = $name
            状态         = $state
            本机修改时间 = if ($local) { $local.Modified.ToString('yyyy-MM-dd HH:mm:ss') } else { '-' }
            仓库修改时间 = if ($repo) { $repo.Modified.ToString('yyyy-MM-dd HH:mm:ss') } else { '-' }
        }
    }
    $rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
    if (-not $Quiet -and @($rows | Where-Object { $_.状态 -eq '不一致' }).Count -gt 0) {
        Write-Host '有差异：push 把本机版本写进仓库，pull 用仓库版本覆盖本机。'
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $ProfileDir -PathType Container)) {
    Write-Host ("本机 profile 目录不存在：{0}" -f $ProfileDir) -ForegroundColor Red
    Write-Host '改 configs/dsh/config.json 的 profileDir，或建 configs/dsh/config.local.json 覆盖，或用 -ProfileDir 指定。' -ForegroundColor Yellow
    exit 2
}

# ---------------------------------------------------------------- push
if ($Action -eq 'push') {
    if (-not (Test-Path -LiteralPath $RepoDir)) { New-Item -ItemType Directory -Path $RepoDir -Force | Out-Null }

    $changed = @()
    foreach ($name in $Files) {
        $src = Join-Path $ProfileDir $name
        if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { continue }
        $dst = Join-Path $RepoDir $name
        $a = Get-Entry $src
        $b = Get-Entry $dst
        if ($b -and $b.Hash -eq $a.Hash) { continue }
        if ($PSCmdlet.ShouldProcess($dst, '本机 -> 仓库')) {
            Copy-Item -LiteralPath $src -Destination $dst -Force
            $changed += "$RepoRel/$name"
            Write-Line ("push  {0}" -f $name)
        }
    }

    if ($changed.Count -eq 0) { Write-Line '仓库已是最新，无需 push。' }
    elseif ($Stage) {
        Push-Location -LiteralPath $RepoRoot
        try {
            & git add -- @changed 2>&1 | Out-Null
            Write-Line ("已暂存：{0}" -f ($changed -join ', '))
        }
        catch { Write-Line "git add 失败：$($_.Exception.Message)" }
        finally { Pop-Location }
    }
    exit 0
}

# ---------------------------------------------------------------- pull
if ($Action -eq 'pull') {
    $backupDir = Join-Path $env:TEMP ("dsh-config-backup\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $changed = @()
    foreach ($name in $Files) {
        $src = Join-Path $RepoDir $name
        if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { continue }
        $dst = Join-Path $ProfileDir $name
        $a = Get-Entry $src
        $b = Get-Entry $dst
        if ($b -and $b.Hash -eq $a.Hash) { continue }
        if ($PSCmdlet.ShouldProcess($dst, '仓库 -> 本机')) {
            if ($b) {
                if (-not (Test-Path -LiteralPath $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
                Copy-Item -LiteralPath $dst -Destination (Join-Path $backupDir $name) -Force
            }
            Copy-Item -LiteralPath $src -Destination $dst -Force
            $changed += $name
            Write-Line ("pull  {0}" -f $name)
        }
    }
    if ($changed.Count -eq 0) { Write-Line '本机已与仓库一致，无需 pull。' }
    else {
        if (Test-Path -LiteralPath $backupDir) { Write-Line ("原文件已备份到：{0}" -f $backupDir) }
        Write-Line '提醒：cordis.patch.yml 由 HMR 直接生效；package.json / pnpm-lock.yaml 变更需要重启 DSH。'
    }
    exit 0
}
