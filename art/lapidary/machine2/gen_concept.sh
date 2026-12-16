#!/bin/sh
# Concept sheet of the lapidary machine, take 2 (Lapidary) — ChatGPT images via Codex CLI.
# usage: gen_concept.sh <out png> "<extra words>"
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
D=$(cd "$(dirname "$0")" && pwd)
P="\$imagegen Make ONE new image, 1536x1024, and save it as a PNG. Do not edit any other files.
It is a CONCEPT / TURNAROUND SHEET for a 3D model of a 19th-century jeweller's lapidary grinding machine (a 'lap') for a
mobile game, painted in the warm hand-painted style of the attached workshop picture (ref 1).
The attached ref 2 is our first model (a good start, but: the stone was huge against it, the drip can and belt were
hidden, the drive did not read). Ref 3 is the game's two camera frames with a coloured layout: in the CUTTING frame
(right) the camera is close: the disc and its splash-guard rim fill the lower middle, a small gem floats over the
disc's FRONT-RIGHT working area (green), the drip spout must hang just left-behind the gem with its nozzle right over
the contact point (yellow), the base front and the drive pulley/belt read under the disc; the right edge and the top
are covered by UI. In the CHOOSING frame (left) the whole machine is seen, small, on the bench.
Design the machine so the mechanism READS and can be animated: a hand-cranked flywheel on the LEFT-back side (so UI on
the right never hides it), a leather belt from the flywheel's groove to a pulley under the disc on its vertical
spindle (both belt runs visible), the horizontal steel disc with a low brass splash-guard ring around it (catching the
slurry), a brass drip can on a swivel arm whose thin nozzle reaches over the disc's front-right area, a cast-iron
base with ornate feet and a brass maker's plate.
Sheet layout: top row — FRONT view, SIDE view (from the right), TOP view (showing the belt run and where the nozzle
is), each with small handwritten-style call-outs naming the parts and arrows showing what turns which way; bottom row
— a big THREE-QUARTER view, and two small thumbnails of the machine in the two game frames of ref 3 (the choosing one
whole and small, the cutting one close on the disc with a small gem over it and a drop falling from the nozzle).
Steel must read as cool grey steel even in warm light. Neutral dark background for the sheet. $2
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$D/../bg_a.png" -i "$D/prev_model1.png" -i "$D/markup_both.png" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
