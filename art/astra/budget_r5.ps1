# Round 5 budget guard: stops Astra when the WEEKLY Codex limit has grown by $cap points since the start.
#   powershell -File art/astra/budget_r5.ps1 <runner pid> [cap]
param([int]$runner, [double]$cap = 8)
$f = Join-Path $env:USERPROFILE '.codex\sessions\2026\12\17\rollout-2026-12-17T19-40-26-01a2854e-3b59-7710-933e-818b4b6d9953.jsonl'
$log = Join-Path $PSScriptRoot 'r5_budget.txt'
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $log -Append -Encoding utf8 }
function Weekly {
    $fs = [IO.File]::Open($f, 'Open', 'Read', 'ReadWrite')
    $n = [Math]::Min(3000000, $fs.Length); [void]$fs.Seek(-$n, 'End')
    $buf = New-Object byte[] $n; [void]$fs.Read($buf, 0, $n); $fs.Close()
    $m = [regex]::Matches([Text.Encoding]::UTF8.GetString($buf), '"used_percent":([0-9.]+),"window_minutes":(\d+)')
    for ($i = $m.Count - 1; $i -ge 0; $i--) { if ([int]$m[$i].Groups[2].Value -ge 10000) { return [double]$m[$i].Groups[1].Value } }
    return -1
}
$base = Weekly
Note "start: weekly $base %, stop at +$cap"
while (Get-Process -Id $runner -ErrorAction SilentlyContinue) {
    Start-Sleep -Seconds 30
    $w = Weekly
    if ($w -ge 0 -and $w - $base -ge $cap) {
        Note "weekly $w % (+$($w - $base)): stopping Astra"
        Stop-Process -Id $runner -Force -ErrorAction SilentlyContinue
        Get-CimInstance Win32_Process -Filter "Name='codex.exe'" | Where-Object { $_.CommandLine -like '*exec*' } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        break
    }
}
Note "end: weekly $(Weekly) %"
