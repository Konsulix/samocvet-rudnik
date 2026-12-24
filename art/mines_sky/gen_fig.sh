#!/bin/bash
# The keepers as constellation figures, one drawing each, through Codex:  bash gen_fig.sh <name> <out> [style.png]  -> figures/<out>.png
cd "$(dirname "$0")"; H=$(pwd); W=$(mktemp -d); M=$(cygpath -m "$W"); C=$(ls -t "$LOCALAPPDATA"/OpenAI/Codex/bin/*/codex.exe | head -1)
case $1 in
 mistress) T="A large lizard wearing a small tall crown: the whole animal from the crown to the tip of the tail, seen from the side, climbing, head raised and looking up, all four legs clearly apart, the long tail in one big open S-curve. Proud, regal, a little dangerous.";;
 brontes) T="A cyclops blacksmith giant, the whole figure from head to feet: one single eye in the forehead, bearded, broad bare shoulders, leather apron, legs planted wide apart, swinging a huge hammer high above his head with both hands, body arched for the blow. Mighty, wild.";;
esac
P="$T
It is a constellation figure for a stargazing app, the kind that glows softly in the night sky over its stars (as in Star Walk or an old celestial atlas). A fine engraving in thin luminous gold lines on pure black #000000: a clear confident outline, inside it light flowing hatching that models the volumes, brighter where light falls, dissolving into black in the shadows. Plenty of black between the lines; no solid filled areas, no grey background. The silhouette must be readable at a glance when the picture is only 3 cm wide.
One figure only, centred, filling the square picture with a small margin, nothing cut off. No frame, no circle, no stars, no dots, no connecting lines, no ground, no scenery, no text. Square picture."
A=(); if [ -n "$3" ]; then cp "$3" "$W/style.png"; A=(-i "$M/style.png"); P="$P
Draw it by the same hand as the attached picture (style.png): the same line thickness, density of hatching, gold and glow. Only the manner is taken from it, not the creature."; fi
printf 'Use the built-in image generation tool ($imagegen) once and make one picture. Do nothing else.\n\n%s\n' "$P" > "$W/task.txt"; cd "$W"
"$C" exec --skip-git-repo-check -m gpt-6.3-astra -c model_reasoning_effort=low -s read-only -C "$M" "${A[@]}" - < task.txt > "$H/figures/log_$2.txt" 2>&1
S=$(grep -aoE "session id: [0-9a-f-]{36}" "$H/figures/log_$2.txt" | head -1 | cut -d' ' -f3); f=$(ls -tr ~/.codex/generated_images/$S/*.png 2>/dev/null | tail -1)
if [ -n "$f" ]; then cp "$f" "$H/figures/$2.png"; echo "$2 ok"; else echo "$2 failed"; tail -c 400 "$H/figures/log_$2.txt"; fi
