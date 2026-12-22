# A species iteration: a FRESH Codex session, reasoning effort "persistent" (she keeps improving until she is done), one TASK.
#   powershell -ExecutionPolicy Bypass -File art/astra/run_species.ps1 <TASK file, e.g. art/astra/TASK6d.md> <log name> [deadline hour]
# Run it from the worktree the task is for (its art/astra folder); waits out a usage limit and resumes until the deadline.
param([string]$task, [string]$name, [int]$until = 22)
$w = Split-Path (Split-Path $PSScriptRoot)
$wlog = Join-Path $PSScriptRoot "$name`_log.txt"
$last = Join-Path $PSScriptRoot "last_message_$name.txt"
Set-Location $w
$deadline = (Get-Date).Date.AddHours($until)
if ($deadline -le (Get-Date)) { $deadline = $deadline.AddDays(1) }   # (an hour already past today: tomorrow)
$first = "Read $task and do exactly what it asks, on your own, then stop. Do not ask questions."
$again = "You were interrupted by the usage limit. Re-read $task and finish what is left, then stop. Do not ask questions."
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $wlog -Append -Encoding utf8 }
function Wait-Limit([string]$text) {
    $m = [regex]::Match($text, 'try again at (?:[A-Za-z]+ \d+[a-z]*, \d{4} )?(\d{1,2}):(\d{2})\s*(AM|PM)')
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
Note "start $task, deadline $deadline"
$sid = ''
for ($n = 1; $n -le 6; $n++) {
    $out = Join-Path $PSScriptRoot "$name`_run_$n.txt"
    $c = (Get-AppxPackage OpenAI.Codex).InstallLocation + '\app\resources\codex.exe'
    Note "run $n"
    if ($sid -eq '') {
        "" | & $c --search exec -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
            -o $last $first 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    } else {
        "" | & $c --search exec resume $sid $again -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
            -o $last 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    }
    Note "run $n ended"
    $text = "$(Get-Content $out -Raw -Encoding utf8 -ErrorAction SilentlyContinue)"
    if ($sid -eq '') { $s = [regex]::Match($text, 'session id:\s*([0-9a-f\-]{36})'); if ($s.Success) { $sid = $s.Groups[1].Value; Note "session $sid" } }
    if ((Get-Date) -ge $deadline) { Note "deadline"; break }
    if (-not (Wait-Limit $text)) { break }
}
Note "done"
