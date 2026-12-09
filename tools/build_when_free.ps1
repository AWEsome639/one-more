# Guarded build: skip when free RAM is low, so hvigor does not stall
# Usage: powershell -ExecutionPolicy Bypass -File tools\build_when_free.ps1 [-MinFreeMB 2500]
param(
  [int]$MinFreeMB = 2500,
  [string]$Tag = 'next'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$os = Get-CimInstance Win32_OperatingSystem
$freeMB = [math]::Round($os.FreePhysicalMemory / 1KB)
Write-Host ("free={0} MB, need>={1} MB" -f $freeMB, $MinFreeMB)
if ($freeMB -lt $MinFreeMB) {
  Write-Host 'SKIP: not enough free RAM for hvigor (it stalled 45min at 342 MB before)'
  exit 0
}

Get-Process node, Emulator -ErrorAction SilentlyContinue | Stop-Process -Force
powershell -ExecutionPolicy Bypass -File (Join-Path $root 'build-win.ps1')
if ($LASTEXITCODE -ne 0) { Write-Host 'BUILD FAILED'; exit 1 }

$hap = Get-ChildItem 'entry\build\default\outputs\default' -Filter 'entry-default-signed.hap' |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $hap) { Write-Host 'NO HAP'; exit 1 }
$dest = Join-Path $root ("release\onemore-2.1.0-rc{0}-debug-signed.hap" -f $Tag)
Copy-Item $hap.FullName $dest -Force
$hash = (Get-FileHash $dest -Algorithm SHA256).Hash
Write-Host ("OK {0} bytes={1} sha256={2}" -f $dest, (Get-Item $dest).Length, $hash)
$os2 = Get-CimInstance Win32_OperatingSystem
Write-Host ("free_after={0} MB" -f [math]::Round($os2.FreePhysicalMemory / 1KB))
