param([string]$Cfg)
$c = Get-Content $Cfg -Raw -Encoding UTF8 | ConvertFrom-Json
$argStr = ($c.args | ForEach-Object { $a = $_.ToString(); if ($a -match '[\s\"]') { '"' + ($a -replace '"','\"') + '"' } else { $a } }) -join ' '
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $c.exe -ArgumentList $argStr -RedirectStandardOutput $c.out -RedirectStandardError $c.err -PassThru -NoNewWindow
$peak = 0
while (-not $p.HasExited) { try { $p.Refresh(); if ($p.PeakWorkingSet64 -gt $peak) { $peak = $p.PeakWorkingSet64 } } catch {}; Start-Sleep -Milliseconds 25 }
$sw.Stop()
try { $p.Refresh(); if ($p.PeakWorkingSet64 -gt $peak) { $peak = $p.PeakWorkingSet64 } } catch {}
$res = @{ exit = $p.ExitCode; elapsedMs = [int]$sw.ElapsedMilliseconds; peakWSBytes = [int64]$peak }
$res | ConvertTo-Json -Compress | Set-Content -Path $c.result -Encoding UTF8