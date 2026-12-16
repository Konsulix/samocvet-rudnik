#!/bin/sh
# Model reference sheet of the geode for the 3D model (Astra) — ChatGPT images via Codex CLI.
# usage: gen_model_sheet.sh <out png> "<the rind's look>" [concept png for the look]
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
D=$(cd "$(dirname "$0")" && pwd)
P="\$imagegen Make ONE new image, 1536x1024, and save it as a PNG. Do not edit any other files.
It is a 3D MODEL REFERENCE SHEET (a modeller's turnaround / orthographic sheet), NOT concept art: a 3D artist will
build the model of a GEODE from it. Draw it like a clean neutral render of a real object for modelling:
- plain flat mid-grey background, a faint thin grid; even neutral studio lighting (soft, from above-front), no
  dramatic light, no glow, no light coming out of cracks, no sparks, no particles, no effects, no game screens;
- ORTHOGRAPHIC views, no perspective, the same scale in every view, the views aligned to each other;
- small plain technical labels and a scale bar in cm; thin dimension lines.
The object: a geode about 11 cm across, slightly irregular egg-round (not a perfect sphere), flatter on the bottom so
it can rest. The rind: $2 (ref 1 shows the look wanted, but render it neutrally as a real object).
Layout:
top row - the whole closed geode: FRONT, RIGHT SIDE, BACK, TOP orthographic views, aligned on one ground line;
bottom-left - the geode split in two along one wavy parting plane, the two halves set apart as an exploded view
(still orthographic, the cut faces toward the viewer), showing the parting line clearly;
bottom-middle - a straight CROSS-SECTION drawing through the middle with dimension lines: the rind thickness (about
4-6 mm), a band of banded white-grey chalcedony (2-4 mm), a lining of small clear quartz crystals pointing inward
(crystals 3-10 mm), and the hollow cavity (about 6 cm wide) - one flat area on its floor marked 'nest' for a specimen;
bottom-right - three square close-up texture swatches: the rind surface, the chalcedony bands, the crystal druse.
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$3" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
