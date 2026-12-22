# waits for Astra's session <name> and stops that very session at 97% of the week or after <minutes>: bash art/astra/guard.sh <name> <minutes>
D="$PWD/art/astra"; N=$1; T0=$(date +%s); sleep 40
until grep -q " done" "$D/${N}_log.txt"; do
sid=$(grep -ohE "session id: [0-9a-f-]{36}" "$D/${N}_run_1.txt" 2>/dev/null | head -1 | cut -d' ' -f3)
f=$(ls ~/.codex/sessions/2026/12/*/*$sid.jsonl 2>/dev/null | head -1); u=""
[ -n "$sid" ] && [ -n "$f" ] && u=$(grep -o '"primary":{"used_percent":[0-9.]*' "$f" | tail -1 | grep -oE '[0-9.]+$')
echo "$(date +%T) $u" >> "$D/${N}_usage.txt"
if { [ -n "$u" ] && [ "${u%.*}" -ge 97 ]; } || [ $(( $(date +%s)-T0 )) -gt $(( $2*60 )) ]; then
powershell -c "Get-CimInstance Win32_Process -Filter \"Name='codex.exe'\" | ? { \$_.CommandLine -match 'TASK_$N.md' } | % { Stop-Process -Id \$_.ProcessId -Force }"; echo "STOPPED at $u"; break; fi
sleep 40; done; tail -1 "$D/${N}_usage.txt"
