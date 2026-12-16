#!/bin/sh
# The lapidary's workshop behind the cutting wheel (Lapidary) — ChatGPT image generation via Codex CLI.
# usage: gen_bg.sh <out png> <style ref png> [variant words]
# The style reference (a mine's painted surface, e.g. art/zone/mine1/s_final.png) gives the brushwork and palette.
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
P="\$imagegen GENERATE a new image and save it as ONE PNG file. Do not edit any other files, do not run anything else.
The attached image is the drawing style and palette to copy exactly: a hand-painted game illustration (same brushwork,
same warm lamp-lit mood, same colours). Do not copy its subject.
Subject: the back wall of an old 19th-century Ural lapidary's (gem cutter's) workshop, seen straight on at eye level,
at night by lamplight. $3
On the wall: wooden shelves with rough crystals and a few cut gems glinting, small labelled drawers of a specimen
cabinet, hanging tools (tongs, dop sticks, a loupe on a chain), a framed drawing of a brilliant cut's facet diagram,
a brass oil lamp throwing a warm pool of light high on the left, a small dark window with a faint moonlit mountain.
Layout: PORTRAIT 2:3, 1024x1536. The MIDDLE of the picture (from 25% to 75% of the height, the middle 70% of the width)
must be calm, dim and low in detail: plain plastered or wooden wall in soft shadow — a 3D cutting machine will stand in
front of it. The bottom 25% is the near edge of a dark heavy wooden workbench seen from slightly above, plain.
The interesting details sit at the TOP and in the LEFT and RIGHT edges. Medium-dark tones, warm, no pure black areas,
no glaring white. No people, no text, no letters, no UI, no frame, no watermark.
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$2" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
