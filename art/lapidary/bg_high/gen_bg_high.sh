#!/bin/sh
# The workshop repainted from a higher viewpoint (Lapidary) — ChatGPT image via Codex CLI.
# usage: gen_bg_high.sh <out png> "<extra>"
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
D=$(cd "$(dirname "$0")" && pwd)
P="\$imagegen Make ONE new image, 1024x1536 portrait, and save it as a PNG. Do not edit any other files.
Repaint the jeweller's workshop of the FIRST attached image (same room, same hand-painted style, palette, warm oil-lamp
light from the upper left, the same objects: the oil lamp on the left wall, crystals and drawers on the shelf, the
framed diamond diagram, the window with the moon, pliers and tools hanging on the right, the wooden workbench) — but
seen from a HIGHER viewpoint, as if standing at the bench and looking down onto it at about 18 degrees.
The SECOND attached image is the exact layout you must follow (a perspective guide of the same camera):
- the brown quad is the TOP of the workbench: its back edge where it meets the wall is the BLUE line (y about 718),
  its front edge at y about 1187; the bench top spans the whole width;
- below the front edge, the bench's front apron/legs fill the bottom;
- above the blue line is the WALL with the shelf, lamp, window, diagram and tools (they may be cropped at the top);
- the GREEN outline marks where a machine will stand: keep the bench top there EMPTY and clean (plain worn planks), and
  keep the wall right above it calm (a 3D machine and a floating gem will be drawn there by the game).
Everything else on the bench may hold a few small items near the edges (a rag, a jar, a loupe, chips of stone).
Perspective lines of the bench planks must converge consistently with the guide. No people, no text, no red/blue/green
lines in the result. $2
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$D/ref_workshop.png" -i "$D/guide.png" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
