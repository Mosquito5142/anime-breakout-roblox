param([int]$ProcId, [string]$Hero, [int]$Round, [int]$MaxSec = 780)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Wake2 {
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, int dx, int dy, uint dwData, UIntPtr dwExtraInfo);
}
"@
$t0 = Get-Date
while ($true) {
  $p = Get-Process -Id $ProcId -ErrorAction SilentlyContinue
  if (-not $p) { break }
  [Wake2]::mouse_event(0x0001, 1, 0, 0, [UIntPtr]::Zero)
  [Wake2]::mouse_event(0x0001, -1, 0, 0, [UIntPtr]::Zero)
  $el = [int]((Get-Date) - $t0).TotalSeconds
  if ($el -gt $MaxSec) { Write-Output ("TIMEOUT_WAIT " + $el + "s"); exit 0 }
  Start-Sleep -Seconds 20
}
$el = [int]((Get-Date) - $t0).TotalSeconds
Write-Output ("DONE_WAIT elapsed=" + $el + "s")
$errPath = "tools\claude_runs\err_" + $Hero + "_r" + $Round + ".txt"
$logPath = "tools\claude_runs\log_" + $Hero + "_r" + $Round + ".json"
if (Test-Path $errPath) {
  $e = Get-Content $errPath -Raw
  if ($e) { Write-Output ("=== ERR ===`n" + $e) }
}
if (Test-Path $logPath) {
  $raw = Get-Content $logPath -Raw
  Write-Output ("LOG_LEN=" + $raw.Length)
  try {
    $j = $raw | ConvertFrom-Json
    Write-Output ("IS_ERROR=" + $j.is_error + " SUBTYPE=" + $j.subtype + " TURNS=" + $j.num_turns + " DUR_MS=" + $j.duration_ms)
    Write-Output ("=== RESULT ===`n" + $j.result)
  } catch {
    Write-Output ("RAW_TAIL=`n" + $raw.Substring([Math]::Max(0, $raw.Length - 1500)))
  }
}
