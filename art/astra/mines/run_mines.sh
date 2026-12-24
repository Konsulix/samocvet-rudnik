#!/bin/bash
# Astra's worked-up looks of the Mines screen. She works in an empty folder with the text and the pictures beside her: no path to the project.
cd "$(dirname "$0")"; W=$(mktemp -d); cp refs/card.png "$W/1_card.png"; cp refs/eight_mines.jpg "$W/2_mines.jpg"; cp refs/draft.jpg "$W/3_draft.jpg"; M=$(cygpath -m "$W"); C=$(ls -t "$LOCALAPPDATA"/OpenAI/Codex/bin/*/codex.exe | head -1)
cp TASK_mines.md "$W/task.txt"; H=$(pwd); cd "$W"
"$C" exec --skip-git-repo-check -m gpt-6.3-astra -c model_reasoning_effort=high -s read-only -C "$M" -i "$M/1_card.png" -i "$M/2_mines.jpg" -i "$M/3_draft.jpg" - < task.txt > "$H/run_log.txt" 2>&1
echo "exit $?" >> "$H/run_log.txt"; cd "$H"; S=$(grep -aoE "session id: [0-9a-f-]{36}" run_log.txt | head -1 | cut -d' ' -f3)
k=1; for f in $(ls -tr ~/.codex/generated_images/$S/*.png 2>/dev/null); do cp "$f" concept_$k.png; k=$((k+1)); done
echo "session $S pictures $((k-1))"; echo "project mentions: $(grep -ac samocvet-rudnik run_log.txt)"
