#!/bin/sh
# The lapidary's machine painted into the workshop (Lapidary) — ChatGPT image editing via Codex CLI.
# usage: gen_machine.sh <out png> <background png> <guide png> [extra words]
# The guide is the background with a red ellipse where the grinding disc's top must lie (it matches the 3D camera).
C=$(find "$LOCALAPPDATA/OpenAI/Codex/bin/" -maxdepth 2 -name codex.exe -printf "%T@ %p\n" | sort -rn | head -1 | cut -d' ' -f2-)
P="\$imagegen EDIT the FIRST attached image and save the result as ONE PNG file of the same size (1024x1536). Do not edit
any other files, do not run anything else.
The SECOND attached image is the same picture with a RED ELLIPSE drawn on the workbench: that ellipse is exactly where
the flat top of a horizontal grinding disc (a lapidary's lap) must be — same position, same size, same flatness.
Paint into the first image, on the workbench, an old 19th-century lapidary's grinding machine (a cutter's lap), in
exactly the same hand-painted style, brushwork, palette and warm lamp light as the rest of the picture:
- a round flat steel lap disc lying horizontal, its top surface filling the red ellipse exactly: polished grey steel
  with fine concentric grooves and a wet sheen, a small brass hub in its middle;
- under it a short heavy cast-iron base with ornate cast feet, painted dark green-black with brass trim, standing on
  the bench;
- at the back left a tall brass drip can on a little arm over the disc; at the right a large spoked cast-iron flywheel
  with a hand crank, joined to the base by a leather belt; a small jar of diamond paste and a rag on the bench.
Nothing may stand ABOVE the disc's top surface in its middle: the space above the disc stays empty wall (a gem will
float there). Keep everything else in the picture unchanged. No red ellipse in the result. No text, no people. $4
When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$2" -i "$3" - 2>&1 | tee "$1.log" | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$1" && echo "OK $1"; else echo "FAIL $1"; fi
