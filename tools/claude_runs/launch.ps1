param([string]$Hero, [int]$Round)
$R0 = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path  # repo root on any PC
$root = Join-Path $env:LOCALAPPDATA "Claude-Data"  # newest claude.exe under here
$found = Get-ChildItem $root -Recurse -Filter "claude.exe" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $found) { Write-Output "NO CLAUDE.EXE under $root"; exit 1 }
$exe = $found.FullName
$cr = Join-Path $R0 "tools\claude_runs"
$brief = Join-Path $cr ("brief_" + $Hero + "_r" + $Round + ".txt")
$log = Join-Path $cr ("log_" + $Hero + "_r" + $Round + ".json")
$err = Join-Path $cr ("err_" + $Hero + "_r" + $Round + ".txt")
if (-not (Test-Path $brief)) { Write-Output "NO BRIEF $brief"; exit 1 }
$args2 = @("-p", "--model", "claude-opus-5-6", "--dangerously-skip-permissions", "--output-format", "json")
if ($Round -gt 1) {
  $prev = Join-Path $cr ("log_" + $Hero + "_r" + ($Round-1) + ".json")
  $b = [IO.File]::ReadAllBytes($prev)
  $t = if ($b[1] -eq 0) { [Text.Encoding]::Unicode.GetString($b) } else { [Text.Encoding]::UTF8.GetString($b) }
  $sid = ($t | ConvertFrom-Json).session_id
  if ($sid) { $args2 += @("--resume", $sid) }
}
$p = Start-Process -FilePath $exe -ArgumentList $args2 -WorkingDirectory $R0 -RedirectStandardInput $brief -RedirectStandardOutput $log -RedirectStandardError $err -WindowStyle Hidden -PassThru
Write-Output ("STARTED pid=" + $p.Id + " exe=" + $exe + " args=" + ($args2 -join " "))
