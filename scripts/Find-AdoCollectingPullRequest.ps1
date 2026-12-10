<#
.SYNOPSIS
Lists the open pull requests that collect other pull requests and so must not be squashed (workspace.md "Protected branches"): those whose source is a release branch, or that carry two or more commits left by squash-completed pull requests ("Merged PR <id>:"). Says when auto-complete would squash one.

.PARAMETER Repository
Repositories to check. Leave out to check every enabled repository of the project.

.PARAMETER Notify
Shows a Windows notification per pull request found, and one when the check itself fails. For a scheduled run.

.PARAMETER LogPath
Appends each run's result, with its time, to this file.

.EXAMPLE
.\Find-AdoCollectingPullRequest.ps1 -Organization contoso -Project "Web shop"
.EXAMPLE
.\Find-AdoCollectingPullRequest.ps1 -Organization contoso -Project "Web shop" -Notify -LogPath "$env:LOCALAPPDATA\ai-workflow\collecting-pull-requests.log"
#>
#Requires -Version 7.0
param(
    [Parameter(Mandatory = $true)][string]$Organization,
    [Parameter(Mandatory = $true)][string]$Project,
    [string[]]$Repository,
    [int]$MinimumSquashedPullRequests = 2,
    [switch]$Notify,
    [string]$LogPath,
    [string]$TokenVariable = 'PERSONAL_ACCESS_TOKEN'
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'AdoRest.psm1') -Force
$base = Get-AdoApiBase -Organization $Organization -Project $Project

function Get-Short([string]$ref) { $ref -replace '^refs/heads/', '' }

function Show-Notification([string]$title, [string]$text) {
    $payload = Join-Path ([IO.Path]::GetTempPath()) "ado-toast-$([Guid]::NewGuid()).json"
    @{ title = $title; text = $text } | ConvertTo-Json | Set-Content -Path $payload -Encoding utf8
    $toast = @'
$p = Get-Content -Raw -Encoding UTF8 $args[0] | ConvertFrom-Json
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null
[Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] > $null
$esc = { param($s) [Security.SecurityElement]::Escape($s) }
$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
$xml.LoadXml("<toast duration='long'><visual><binding template='ToastGeneric'><text>$(& $esc $p.title)</text><text>$(& $esc $p.text)</text></binding></visual></toast>")
$app = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($app).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
'@
    $script = Join-Path ([IO.Path]::GetTempPath()) "ado-toast-$([Guid]::NewGuid()).ps1"
    Set-Content -Path $script -Value $toast -Encoding utf8BOM
    try { & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script $payload | Out-Null }
    finally { Remove-Item $script, $payload -ErrorAction SilentlyContinue }
}

$lines = [Collections.Generic.List[string]]::new()
try {
    if (-not $Repository) {
        $Repository = (Invoke-Ado -TokenVariable $TokenVariable -Uri "$base/git/repositories?api-version=7.1").value |
            Where-Object { -not $_.isDisabled } | ForEach-Object name
    }
    $found = 0
    foreach ($name in $Repository) {
        $repo = "$base/git/repositories/$([Uri]::EscapeDataString($name))"
        $prs = (Invoke-Ado -TokenVariable $TokenVariable -Uri "$repo/pullrequests?searchCriteria.status=active&`$top=200&api-version=7.1").value
        foreach ($pr in $prs) {
            $source = Get-Short $pr.sourceRefName
            $target = Get-Short $pr.targetRefName
            $commits = (Invoke-Ado -TokenVariable $TokenVariable -Uri "$repo/pullRequests/$($pr.pullRequestId)/commits?`$top=1000&api-version=7.1").value
            $squashed = @($commits | Where-Object { $_.comment -match '^Merged PR \d+:' }).Count
            if ($squashed -lt $MinimumSquashedPullRequests -and $source -notlike 'release/*') { continue }

            $found++
            $autoSquash = $pr.autoCompleteSetBy -and ($pr.completionOptions.mergeStrategy -eq 'squash' -or $pr.completionOptions.squashMerge)
            $line = "$name PR $($pr.pullRequestId): $source -> $target, carries $squashed squashed pull requests"
            if ($autoSquash) { $line = "AUTO-COMPLETE WOULD SQUASH. $line" }
            $lines.Add("$line. Complete by rebase (no conflicts) or merge (conflicts resolved), never squash; allow it on $target by hand first. | $($pr.title)")
            if ($Notify) {
                $title = if ($autoSquash) { "PR $($pr.pullRequestId): auto-complete would squash" } else { "PR $($pr.pullRequestId) must not be squashed" }
                Show-Notification $title "$name`: $source -> $target, $squashed squashed PRs. Rebase or merge only."
            }
        }
    }
    if ($found -eq 0) { $lines.Add("No open pull request collects other pull requests ($($Repository -join ', ')).") }
    $exit = 0
}
catch {
    $lines.Add("ERR: $($_.Exception.Message)")
    if ($Notify) { Show-Notification 'Pull request check failed' $_.Exception.Message }
    $exit = 1
}

$lines
if ($LogPath) {
    $dir = Split-Path $LogPath -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
    Add-Content -Path $LogPath -Encoding utf8 -Value ($lines | ForEach-Object { "$stamp $_" })
}
exit $exit
