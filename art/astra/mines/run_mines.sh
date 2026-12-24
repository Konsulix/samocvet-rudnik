#!/bin/bash
# Astra's concepts of the Mines screen. She works in an empty folder, read-only: she sees the task and the card, not the project.
cd "$(dirname "$0")"; H=$(pwd -W); W=$(mktemp -d); C=$(ls -t "$LOCALAPPDATA"/OpenAI/Codex/bin/*/codex.exe | head -1)
"$C" exec --skip-git-repo-check -m gpt-6.3-astra -c model_reasoning_effort=high -s read-only -C "$(cygpath -m "$W")" -i "$H/refs/card.png" - < TASK_mines.md > run_log.txt 2>&1
echo "exit $?" >> run_log.txt; S=$(grep -aoE "session id: [0-9a-f-]{36}" run_log.txt | head -1 | cut -d' ' -f3)
mkdir -p drafts; k=1; for f in $(ls -tr ~/.codex/generated_images/$S/*.png 2>/dev/null); do cp "$f" drafts/raw_$k.png; k=$((k+1)); done
echo "session $S pictures $((k-1))"; tail -c 1500 run_log.txt
