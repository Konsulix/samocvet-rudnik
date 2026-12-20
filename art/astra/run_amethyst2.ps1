# Amethyst, first free iteration: a FRESH Astra session on art/astra/TASK_amethyst2.md, branch astra-amethyst; waits out the ChatGPT usage limit and resumes, until 07:30.
#   powershell -ExecutionPolicy Bypass -File art/astra/run_r4.ps1
$p = (Get-AppxPackage OpenAI.Codex).InstallLocation
$c = "$p\app\resources\codex.exe"
$w = Split-Path (Split-Path $PSScriptRoot)
$wlog = Join-Path $PSScriptRoot 'amethyst2_log.txt'
$last = Join-Path $PSScriptRoot 'last_message_amethyst.txt'
Set-Location $w
$deadline = (Get-Date).Date.AddDays(1).AddMinutes(15)
$first = 'Read art/astra/TASK.md, art/astra/TASK_amethyst2.md, and carry out TASK_amethyst2 completely, on your own, until it is done or 00:15. Work on branch astra-amethyst. Keep REPORT_amethyst2.md current after every step. Do not ask questions.'
$again = 'Your amethyst round run was interrupted by the usage limit. Re-read art/astra/TASK_amethyst2.md and REPORT_amethyst2.md, then go on with what is left, in order, until done or 00:15. Keep REPORT_amethyst2.md current. Do not ask questions.'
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
Note "start, deadline $deadline, session [$($args -join ' ')]"
$sid = $(if ($args.Count -gt 0) { $args[0] } else { '' })
for ($n = 1; $n -le 14; $n++) {
    $out = Join-Path $PSScriptRoot "amethyst2_run_$n.txt"
    Note "run $n"
    $c = (Get-AppxPackage OpenAI.Codex).InstallLocation + '\app\resources\codex.exe'
    if ($sid -eq '') {
        "" | & $c --search exec -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
            -o $last $first 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    } else {
        "" | & $c --search exec resume $sid $again -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
            -o $last 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8
    }
    Note "run $n ended"
    $text = "$(Get-Content $out -Raw -Encoding utf8 -ErrorAction SilentlyContinue)"
    if ($text -eq '') { Note "no output (codex did not start?)" }
    if ($sid -eq '') {
        $s = [regex]::Match($text, 'session id:\s*([0-9a-f\-]{36})')
        if ($s.Success) { $sid = $s.Groups[1].Value; Note "session $sid" } else { Note "no session id: stopping"; break }
    }
    if ((Get-Date) -ge $deadline) { Note "deadline"; break }
    if (-not (Wait-Limit $text)) { break }
}
Note "done"
