#!/bin/sh
# The apprentice's place: the dwarves' gate at the bottom of Proval, in the Kraken's grotto's style.  sh .../gen_bg.sh <codex.exe>
C="$1"; OUT=art/boss/src/apprentice/bg.png
[ -f "$OUT" ] && exit 0
P="\$imagegen GENERATE a new image and save it as ONE PNG file. Do not edit any other files, do not run anything else.
The attached image is ONLY a style reference (another boss' cave background): draw a DIFFERENT place in exactly its drawing style - dark fairy-tale book illustration in pixel-art style, inspired by Inscryption; bold dark ink outlines, flat fills with 2-3 shade steps, coarse dithered shading, crisp edges, gloomy grimy muted palette, deep near-black shadows.
Place: the very BOTTOM of a frozen abyss under an Arctic coal mine (Svalbard, polar night): walls of black coal seams and blue-white glacier ice; far back in the middle a colossal ancient DWARVES' GATE carved in the rock - two stone leaves with square runes, ajar, a thin slit of cold light; in the ice of the walls, frozen faintly, four old signs: a coiled serpent, a lizard, a tentacle, a single great eye; a giant faceted heart-shaped crystal glimmers dimly above the gate, its light four colours (gold, green, violet, orange); icicles hang from the dark vault; snow drifts; a faint green aurora glow far up through the shaft. Mostly near-black, cold blue and grey; the four colours only as small accents.
Frame: PORTRAIT 2:3, 1024x1536. The whole MIDDLE and LOWER two thirds are calm dark empty floor and wall (a game board will cover them), detail mostly in the top third and the edges. No characters, no people, no text, no UI, no frame, no border, no watermark.
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i art/boss/src/kraken/bg.png - 2>&1 | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$OUT" && echo "OK $OUT"; else echo "FAIL $OUT"; fi
