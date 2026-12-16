#!/bin/sh
# Model reference sheet of the geode for the 3D model, path 1: only the outside, shattering into rind chunks.
# usage: gen_shell_sheet.sh <out png> "<the rind's look>"
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
D=$(cd "$(dirname "$0")" && pwd)
P="\$imagegen Make ONE new image, 1536x1024, and save it as a PNG. Do not edit any other files.
It is a 3D MODEL REFERENCE SHEET (a modeller's turnaround / orthographic sheet), NOT concept art: a 3D artist will
build the model of a closed GEODE stone from it. Ref 1 is an earlier sheet of ours: keep its kind of layout, neutral
render and labels, but a NEW rind. Draw it like a clean neutral render of a real object for modelling:
plain flat mid-grey background, a faint thin grid; even neutral studio lighting, no glow, no light from cracks, no
effects; ORTHOGRAPHIC views, the same scale in every view, aligned on one ground line; small plain labels, a cm scale.
The object: a closed geode about 11 cm across, slightly irregular egg-round, a little flatter on the bottom.
The rind (dark, rich, tactile; it must look good under warm light and read clearly against a dark game screen): $2
Layout:
top row - FRONT, RIGHT SIDE, BACK, TOP orthographic views of the closed stone;
bottom-left (big) - an EXPLODED VIEW of the same stone broken into 8 irregular rind chunks (like a shattered shell
of a few cm thick pieces, of different sizes), pushed apart outward from the centre so their break faces show: the
break faces are rough dark stone; nothing inside the stone is shown (the centre is just empty space between chunks);
bottom-right - two square close-up texture swatches: the rind surface and a fresh break face.
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$D/model_b.png" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
