# One persistent session, once: no waiting for a limit, no resuming by itself.
#   powershell -ExecutionPolicy Bypass -File art/astra/run_once.ps1 <TASK file> <log name> [session id to resume]
param([string]$task, [string]$name, [string]$sid = '')
$w = Split-Path (Split-Path $PSScriptRoot)
$wlog = Join-Path $PSScriptRoot "$name`_log.txt"
$last = Join-Path $PSScriptRoot "last_message_$name.txt"
$out = Join-Path $PSScriptRoot "$name`_run.txt"
Set-Location $w
$c = (Get-AppxPackage OpenAI.Codex).InstallLocation + '\app\resources\codex.exe'
$first = "Read $task and do exactly what it asks, on your own, then stop. Do not ask questions."
function Note([string]$t) { "$(Get-Date -Format 'HH:mm:ss') $t" | Out-File $wlog -Append -Encoding utf8 }
Note "start $task $sid"
$opt = @('-m', 'gpt-6.3-astra', '-c', 'model_reasoning_effort=persistent', '--dangerously-bypass-approvals-and-sandbox', '-o', $last)
if ($sid -eq '') { "" | & $c --search exec @opt $first 2>&1 | ForEach-Object { "$_" } | Out-File $out -Encoding utf8 }
else { "" | & $c --search exec resume $sid $first @opt 2>&1 | ForEach-Object { "$_" } | Out-File $out -Append -Encoding utf8 }
Note "done"
