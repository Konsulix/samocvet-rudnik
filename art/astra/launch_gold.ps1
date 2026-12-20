# Night launcher: waits for the quartz and smoky fix-ups and the amethyst run to end, then starts gold with its own budget guard (+4 %) and a kill timer.
$root = "C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees"
$log = "$root\astra-gold\art\astra\launch_gold_log.txt"
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $log -Append -Encoding utf8 }
Note "waiting for 24752, 42584, 20224"
while (Get-Process -Id 24752,42584,20224 -ErrorAction SilentlyContinue) { Start-Sleep 30 }
$w = 0
foreach ($f in Get-ChildItem "$env:USERPROFILE\.codex\sessions" -Recurse -Filter *.jsonl | Where-Object { $_.LastWriteTime -gt (Get-Date).AddHours(-3) }) {
    $fs = [IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite'); $n = [Math]::Min(3MB, $fs.Length); $fs.Seek(-$n, 'End') | Out-Null
    $b = New-Object byte[] $n; $fs.Read($b, 0, $n) | Out-Null; $fs.Close()
    foreach ($m in [regex]::Matches([Text.Encoding]::UTF8.GetString($b), '"used_percent":\s*([\d.]+),\s*"window_minutes":\s*10080')) { $v = [double]$m.Groups[1].Value; if ($v -gt $w) { $w = $v } }
}
Note "weekly now $w %"
if ($w -ge 48) { Note "weekly too high, gold not started"; exit }
$r = Start-Process powershell -ArgumentList "-ExecutionPolicy","Bypass","-File","`"$root\astra-gold\art\astra\run_gold.ps1`"" -WindowStyle Hidden -PassThru
Note "gold runner $($r.Id)"
Start-Sleep 15
Start-Process powershell -ArgumentList "-ExecutionPolicy","Bypass","-File","`"$root\astra\art\astra\budget_all.ps1`"","$([int][Math]::Floor($w))","4",$r.Id -WindowStyle Hidden
$t = (Get-Date).AddMinutes(110)
while ((Get-Date) -lt $t) { if (-not (Get-Process -Id $r.Id -ErrorAction SilentlyContinue)) { Note "gold runner ended"; exit }; Start-Sleep 30 }
Stop-Process -Id $r.Id -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='codex.exe'" | Where-Object { $_.CommandLine -like '*exec*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Note "gold stopped by the kill timer"
