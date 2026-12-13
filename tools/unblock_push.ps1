#!/usr/bin/env pwsh
<#
.SYNOPSIS
  Unblock the GitHub push: check credentials, push the unpushed commits, verify remote.

.DESCRIPTION
  When the GitHub token is dead (git push 401 / gh auth status invalid), this script:
    1. read-only probe (local HEAD vs remote main);
    2. read GITHUB_TOKEN from ~/.dsh/.credentials.yaml and verify it against the API;
    3. token valid => push with a one-shot auth header, then re-read remote;
    4. token invalid => print exact recovery steps and exit 2 (writes no credentials).
  -CheckOnly probes without pushing.

.EXAMPLE
  powershell -File tools/unblock_push.ps1 -CheckOnly
  powershell -File tools/unblock_push.ps1
#>
param(
  [switch]$CheckOnly,
  [string]$RepoUrl = 'https://github.com/AWEsome639/one-more.git'
)
$ErrorActionPreference = 'Stop'
$git = 'C:\Program Files\Git\cmd\git.exe'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Get-CredToken {
  $p = Join-Path $env:USERPROFILE '.dsh\.credentials.yaml'
  if (-not (Test-Path $p)) { return '' }
  $line = Select-String -Path $p -Pattern '^\s*GITHUB_TOKEN\s*:\s*(\S+)\s*$' | Select-Object -First 1
  if (-not $line) { return '' }
  return ($line.Matches[0].Groups[1].Value).Trim('"').Trim("'")
}

function Test-Token([string]$tok) {
  if (-not $tok) { return $false }
  $headers = @{ Authorization = "token $tok"; 'User-Agent' = 'onemore-unblock' }
  try {
    $r = Invoke-WebRequest -Uri 'https://api.github.com/user' -Headers $headers -UseBasicParsing -TimeoutSec 20
    return ($r.StatusCode -eq 200)
  } catch { return $false }
}

Write-Host '=== 1) local vs remote ===' -ForegroundColor Cyan
$local = (& $git rev-parse HEAD).Trim()
$remoteRef = (& $git ls-remote $RepoUrl 'refs/heads/main' 2>$null) -join ''
$remote = if ($remoteRef) { ($remoteRef -split '\s+')[0] } else { '(unreadable)' }
Write-Host "local  = $local"
Write-Host "remote = $remote"
if ($remote -eq $local) { Write-Host '[OK] in sync, nothing to push' -ForegroundColor Green; exit 0 }

Write-Host '=== 2) token check ===' -ForegroundColor Cyan
$tok = Get-CredToken
if (-not $tok) { Write-Host 'GITHUB_TOKEN: missing' } else { Write-Host ("GITHUB_TOKEN: present (" + $tok.Length + " chars)") }
$ok = Test-Token $tok
Write-Host ("token status: " + $(if ($ok) { 'valid' } else { 'invalid (401)' }))

if ($CheckOnly) { exit $(if ($ok) { 0 } else { 2 }) }

if (-not $ok) {
  Write-Host ''
  Write-Host '[FAIL] cannot push: GitHub token invalid. Two ways to recover:' -ForegroundColor Yellow
  Write-Host '  A) create a classic PAT with repo scope, put it into ~/.dsh/.credentials.yaml as GITHUB_TOKEN, rerun this script;'
  Write-Host '  B) run "gh auth login" on this machine, then rerun this script.'
  exit 2
}

Write-Host '=== 3) push ===' -ForegroundColor Cyan
$env:GIT_TERMINAL_PROMPT = '0'
$b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$tok"))
& $git -c "http.extraheader=AUTHORIZATION: basic $b64" push $RepoUrl main
if ($LASTEXITCODE -ne 0) { Write-Host '[FAIL] push rejected (repo write scope?)' -ForegroundColor Red; exit 3 }

Write-Host '=== 4) verify remote ===' -ForegroundColor Cyan
$after = ((& $git ls-remote $RepoUrl 'refs/heads/main') -split '\s+')[0]
Write-Host "remote after = $after"
if ($after -eq $local) { Write-Host '[OK] remote matches local' -ForegroundColor Green; exit 0 }
Write-Host '[FAIL] remote still differs' -ForegroundColor Red
exit 4
