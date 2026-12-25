<#
.SYNOPSIS
Removes the git worktrees whose pull request is completed and that hold nothing else, clears unused Angular caches in the other worktrees, and reports the worktrees that stay although they are old or large (workspace.md "Worktrees"). Local branches are never deleted.

.DESCRIPTION
Looks at every repository directly under -Path whose origin is an HTTPS remote of the given Azure DevOps project, and at its worktrees that lie under -Path. The main working folder of a repository, locked worktrees and worktrees elsewhere on the disk are left alone.

A worktree is removed only when all of this holds: its pull request is completed and contains its last commit, no pull request from its branch is open, it has no changed or untracked files, no ignored files other than build output (-DisposableName), no links to other folders and no git operation in progress, and nothing has used it for -MinimumIdleHours.

.PARAMETER Path
The workspace folder that holds the repositories.

.PARAMETER CacheDays
An .angular folder in a worktree is deleted when no file in it was written for this many days.

.PARAMETER DisposableName
Names of ignored files and folders that can be produced again, so they do not keep a worktree.

.PARAMETER Notify
Shows a Windows notification when something was removed, needs attention or failed. For a scheduled run.

.PARAMETER LogPath
Appends each run's result, with its time, to this file.

.EXAMPLE
.\Remove-MergedWorktree.ps1 -Path C:\Code\Contoso -Organization contoso -Project "Web shop" -WhatIf
.EXAMPLE
.\Remove-MergedWorktree.ps1 -Path C:\Code\Contoso -Organization contoso -Project "Web shop" -Notify -LogPath "$env:LOCALAPPDATA\ai-workflow\worktrees.log"
#>
#Requires -Version 7.0
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)][string]$Path,
    [Parameter(Mandatory = $true)][string]$Organization,
    [Parameter(Mandatory = $true)][string]$Project,
    [int]$MinimumIdleHours = 24,
    [int]$CacheDays = 7,
    [int]$StaleDays = 14,
    [double]$LargeGigabytes = 1,
    [string[]]$DisposableName = @('node_modules', '.angular', 'dist', 'bin', 'obj', '.vs', 'Logs', 'TestResults', 'coverage'),
    [switch]$Notify,
    [string]$LogPath,
    [string]$TokenVariable = 'PERSONAL_ACCESS_TOKEN'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
Import-Module (Join-Path $PSScriptRoot 'AdoRest.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'Notification.psm1') -Force
$base = Get-AdoApiBase -Organization $Organization -Project $Project
$root = (Resolve-Path -LiteralPath $Path).ProviderPath.TrimEnd('\')

function Invoke-Git([string]$folder, [string[]]$arguments) {
    $output = & git --no-optional-locks -c core.longpaths=true -c core.quotePath=false -C $folder @arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "git $($arguments[0]) in ${folder}: $($output -join ' ')" }
    $output | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] } | ForEach-Object { "$_" }
}

function Get-RepositoryName([string]$folder) {
    $url = & git -C $folder remote get-url origin 2>$null
    if ($LASTEXITCODE -ne 0) { return }
    $uri = $null
    if (-not [Uri]::TryCreate("$url", [UriKind]::Absolute, [ref]$uri)) { return }
    if ($uri.Scheme -ne 'https' -or $uri.Host -ne 'dev.azure.com') { return }
    $parts = [Uri]::UnescapeDataString($uri.AbsolutePath).Trim('/') -split '/'
    if ($parts.Count -eq 4 -and $parts[0] -eq $Organization -and $parts[1] -eq $Project -and $parts[2] -eq '_git') { $parts[3] }
}

