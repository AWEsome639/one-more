# Guarded build: normal build when RAM is plenty, constrained build when tight.
# Usage:
#   powershell -ExecutionPolicy Bypass -File tools\build_when_free.ps1 -Tag 165
#   ... -DryRun    # print the chosen mode only, build nothing
param(
  [int]$MinFreeMB = 2500,
  [string]$Tag = 'next',
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$os = Get-CimInstance Win32_OperatingSystem
$freeMB = [math]::Round($os.FreePhysicalMemory / 1KB)
Write-Host ("free={0} MB, normal-build threshold={1} MB" -f $freeMB, $MinFreeMB)

$constrained = $freeMB -lt $MinFreeMB
$mode = if ($constrained) { 'CONSTRAINED (max-workers=1, heap 1024)' } else { 'NORMAL' }
Write-Host ("mode: {0}" -f $mode)
if ($DryRun) { exit 0 }

Get-Process node, Emulator -ErrorAction SilentlyContinue | Stop-Process -Force
$D = 'C:\Program Files\Huawei\DevEco Studio'
$env:DEVECO_CLI_CLT_PATH = $D
$env:DEVECO_SDK_HOME = "$D\sdk"
$env:JAVA_HOME = "$D\jbr"
$env:Path = "$D\bin;$D\jbr\bin;$D\tools\ohpm\bin;$D\tools\hvigor\bin;$D\tools\node;$D\sdk\default\openharmony\toolchains;$env:Path"

if ($constrained) {
  # RC164 was built this way at ~500 MB free: compile 42m45s, total 45m03s, BUILD SUCCESSFUL
  $env:NODE_OPTIONS = '--max-old-space-size=1024'
  & "$D\tools\hvigor\bin\hvigorw.bat" --no-daemon --max-workers=1 assembleHap
} else {
  Remove-Item Env:\NODE_OPTIONS -ErrorAction SilentlyContinue
  & "$D\tools\hvigor\bin\hvigorw.bat" --no-daemon assembleHap
}
if ($LASTEXITCODE -ne 0) { Write-Host 'BUILD FAILED'; exit 1 }

$hap = Get-ChildItem 'entry\build\default\outputs\default' -Filter 'entry-default-signed.hap' |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $hap) { Write-Host 'NO HAP'; exit 1 }
$dest = Join-Path $root ("release\onemore-2.1.0-rc{0}-debug-signed.hap" -f $Tag)
Copy-Item $hap.FullName $dest -Force
$hash = (Get-FileHash $dest -Algorithm SHA256).Hash
Write-Host ("OK {0} bytes={1} sha256={2}" -f $dest, (Get-Item $dest).Length, $hash)
