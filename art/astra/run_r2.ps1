# Round 2: the same Astra session continues with art/astra/TASK2.md.
#   powershell -ExecutionPolicy Bypass -File art/astra/run_r2.ps1
$p = (Get-AppxPackage OpenAI.Codex).InstallLocation
$c = "$p\app\resources\codex.exe"
$w = Split-Path (Split-Path $PSScriptRoot)
$log = Join-Path $PSScriptRoot 'r2_log.txt'
$sid = '01a280f5-6d34-7a53-be98-81747031ca42'
$msg = 'New round. Read art/astra/TASK2.md and carry it out, on your own, in its order. The 07:30 stop time of TASK.md no longer applies: work until TASK2 is done or your usage limit ends. Keep REPORT.md current after every step. Do not ask questions.'
"start $(Get-Date)" | Out-File $log -Encoding utf8
"" | Set-Location $w; & $c --search exec resume $sid $msg -m gpt-6.3-astra -c model_reasoning_effort=persistent --dangerously-bypass-approvals-and-sandbox `
    -o (Join-Path $PSScriptRoot 'last_message_r2.txt') 2>&1 | ForEach-Object { "$_" } | Out-File $log -Append -Encoding utf8
"end $(Get-Date)" | Out-File $log -Append -Encoding utf8
