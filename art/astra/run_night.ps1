# The overnight run: GPT-6.3 Astra in persistent mode on art/astra/TASK.md (branch astra).
#   powershell -ExecutionPolicy Bypass -File art/astra/run_night.ps1
$p = (Get-AppxPackage OpenAI.Codex).InstallLocation
$c = "$p\app\resources\codex.exe"
$w = Split-Path (Split-Path $PSScriptRoot)
$log = Join-Path $PSScriptRoot 'codex_log.txt'
$msg = 'Read art/astra/TASK.md and carry out the task completely, on your own, until it is done or the hard stop time. Do not ask questions.'
"start $(Get-Date)" | Out-File $log -Encoding utf8
"" | & $c exec -C $w -m gpt-6.3-astra -c model_reasoning_effort=persistent --search --dangerously-bypass-approvals-and-sandbox `
    -o (Join-Path $PSScriptRoot 'last_message.txt') $msg 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $log -Append
"end $(Get-Date)" | Out-File $log -Append -Encoding utf8
