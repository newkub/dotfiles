# Daily dotfiles backup: checkpoint tracked files, secret-scan, push to
# github.com:newkub/dotfiles. Scheduled via Task Scheduler ("Dotfiles Daily Backup").
$ErrorActionPreference = 'Continue'
$logDir = Join-Path $env:LOCALAPPDATA 'dotfiles-backup'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'backup.log'
$env:PATH = "$env:USERPROFILE\scoop\shims;$env:USERPROFILE\.local\bin;$env:PATH"

"===== Dotfiles backup $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =====" | Tee-Object -FilePath $log -Append

# Rotate log at ~1 MB
if ((Test-Path $log) -and (Get-Item $log).Length -gt 1MB) {
    Move-Item $log "$log.old" -Force
}

& mise dot save 2>&1 | Tee-Object -FilePath $log -Append
if ($LASTEXITCODE -ne 0) {
    "[backup] FAILED: mise dot save exited $LASTEXITCODE" | Tee-Object -FilePath $log -Append
    exit $LASTEXITCODE
}

& mise run dotfiles:sync 2>&1 | Tee-Object -FilePath $log -Append
$code = $LASTEXITCODE
if ($code -eq 0) {
    "[backup] OK - synced to origin" | Tee-Object -FilePath $log -Append
} else {
    "[backup] FAILED: dotfiles:sync exited $code (gitleaks block or sync error - see log)" | Tee-Object -FilePath $log -Append
}

# D:\harness is its own git repo with a GitHub remote — push keeps the off-machine
# copy current. Non-fatal: a dirty tree or offline run must not fail dotfiles backup.
& git -C D:\harness push 2>&1 | Tee-Object -FilePath $log -Append
if ($LASTEXITCODE -eq 0) {
    "[backup] harness pushed to origin" | Tee-Object -FilePath $log -Append
} else {
    "[backup] WARN: harness push exited $LASTEXITCODE (nothing to push or offline)" | Tee-Object -FilePath $log -Append
}

# .agents/ is gitignored on main by contract — durable subdirs (plan/report/design/
# journal.md) are snapshotted to the agents-state branch via a temp worktree so the
# main checkout and its dirty tree are never touched. Non-fatal.
$agentsWt = Join-Path $env:TEMP 'harness-agents-state'
& git -C D:\harness worktree remove $agentsWt --force 2>$null | Out-Null
& git -C D:\harness worktree add $agentsWt agents-state 2>&1 | Tee-Object -FilePath $log -Append
if ($LASTEXITCODE -eq 0) {
    $dst = Join-Path $agentsWt '.agents'
    New-Item -ItemType Directory -Force -Path $dst | Out-Null
    foreach ($d in 'plan','report','design') {
        $src = "D:\harness\.agents\$d"
        if (Test-Path $src) { Copy-Item $src $dst -Recurse -Force }
    }
    $jm = 'D:\harness\.agents\journal.md'
    if (Test-Path $jm) { Copy-Item $jm $dst -Force }
    # D:\TODO.md is the durable work queue outside any repo — snapshot it too
    $todo = 'D:\TODO.md'
    if (Test-Path $todo) { Copy-Item $todo (Join-Path $agentsWt 'TODO.md') -Force }
    Push-Location $agentsWt
    & git add -f .agents 2>&1 | Out-Null
    if (Test-Path (Join-Path $agentsWt 'TODO.md')) { & git add -f TODO.md 2>&1 | Out-Null }
    & git -c user.name='Devin' -c user.email='158243242+devin-ai-integration[bot]@users.noreply.github.com' commit -m 'chore: snapshot .agents durable state' 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        & git push 2>&1 | Tee-Object -FilePath $log -Append
        "[backup] agents-state snapshot pushed" | Tee-Object -FilePath $log -Append
    } else {
        "[backup] agents-state: no changes" | Tee-Object -FilePath $log -Append
    }
    Pop-Location
    & git -C D:\harness worktree remove $agentsWt --force 2>$null | Out-Null
} else {
    "[backup] WARN: agents-state worktree failed" | Tee-Object -FilePath $log -Append
}
"===== Finished $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') =====`n" | Tee-Object -FilePath $log -Append
exit $code
