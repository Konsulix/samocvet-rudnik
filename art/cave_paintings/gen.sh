#!/bin/sh
# Palaeolithic cave paintings for the cave bear's card (CardDen), drawn by GPT on flat magenta, cut by cut.py:
#   sh gen.sh <out png>
C=$(ls -t "$LOCALAPPDATA"/OpenAI/Codex/bin/*/codex.exe | head -1)
P="\$imagegen Create ONE new image and save it as ONE PNG file, 1536x1024. Do not edit any other files, do not run anything else.
A sheet of 12 separate Upper Palaeolithic cave paintings, in the manner of Chauvet and Lascaux, each alone in its own
cell of a 4 x 3 grid, on a FLAT PURE MAGENTA (#FF00FF) background - no rock, no wall texture, no frame, no shadow, only
the painted figure itself on the magenta.
Paint them as the cave painters did: red and yellow ochre and black charcoal, bold confident outline strokes, the body
only partly washed in with blotchy uneven pigment, edges rough and dry-brushed, some strokes faded and broken. Side
views, no perspective. Each figure fills about 75% of its cell. Keep generous magenta space between figures.
(row 1) a cave bear walking, red ochre outline, heavy hump and low head; the same cave bear drawn with its legs repeated
twice as if moving (the Chauvet 'animation' trick), red ochre; a cave bear standing up on its hind legs, charcoal;
a cave lion's head and neck, charcoal outline with red ochre wash;
(row 2) a bison, charcoal and red ochre; a running horse, black charcoal; a pair of cave lions walking one behind the
other, charcoal; a reindeer with antlers, red ochre;
(row 3) two small human hunters with spears, stick-like, red ochre; a row of large red ochre dots; a set of four parallel
claw scratches with dots, red ochre; a mammoth, black charcoal outline."
OUT=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -m "${CODEX_MODEL:-gpt-6-luna}" - 2>&1); echo "$OUT" > "$1.full.log"; R=$(echo "$OUT" | grep -o 'C:.*\.png' | tail -1)
[ -n "$R" ] && cp "$R" "$1" && echo "saved $1" || echo "no image: see $1.full.log"