function Get-Worktree([string]$repository) {
    $current = $null
    foreach ($line in @(Invoke-Git $repository @('worktree', 'list', '--porcelain')) + '') {
        if ($line -match '^worktree (.+)$') { $current = @{ Path = $Matches[1] -replace '/', '\'; Head = ''; Branch = ''; Locked = $false } }
        elseif ($line -match '^HEAD (.+)$') { $current.Head = $Matches[1] }
        elseif ($line -match '^branch refs/heads/(.+)$') { $current.Branch = $Matches[1] }
        elseif ($line -match '^locked') { $current.Locked = $true }
        elseif ($line -eq '' -and $current) { [pscustomobject]$current; $current = $null }
    }
}

function Get-FolderInfo([string]$folder) {
    $bytes = 0L
    $newest = [datetime]::MinValue
    $links = 0
    Get-ChildItem -LiteralPath $folder -Recurse -Force | ForEach-Object {
        if ($_.LinkType -in 'Junction', 'SymbolicLink') { $links++ }
        elseif (-not $_.PSIsContainer) {
            $bytes += $_.Length
            if ($_.LastWriteTime -gt $newest) { $newest = $_.LastWriteTime }
        }
    }
    [pscustomobject]@{ Bytes = $bytes; Newest = $newest; Links = $links }
}

function Get-LastUse($worktree, [string]$gitFolder) {
    $files = @('HEAD', 'index', 'logs\HEAD', 'ORIG_HEAD', 'FETCH_HEAD') | ForEach-Object { Join-Path $gitFolder $_ }
    $changed = @(Invoke-Git $worktree.Path @('ls-files', '--modified', '--others', '--exclude-standard') |
        ForEach-Object { Join-Path $worktree.Path $_ })
    (@($worktree.Path) + $files + $changed | Where-Object { Test-Path -LiteralPath $_ } |
        ForEach-Object { (Get-Item -LiteralPath $_ -Force).LastWriteTime } | Measure-Object -Maximum).Maximum
}

function Test-Contained([string]$folder, [string]$commit, [string]$container) {
    if (-not $container) { return $false }
    if ($commit -eq $container) { return $true }
    & git -C $folder merge-base --is-ancestor $commit $container 2>$null
    $LASTEXITCODE -eq 0
}

function Get-MergedPullRequest([string]$name, $worktree) {
    $repo = "$base/git/repositories/$([Uri]::EscapeDataString($name))"
    if ($worktree.Branch) {
        $ref = [Uri]::EscapeDataString("refs/heads/$($worktree.Branch)")
        $all = @((Invoke-Ado -TokenVariable $TokenVariable -Uri "$repo/pullrequests?searchCriteria.sourceRefName=$ref&searchCriteria.status=all&`$top=100&api-version=7.1").value)
    }
    else {
        $body = @{ queries = @(@{ type = 'lastMergeCommit'; items = @($worktree.Head) }) }
        $results = (Invoke-Ado -TokenVariable $TokenVariable -Method Post -Body $body -Uri "$repo/pullrequestquery?api-version=7.1").results
        $all = @($results | ForEach-Object { $_.PSObject.Properties.Value } | ForEach-Object { $_ } | Where-Object pullRequestId)
        if (-not $all) {
            $recent = (Invoke-Ado -TokenVariable $TokenVariable -Uri "$repo/pullrequests?searchCriteria.status=completed&`$top=500&api-version=7.1").value
            $all = @($recent | Where-Object { $_.lastMergeSourceCommit.commitId -eq $worktree.Head })
        }
    }
    $open = $all | Where-Object status -eq 'active' | Select-Object -First 1
    if ($open) { return [pscustomobject]@{ Id = $null; Reason = "pull request $($open.pullRequestId) is open" } }
    $completed = @($all | Where-Object status -eq 'completed')
    if (-not $completed) { return [pscustomobject]@{ Id = $null; Reason = 'no completed pull request' } }
    foreach ($pr in $completed) {
        if ($worktree.Head -eq $pr.lastMergeCommit.commitId -or (Test-Contained $worktree.Path $worktree.Head $pr.lastMergeSourceCommit.commitId)) {
            return [pscustomobject]@{ Id = $pr.pullRequestId; Reason = '' }
        }
    }
    [pscustomobject]@{ Id = $null; Reason = "commits that are not in pull request $($completed[0].pullRequestId)" }
}

function Get-KeepReason($worktree, [string]$gitFolder, [datetime]$lastUse, $info) {
    if (Invoke-Git $worktree.Path @('status', '--porcelain')) { return 'uncommitted changes' }
    foreach ($name in 'MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'BISECT_LOG', 'rebase-merge', 'rebase-apply') {
        if (Test-Path -LiteralPath (Join-Path $gitFolder $name)) { return 'a git operation in progress' }
    }
    if ($info.Links) { return 'links to other folders' }
    $kept = Invoke-Git $worktree.Path @('status', '--porcelain', '--ignored') |
        Where-Object { $_ -like '!! *' } | ForEach-Object { $_.Substring(3).Trim('"') } |
        Where-Object { -not (($_ -split '/') | Where-Object { $_ -in $DisposableName }) } | Select-Object -First 1
    if ($kept) { return "ignored files that may matter ($kept)" }
    if ($lastUse -gt (Get-Date).AddHours(-$MinimumIdleHours)) { return 'used recently' }
    $forward = $worktree.Path -replace '\\', '/'
    if ($processes | Where-Object { $_.Contains($worktree.Path, 'OrdinalIgnoreCase') -or $_.Contains($forward, 'OrdinalIgnoreCase') }) { return 'used by a running program' }
}

function Test-Movable([string]$folder) {
    # Windows refuses to rename a folder that a program works in; git would delete its files first and fail afterwards.
    $probe = "$folder.removing"
    try { [IO.Directory]::Move($folder, $probe) } catch [IO.IOException], [UnauthorizedAccessException] { return $false }
    [IO.Directory]::Move($probe, $folder)
    $true
}

function Format-Size([long]$bytes) { '{0:N1} GB' -f ($bytes / 1GB) }

$lines = [Collections.Generic.List[string]]::new()
$attention = [Collections.Generic.List[string]]::new()
$freed = 0L
$removed = 0
$exit = 0
$processes = @(Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine } | ForEach-Object { $_.CommandLine })

foreach ($repository in Get-ChildItem -LiteralPath $root -Directory -Force | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName '.git') -PathType Container }) {
    try {
        $name = Get-RepositoryName $repository.FullName
        if (-not $name) { continue }
        $worktrees = @(Get-Worktree $repository.FullName | Select-Object -Skip 1)
    }
    catch {
        $lines.Add("ERR: $($repository.Name): $($_.Exception.Message)")
        $exit = 1
        continue
    }
    foreach ($worktree in $worktrees) {
        if ($worktree.Locked -or -not $worktree.Path.StartsWith("$root\", 'OrdinalIgnoreCase') -or -not (Test-Path -LiteralPath $worktree.Path)) { continue }
        $label = $worktree.Path.Substring($root.Length + 1)
        try {
            $gitFolder = (Invoke-Git $worktree.Path @('rev-parse', '--absolute-git-dir')) -replace '/', '\'
            $lastUse = Get-LastUse $worktree $gitFolder
            $info = Get-FolderInfo $worktree.Path
            $size = $info.Bytes
            $reason = Get-KeepReason $worktree $gitFolder $lastUse $info
            if (-not $reason) {
                $pr = Get-MergedPullRequest $name $worktree
                $reason = $pr.Reason
            }
            if (-not $reason) {
                if (-not $PSCmdlet.ShouldProcess($worktree.Path, "Remove worktree, pull request $($pr.Id) is completed, $(Format-Size $size)")) { continue }
                if (Test-Movable $worktree.Path) {
                    Invoke-Git $repository.FullName @('worktree', 'remove', $worktree.Path) | Out-Null
                    $lines.Add("REMOVED: $label, pull request $($pr.Id) is completed, $(Format-Size $size)")
                    $freed += $size
                    $removed++
                    continue
                }
                $reason = 'used by a running program'
            }

            foreach ($cache in Get-ChildItem -LiteralPath $worktree.Path -Directory -Force -Filter '.angular') {
                $cacheInfo = Get-FolderInfo $cache.FullName
                if ($cache.LinkType -or $cacheInfo.Links -or $cacheInfo.Newest -gt (Get-Date).AddDays(-$CacheDays)) { continue }
                & git -C $worktree.Path check-ignore -q "$($cache.Name)/x"
                if ($LASTEXITCODE -ne 0) { continue }
                if (-not $PSCmdlet.ShouldProcess($cache.FullName, "Delete Angular cache, $(Format-Size $cacheInfo.Bytes)")) { continue }
                if (-not (Test-Movable $cache.FullName)) { continue }
                Remove-Item -LiteralPath $cache.FullName -Recurse -Force
                $lines.Add("CACHE: $label\$($cache.Name), $(Format-Size $cacheInfo.Bytes)")
                $freed += $cacheInfo.Bytes
                $size -= $cacheInfo.Bytes
            }

            $days = [int][Math]::Floor(((Get-Date) - $lastUse).TotalDays)
            $line = "${label}: $reason, $(Format-Size $size), last used $days days ago"
            $lines.Add("KEPT: $line")
            if ($days -ge $StaleDays -or $size -ge $LargeGigabytes * 1GB) { $attention.Add($line) }
        }
        catch {
            $lines.Add("ERR: ${label}: $($_.Exception.Message)")
            $exit = 1
        }
    }
}

if (-not $lines.Count) { $lines.Add('OK: nothing to report') }
$lines
if ($Notify -and -not $WhatIfPreference) {
    $errors = @($lines | Where-Object { $_ -like 'ERR:*' })
    if ($freed) { Show-Notification "Worktrees: $(Format-Size $freed) freed" "$removed worktrees removed." }
    if ($attention.Count) { Show-Notification "Old or large worktrees: $($attention.Count)" ($attention -join "`n") }
    if ($errors) { Show-Notification 'Worktree cleanup failed' ($errors -join "`n") }
}
if ($LogPath -and -not $WhatIfPreference) {
    $dir = Split-Path $LogPath -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
    Add-Content -Path $LogPath -Encoding utf8 -Value ($lines | ForEach-Object { "$stamp $_" })
}
exit $exit
