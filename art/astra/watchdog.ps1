# Night watchdog v2: resumes Astra's Codex session until the deadline.
# - waits for run_night.ps1 (if still running) to end;
# - a run that hit the ChatGPT usage limit ("try again at 2:15 AM"): sleeps until then (+3 min), then resumes;
# - a run that ended for another reason before the deadline: resumes (at most 6 such resumes).
#   powershell -File art/astra/watchdog.ps1 <session id>
param([string]$sid)
$p = (Get-AppxPackage OpenAI.Codex).InstallLocation
$c = "$p\app\resources\codex.exe"
$w = Split-Path (Split-Path $PSScriptRoot)
$wlog = Join-Path $PSScriptRoot 'watchdog_log.txt'
Set-Location $w
$deadline = (Get-Date).Date.AddDays($(if ((Get-Date).Hour -ge 12) { 1 } else { 0 })).AddHours(6).AddMinutes(45)
$msg = 'Your run was interrupted (usage limit or an error) before the hard stop (07:30). Re-read art/astra/TASK.md and art/astra/PROGRESS.md. Work economically: fewer, more decisive loops. If something is unfinished (the second specimen, own.gd, the final sheets, REPORT.md), do that first. If everything is done, polish both specimens (beauty, surprise, variety), commit after each loop, and keep art/astra/REPORT.md up to date at all times so that it is valid whenever you are stopped. Do not ask questions.'
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $wlog -Append -Encoding utf8 }

function Wait-Limit([string]$text) {
    $m = [regex]::Match($text, 'try again at (\d{1,2}):(\d{2})\s*(AM|PM)')
    if (-not $m.Success) { return $false }
    $h = [int]$m.Groups[1].Value % 12
    if ($m.Groups[3].Value -eq 'PM') { $h += 12 }
    $at = (Get-Date).Date.AddHours($h).AddMinutes([int]$m.Groups[2].Value + 3)
    if ($at -lt (Get-Date)) { $at = $at.AddDays(1) }
    Note "usage limit: sleeping until $at"
    if ($at -ge $deadline) { Note "limit resets after the deadline: stopping"; exit }
    while ((Get-Date) -lt $at) { Start-Sleep -Seconds 60 }
    return $true
}

Note "watchdog v2, session $sid, deadline $deadline"
$runner = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*run_night.ps1*' })
foreach ($r in $runner) { Note "waiting for run_night pid $($r.ProcessId)"; Wait-Process -Id $r.ProcessId -ErrorAction SilentlyContinue }
# the first run's end: did it hit the limit? (its log is half UTF-16: read both ways)
$raw = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'codex_log.txt'))
$tail = [Text.Encoding]::Unicode.GetString($raw, [Math]::Max(0, $raw.Length - 8000) -band -2, [Math]::Min(8000, $raw.Length) -band -2)
$tail += [Text.Encoding]::Unicode.GetString($raw, [Math]::Max(1, $raw.Length - 8001), [Math]::Min(8000, $raw.Length - 1) -band -2)
$tail += [Text.Encoding]::UTF8.GetString($raw, [Math]::Max(0, $raw.Length - 8000), [Math]::Min(8000, $raw.Length))
[void](Wait-Limit $tail)

$other = 0
$n = 0
while ((Get-Date) -lt $deadline -and $other -lt 6) {
    $n++
    $out = Join-Path $PSScriptRoot "resume_$n.txt"
    Note "resume $n"
    "" | & $c --search exec resume $sid $msg -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
        -o (Join-Path $PSScriptRoot 'last_message.txt') 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    Note "resume $n ended"
    $text = Get-Content $out -Raw -Encoding utf8
    if (-not (Wait-Limit $text)) { $other++; Start-Sleep -Seconds 60 }
}
Note "done"
