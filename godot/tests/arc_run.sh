#!/bin/bash
# runs jobs from stdin (a line = the args after `--headless --path godot`), four Godots at a time at most; output <out>/<n>.txt
# usage: printf '%s\n' "res://tests/arc_levels.tscn -- area=1 seed=1 smart" … | bash godot/tests/arc_run.sh <out dir>
G="${G:-C:/Users/Максим/Desktop/godot/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p "$1"; n=0
while IFS= read -r l; do n=$((n+1)); while [ $(jobs -rp | wc -l) -ge 4 ]; do wait -n; done
  k=$(echo "$l" | sha1sum | cut -c1-12); timeout 170 "$G" --headless --path godot $l save=bal_$k > "$1/$k.txt" 2>&1 & done; wait
