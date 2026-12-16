#!/bin/sh
# Concept sheet of the 3D geode that is cracked open at a level's end (GeodeOpen) — ChatGPT images via Codex CLI.
# usage: gen_concept.sh <out png> "<the rind's look>"
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
D=$(cd "$(dirname "$0")" && pwd)
P="\$imagegen Make ONE new image, 1536x1024, and save it as a PNG. Do not edit any other files.
It is a CONCEPT SHEET for a 3D model of a GEODE that the player cracks open with taps at the end of a level in a
mobile match-3 game about a mine and its minerals. The 3D model will be made from this sheet, so the forms must be
clear and buildable. Style: rich, juicy, realistic-painterly game art (not cartoon, not flat), the moody warm-dark
look of the game (ref 1 is the game screen at a level's end: the board darkened, today's flat painted geodes in a
row; ref 2 is today's painted halves with druse) - but much richer and more tactile than those.
The rind: $2
Sheet layout (labels in small handwritten-style call-outs, neutral very dark background):
top row - the WHOLE geode from three angles (front, three-quarter, back), about fist-sized, slightly irregular
round-oval, the rind's texture clearly readable;
middle row - three CRACK STAGES of the same geode seen from the front: 1 tap - one short crack with warm white
light leaking out; 2 taps - the crack runs further, forks, light turning blue/violet; 3 taps - cracks across the
whole front, bright golden light bursting out of them, chips flaking off the rind;
bottom row - the SPLIT: the two halves lying apart, their faces toward the viewer: a thin rind, a band of banded
chalcedony, then a lining of sparkling crystal druse, and in the hollow of one half a NEST where a found mineral
specimen sits (draw a small amethyst cluster there); then a phone-screen thumbnail (portrait 390x844) of the game
moment: dark board behind, the geode big in the middle of the screen glowing through its cracks, sparks and rind chips
flying; and a small thumbnail of three geodes in a row waiting, as in ref 1.
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$D/ref_row.png" -i "$D/../geode_open/halves.png" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
