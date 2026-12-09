param([switch]$Yes)

$ErrorActionPreference = 'Stop'

$SkillName = 'doc-governance-skill'
$MarkerName = 'repo-doc-governance'
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

try {
    $RepoRoot = (git rev-parse --show-toplevel 2>$null).Trim()
    if (-not $RepoRoot) { $RepoRoot = (Get-Location).Path }
} catch {
    $RepoRoot = (Get-Location).Path
}

$DestDir = Join-Path $RepoRoot ".ai/skills/$SkillName"
$SkillsBase = Join-Path $RepoRoot '.ai/skills'
$AgentsFile = Join-Path $RepoRoot 'AGENTS.md'
$MarkerStart = "<!-- ${MarkerName}:start -->"
$MarkerEnd = "<!-- ${MarkerName}:end -->"
$AgentsTemplate = Join-Path $ScriptDir 'templates/AGENTS.append.md'

function Fail([string]$Message) {
    throw "[$SkillName] $Message"
}

function Remove-ExistingBlock([string]$Path, [string]$StartMarker, [string]$EndMarker) {
    $content = Get-Content -Path $Path -Raw
    $pattern = "(?s)\r?\n?" + [regex]::Escape($StartMarker) + ".*?" + [regex]::Escape($EndMarker) + "\r?\n?"
    $cleaned = [regex]::Replace($content, $pattern, "`r`n")
    Set-Content -Path $Path -Value $cleaned -Encoding utf8
}

if (-not (Test-Path -Path $AgentsTemplate -PathType Leaf)) {
    Fail "Missing template file: $AgentsTemplate"
}

$templateContent = Get-Content -Path $AgentsTemplate -Raw
if ($templateContent -notmatch [regex]::Escape($MarkerStart)) {
    Fail "Template missing start marker: $MarkerStart"
}
if ($templateContent -notmatch [regex]::Escape($MarkerEnd)) {
    Fail "Template missing end marker: $MarkerEnd"
}

if ((Resolve-Path -Path $RepoRoot).Path -eq (Resolve-Path -Path $ScriptDir).Path) {
    Fail "Target repo is this skill's own checkout ($RepoRoot); it would install onto itself and rewrite its tracked AGENTS.md. Run it from the repo you want to install into: cd <target-repo>; & '$ScriptDir\install.ps1'"
}

if (Test-Path -Path $AgentsFile -PathType Leaf) {
    # A start marker with no end marker after it would make Remove-ExistingBlock
    # leave the block in place and append a second one; refuse instead.
    $existing = Get-Content -Path $AgentsFile -Raw
    $startIdx = $existing.IndexOf($MarkerStart)
    if ($startIdx -ge 0 -and $existing.IndexOf($MarkerEnd, $startIdx) -lt 0) {
        Fail "Found '$MarkerStart' in $AgentsFile but no end marker '$MarkerEnd'. Nothing was changed. Add the end marker after the block (or delete the start marker), then re-run."
    }
}

if (-not $Yes -and [Environment]::UserInteractive -and -not [Console]::IsInputRedirected) {
    $reply = Read-Host "[$SkillName] This will install into $DestDir and edit $AgentsFile. Continue? [y/N]"
    if ($reply -notmatch '^(y|yes)$') {
        Write-Host 'Aborted.'
        exit 1
    }
}

New-Item -ItemType Directory -Force -Path $SkillsBase | Out-Null
$repoRootResolved = (Resolve-Path -Path $RepoRoot).Path
$skillsBaseResolved = (Resolve-Path -Path $SkillsBase).Path
$expectedSkillsBase = Join-Path $repoRootResolved '.ai/skills'
if ($skillsBaseResolved -ne $expectedSkillsBase) {
    Fail "Unsafe install base path detected (possible symlink escape): $SkillsBase"
}

if ((Test-Path -Path $AgentsFile) -and (((Get-Item -Path $AgentsFile).Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)) {
    Fail "AGENTS.md is a symlink/reparse point; refusing to modify: $AgentsFile"
}

if (Test-Path -Path $DestDir) {
    Remove-Item -Path $DestDir -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $DestDir | Out-Null
Copy-Item -Force (Join-Path $ScriptDir 'SKILL.md') $DestDir
Copy-Item -Recurse -Force (Join-Path $ScriptDir 'templates') $DestDir
Copy-Item -Recurse -Force (Join-Path $ScriptDir 'bin') $DestDir
$CommandsSrc = Join-Path $ScriptDir 'commands'
if (Test-Path $CommandsSrc) { Copy-Item -Recurse -Force $CommandsSrc $DestDir }
$PluginManifestSrc = Join-Path $ScriptDir '.claude-plugin'
if (Test-Path $PluginManifestSrc) { Copy-Item -Recurse -Force $PluginManifestSrc $DestDir }

if (-not (Test-Path $AgentsFile)) {
    Set-Content -Path $AgentsFile -Value "# AGENTS.md`r`n" -Encoding utf8
}

$agentsContent = Get-Content -Raw $AgentsFile
if ($agentsContent -match [regex]::Escape($MarkerStart)) {
    Remove-ExistingBlock -Path $AgentsFile -StartMarker $MarkerStart -EndMarker $MarkerEnd
}

$agentsContent = Get-Content -Raw $AgentsFile
if ($agentsContent.Length -gt 0 -and -not $agentsContent.EndsWith("`r`n")) {
    $agentsContent += "`r`n"
}

$updatedContent = $agentsContent + $templateContent
$tempFile = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString() + '.tmp')
Set-Content -Path $tempFile -Value $updatedContent -Encoding utf8
Move-Item -Path $tempFile -Destination $AgentsFile -Force

Write-Host "Installed $SkillName into $DestDir"
Write-Host "AGENTS.md updated: $AgentsFile"
