# Round 3: the same Astra session on art/astra/TASK3.md; waits out the ChatGPT usage limit and goes on, until 23:00.
#   powershell -ExecutionPolicy Bypass -File art/astra/run_r3.ps1
$p = (Get-AppxPackage OpenAI.Codex).InstallLocation
$c = "$p\app\resources\codex.exe"
$w = Split-Path (Split-Path $PSScriptRoot)
$wlog = Join-Path $PSScriptRoot 'r3_log.txt'
$sid = '01a280f5-6d34-7a53-be98-81747031ca42'
Set-Location $w
$deadline = (Get-Date).Date.AddHours(23)
$first = 'New round. Read art/astra/TASK3.md and carry it out, on your own, in its order. Work until TASK3 is done or your usage limit ends. Keep REPORT.md current after every step. Do not ask questions.'
$again = 'Your round 3 run was interrupted by the usage limit. Re-read art/astra/TASK3.md and the round 3 part of REPORT.md, then finish what is left, in order. Keep REPORT.md current. Do not ask questions.'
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
$msg = $(if ($args -contains 'again') { $again } else { $first })
for ($n = 1; $n -le 4; $n++) {
    $out = Join-Path $PSScriptRoot "r3_run_$n.txt"
    Note "run $n"
    "" | & $c --search exec resume $sid $msg -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
        -o (Join-Path $PSScriptRoot 'last_message_r3.txt') 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    Note "run $n ended"
    $text = Get-Content $out -Raw -Encoding utf8
    if (-not (Wait-Limit $text)) { break }
    $msg = $again
}
Note "done"
