# Tests for scripts/session-start.ps1: the 2.0 output contract.
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File tests\session-start.tests.ps1
# No network needed: every run passes -NoPull; remotes are local bare repos.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$script = Join-Path $PSScriptRoot '..\scripts\session-start.ps1'
$base = Join-Path $env:TEMP ('ssr-test-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force $base | Out-Null
$env:GIT_AUTHOR_NAME = 'test'; $env:GIT_AUTHOR_EMAIL = 'test@example.com'
$env:GIT_COMMITTER_NAME = 'test'; $env:GIT_COMMITTER_EMAIL = 'test@example.com'

$script:failures = 0
function Expect([bool]$ok, [string]$msg) {
    if ($ok) { Write-Output "ok    $msg" } else { Write-Output "FAIL  $msg"; $script:failures++ }
}
function Run([string]$repo) {
    (& powershell -NoProfile -ExecutionPolicy Bypass -File $script -Repo $repo -NoPull 2>&1 | Out-String)
}
function RunPull([string]$repo) { # pulls for real; only against a local bare remote
    (& powershell -NoProfile -ExecutionPolicy Bypass -File $script -Repo $repo 2>&1 | Out-String)
}
function New-Repo([string]$name, [string]$branch = 'main') {
    $r = Join-Path $base $name
    New-Item -ItemType Directory -Force $r | Out-Null
    git -C $r init -q -b $branch
    Set-Content (Join-Path $r 'README.md') 'hello' -Encoding UTF8
    git -C $r add -A; git -C $r commit -q -m 'init'
    return $r
}
function Set-State([string]$repo, [string]$content, [bool]$crlf = $false) {
    $text = if ($crlf) { ($content -replace "`r?`n", "`r`n") } else { ($content -replace "`r?`n", "`n") }
    [IO.File]::WriteAllText((Join-Path $repo 'SESSION_STATE.md'), $text, (New-Object Text.UTF8Encoding $false))
}
$state1x = @"
---
ultima-sessao: 2000-01-01
---
# Estado
## Estado atual
- x
## Pendências
- y
## Próxima sessão
1. z
"@
$state20 = @"
---
last-session: 2000-01-01
last-full-end: 2000-01-01
---
# State
## In progress
## Current state
- x
## Now
1. z
"@

try {
    # clean repo
    $r = New-Repo 'clean'
    $o = Run $r
    Expect ($o -match '(?m)^## Repository — \d{4}-\d{2}-\d{2} \d{2}:\d{2} — host `') 'clean repo: header line'
    Expect ($o -match '(?m)^- Branch: main\s*$') 'clean repo: branch main without ahead/behind'
    Expect ($o -match '- Modified files: clean') 'clean repo: modified files clean'
    Expect ($o -match '- Last commit: [0-9a-f]{7} init') 'clean repo: last commit'
    Expect ($o -match '- Recent commits:\s*\n\s*- [0-9a-f]{7} init') 'clean repo: recent commits'
    Expect ($o -notmatch 'Feature branch') 'clean repo: no feature-branch line'
    Expect ($o -notmatch '1\.x format') 'clean repo without STATE: no legacy line'

    # ahead of remote
    $r = New-Repo 'ahead'
    $bare = Join-Path $base 'ahead.git'
    git clone -q --bare $r $bare
    git -C $r remote add origin $bare
    git -C $r fetch -q origin
    git -C $r branch -q --set-upstream-to=origin/main main
    Set-Content (Join-Path $r 'b.txt') 'b'; git -C $r add -A; git -C $r commit -q -m 'second'
    $o = Run $r
    Expect ($o -match '\*\*1 commit\(s\) ahead of remote\*\*') 'ahead of remote: ahead line'
    Expect ($o -match '- Pull: Not run \(--no-pull\)\.') 'ahead of remote: pull not run with a remote present'

    # no remote
    $r = New-Repo 'noremote'
    Expect ((Run $r) -match '(?m)^- No remote\.') 'no remote: line'

    # not a git folder
    $d = Join-Path $base 'plain'; New-Item -ItemType Directory -Force $d | Out-Null
    $o = Run $d
    Expect ($o -match '- Not a git repository\.') 'not a git folder: line'
    Expect ($o -notmatch '- Branch:') 'not a git folder: stops there'

    # STATE 1.x
    $r = New-Repo 'legacy'; Set-State $r $state1x
    Expect ((Run $r) -match '\*\*STATE in 1\.x format\*\* — migrate before the briefing: see references/adoption\.md\.') 'STATE 1.x: legacy line'

    # STATE 2.0
    $r = New-Repo 'modern'; Set-State $r $state20
    Expect ((Run $r) -notmatch '1\.x format') 'STATE 2.0: no legacy line'
    $r = New-Repo 'modern30'; Set-State $r ($state20 -replace '(?m)^## In progress$', '## WIP')
    Expect ((Run $r) -notmatch '1.x format') 'STATE 3.0 (## WIP): no legacy line'
    $stateEx = (@('---', 'last-session: 2000-01-01', '---', '## In progress', '## Current state', '- x', '## To exercise', '- y — **proof:** z (since 01/01)', '## Now', '1. z') -join "`n")
    $r = New-Repo 'toexercise'; Set-State $r $stateEx
    Expect ((Run $r) -notmatch '1\.x format') 'STATE 2.0 with ## To exercise: no legacy line'
    $r = New-Repo 'legacy-exercitar'; Set-State $r ($state1x + "`n## A exercitar`n- y — **prova:** z (desde 01/01)")
    Expect ((Run $r) -match '\*\*STATE in 1\.x format\*\*') 'STATE 1.4.0 (## A exercitar, no ## In progress): legacy line'

    # commits after last end (ultima-sessao)
    $r = New-Repo 'after-legacy'; Set-State $r $state1x
    $o = Run $r
    Expect ($o -match 'Commits after the last `/session-end` \(2000-01-01\): 1') 'commits after last end: ultima-sessao key'
    Expect ($o -match '(?m)^  - [0-9a-f]{7} init') 'commits after last end: lists the commit'

    # commits after last end (last-session)
    $r = New-Repo 'after-modern'; Set-State $r $state20
    Expect ((Run $r) -match 'Commits after the last `/session-end` \(2000-01-01\): 1') 'commits after last end: last-session key'

    # CRLF state
    $r = New-Repo 'crlf'; Set-State $r $state20 $true
    $o = Run $r
    Expect ($o -notmatch '1\.x format') 'CRLF state: still detected as 2.0'
    Expect ($o -match '\(2000-01-01\)') 'CRLF state: last-session still read'

    # feature branch
    $r = New-Repo 'feature'; git -C $r checkout -q -b feat/x
    $o = Run $r
    Expect ($o -match '(?m)^- Branch: feat/x') 'feature branch: branch name'
    Expect ($o -match 'Feature branch: STATE is owned by `main`; this branch writes only its `## WIP` block and the LOG\.') 'feature branch: ownership line'

    # master as main
    $r = New-Repo 'master' 'master'
    $o = Run $r
    Expect ($o -match '(?m)^- Branch: master\s*$') 'master as main: branch'
    Expect ($o -notmatch 'Feature branch') 'master as main: no feature line'

    # detached HEAD
    $r = New-Repo 'detached'; git -C $r checkout -q --detach
    $o = Run $r
    Expect ($o -match '(?m)^- Branch: \(detached\)') 'detached HEAD: branch line'
    Expect ($o -notmatch 'Feature branch') 'detached HEAD: no feature line'

    # sibling repos (both spellings)
    $sib = New-Repo 'sibling'
    $bt = [char]96
    $r = New-Repo 'withsib'; Set-State $r (@('---', 'last-session: 2000-01-01', '---', ('**Sibling repos:** ' + $bt + $sib + $bt + ' — the other half.'), '## In progress') -join "`n")
    $o = Run $r
    Expect (([regex]::Matches($o, '(?m)^### ')).Count -eq 2) 'sibling repos (Sibling repos:): two blocks'
    Expect ($o -match '(?m)^### sibling') 'sibling repos: sibling block named'
    $r = New-Repo 'withsib-pt'; Set-State $r (@('---', 'ultima-sessao: 2000-01-01', '---', ('**Repos-irmãos:** ' + $bt + $sib + $bt + ' — a outra metade.'), '## Próxima sessão') -join "`n")
    Expect (([regex]::Matches((Run $r), '(?m)^### ')).Count -eq 2) 'sibling repos (Repos-irmãos:): two blocks'

    # worktree (.git is a file there)
    $r = New-Repo 'wt-main'; $wt = Join-Path $base 'wt-feature'
    git -C $r worktree add -q $wt -b feat/wt 2>$null
    $o = Run $wt
    Expect ($o -notmatch 'Not a git repository') 'worktree: recognized as a repo'
    Expect ($o -match '(?m)^- Branch: feat/wt') 'worktree: branch line'
    $r2 = New-Repo 'wt-withsib'; Set-State $r2 (@('---', 'last-session: 2000-01-01', '---', ('**Sibling repos:** ' + $bt + $wt + $bt + ' — a worktree.'), '## In progress') -join "`n")
    Expect (([regex]::Matches((Run $r2), '(?m)^### ')).Count -eq 2) 'worktree as sibling: two blocks'
    $wtd = Join-Path $base 'wt-detached'
    git -C $r worktree add -q --detach $wtd 2>$null
    Expect ((Run $wtd) -match 'Feature branch: STATE is owned by') 'detached worktree: ownership line'

    # behind remote, pull fast-forward, pull diverged (local bare remote, no network)
    $r = New-Repo 'behind'; $bare = Join-Path $base 'behind.git'
    git clone -q --bare $r $bare; git -C $r remote add origin $bare; git -C $r fetch -q origin
    git -C $r branch -q --set-upstream-to=origin/main main
    $other = Join-Path $base 'behind-other'; git clone -q $bare $other
    Set-Content (Join-Path $other 'c.txt') 'c'; git -C $other add -A; git -C $other commit -q -m third; git -C $other push -q origin main
    git -C $r fetch -q origin
    Expect ((Run $r) -match '\*\*1 commit\(s\) behind remote\*\*') 'behind remote: behind line'
    $o = RunPull $r
    Expect ($o -match '(?m)^- Pull: \S') 'pull ff: pull line without leading spaces'
    Expect ($o -notmatch 'Pull failed') 'pull ff: no failure'
    Expect ($o -match '(?m)^- Branch: main\s*$') 'pull ff: up to date after the pull'
    Set-Content (Join-Path $r 'd.txt') 'd'; git -C $r add -A; git -C $r commit -q -m local
    Set-Content (Join-Path $other 'e.txt') 'e'; git -C $other add -A; git -C $other commit -q -m remote2; git -C $other push -q origin main
    $o = RunPull $r
    Expect ($o -match '(?m)^- \*\*Pull failed\*\* — the repo may be out of date: \S') 'pull diverged: failed line'
    Expect ($o -notmatch 'NativeCommandError|CategoryInfo|FullyQualifiedErrorId|caractere') 'pull diverged: no PowerShell error noise'
    Expect ($o -match '(?m)^- Branch: main — \*\*1 commit\(s\) ahead of remote\*\* — \*\*1 commit\(s\) behind remote\*\*') 'pull diverged: ahead and behind'

    # Session files declared elsewhere (STATE and LOG outside the repo)
    $sf = Join-Path $base 'sf-files'; New-Item -ItemType Directory -Force $sf | Out-Null; Set-State $sf $state20
    $sf1 = Join-Path $base 'sf-old'; New-Item -ItemType Directory -Force $sf1 | Out-Null; Set-State $sf1 $state1x
    $bt = [string][char]96
    function Set-Decl([string]$repo, [string]$file, [string]$folder) {
        Set-Content (Join-Path $repo $file) ("# notes`n**Session files:** $bt$folder$bt - personal.") -Encoding UTF8
    }
    $r = New-Repo 'declared'; git -C $r checkout -q -b feat/y; Set-Decl $r 'CLAUDE.local.md' $sf
    $o = Run $r
    Expect ($o -match '(?m)^- Session files: `[^`]+sf-files` \(declared in CLAUDE\.local\.md\)\s*$') 'session files declared: line with the folder and its source'
    Expect ($o -notmatch '1\.x format') 'session files declared: reads the 2.0 STATE in that folder'
    Expect ($o -notmatch 'Feature branch') 'session files declared: no feature-branch line'
    Expect ($o -match 'Commits after the last `/session-end` \(2000-01-01\)') 'session files declared: last-session date comes from that STATE'
    $r = New-Repo 'declared-old'; Set-Decl $r 'CLAUDE.local.md' $sf1
    Expect ((Run $r) -match '\*\*STATE in 1\.x format\*\*') 'session files declared: 1.x STATE there is flagged'
    $r = New-Repo 'declared-md'; Set-Decl $r 'CLAUDE.md' $sf
    Expect ((Run $r) -match 'declared in CLAUDE\.md\)') 'session files declared: CLAUDE.md works'
    $r = New-Repo 'declared-both'; Set-Decl $r 'CLAUDE.md' $sf; Set-Decl $r 'CLAUDE.local.md' $sf1
    $o = Run $r
    Expect (($o -match 'declared in CLAUDE\.local\.md\)') -and ($o -match '1\.x format')) 'session files declared: CLAUDE.local.md wins over CLAUDE.md'
    $r = New-Repo 'declared-missing'; Set-Decl $r 'CLAUDE.local.md' (Join-Path $base 'nope-folder')
    $o = Run $r
    Expect ($o -match '\*\*Session files folder not found:\*\* `[^`]+nope-folder` \(declared in CLAUDE\.local\.md\) — the close will refuse; write nothing in the repo\.') 'session files declared: missing folder is reported'
    Expect ($o -notmatch '1\.x format') 'session files declared: missing folder falls back to the repo root (no STATE there)'

    # missing repo path
    $o = (& powershell -NoProfile -ExecutionPolicy Bypass -File $script -Repo (Join-Path $base 'nope') -NoPull 2>&1 | Out-String)
    Expect ($o -match 'path does not exist') 'missing repo path: message'
    Expect ($LASTEXITCODE -eq 0) 'missing repo path: exit 0'
} finally {
    Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue
}
if ($script:failures -gt 0) { Write-Output "$($script:failures) failure(s)"; exit 1 }
Write-Output 'all green'
