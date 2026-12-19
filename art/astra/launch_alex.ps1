# Night launcher: waits for the gold run to end, then starts alexandrite with its own budget guard (+4 %) and a kill timer.
$root = "C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees"
$log = "$root\astra-alex\art\astra\launch_alex_log.txt"
$glog = "$root\astra-gold\art\astra\launch_gold_log.txt"
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $log -Append -Encoding utf8 }
Note "waiting for the gold run"
while (-not ((Test-Path $glog) -and (Select-String -Path $glog -Pattern 'gold runner ended|kill timer|not started' -Quiet))) { Start-Sleep 60 }
$w = 0
foreach ($f in Get-ChildItem "$env:USERPROFILE\.codex\sessions" -Recurse -Filter *.jsonl | Where-Object { $_.LastWriteTime -gt (Get-Date).AddHours(-3) }) {
    $fs = [IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite'); $n = [Math]::Min(3MB, $fs.Length); $fs.Seek(-$n, 'End') | Out-Null
    $b = New-Object byte[] $n; $fs.Read($b, 0, $n) | Out-Null; $fs.Close()
    foreach ($m in [regex]::Matches([Text.Encoding]::UTF8.GetString($b), '"used_percent":\s*([\d.]+),\s*"window_minutes":\s*10080')) { $v = [double]$m.Groups[1].Value; if ($v -gt $w) { $w = $v } }
}
Note "weekly now $w %"
if ($w -ge 48) { Note "weekly too high, alexandrite not started"; exit }
$r = Start-Process powershell -ArgumentList "-ExecutionPolicy","Bypass","-File","`"$root\astra-alex\art\astra\run_alex.ps1`"" -WindowStyle Hidden -PassThru
Note "alex runner $($r.Id)"
Start-Sleep 15
Start-Process powershell -ArgumentList "-ExecutionPolicy","Bypass","-File","`"$root\astra\art\astra\budget_all.ps1`"","$([int][Math]::Floor($w))","4",$r.Id -WindowStyle Hidden
$t = (Get-Date).AddMinutes(110)
while ((Get-Date) -lt $t) { if (-not (Get-Process -Id $r.Id -ErrorAction SilentlyContinue)) { Note "alex runner ended"; exit }; Start-Sleep 30 }
Stop-Process -Id $r.Id -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='codex.exe'" | Where-Object { $_.CommandLine -like '*exec*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Note "alex stopped by the kill timer"
