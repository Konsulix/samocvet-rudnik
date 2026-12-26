#!/bin/bash
# Rooms for the cabinet by Astra (Codex, $imagegen):  bash gen_room.sh <task.md> <out dir> [reference.jpg ...]
cd "$(dirname "$0")"; H=$(pwd); T=$1; O=$2; shift 2; mkdir -p "$O"
C="$(powershell -NoProfile -c "(Get-AppxPackage OpenAI.Codex).InstallLocation" | tr -d '\r')/app/resources/codex.exe"; C=$(cygpath -u "$C")
W=$(mktemp -d); M=$(cygpath -m "$W"); A=(); for r in "$@"; do cp "$r" "$W/"; A+=(-i "$M/$(basename "$r")"); done
cp "$T" "$W/task.md"; cd "$W"
"$C" exec --skip-git-repo-check -m gpt-6.3-astra -c model_reasoning_effort=high -s read-only -C "$M" "${A[@]}" - < task.md > "$H/$O/log.txt" 2>&1
S=$(grep -aoE "session id: [0-9a-f-]{36}" "$H/$O/log.txt" | head -1 | cut -d' ' -f3); i=0
for f in $(ls -tr ~/.codex/generated_images/$S/*.png); do i=$((i+1)); cp "$f" "$H/$O/raw_$i.png"; done
echo "$i pictures"; tail -c 1800 "$H/$O/log.txt"
