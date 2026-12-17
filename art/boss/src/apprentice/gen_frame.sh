#!/bin/sh
# The apprentice's board-frame kit: the Kraken's kit sheet re-drawn piece for piece in Proval's ice and coal, with the
# four shards in it.  sh .../gen_frame.sh <codex.exe>
C="$1"; OUT=art/boss/src/apprentice/frame_kit.png
[ -f "$OUT" ] && exit 0
P="\$imagegen EDIT the attached image and save the result as ONE PNG file. Do not edit any other files, do not run anything else.
The attached image is a sprite sheet of board-frame pieces on a flat magenta #FF00FF background. Keep EXACTLY the same layout: every piece in the same place, the same size, the same shape and orientation, the same 1536x1024 size, the same flat magenta background, the same drawing style (dark pixel-art book illustration, bold ink outlines, coarse dithered shading, light from the upper left).
Re-draw EVERY piece in new materials - the frozen bottom of an Arctic coal pit: the long bars become thick beams of black COAL rock cased in clear blue-white GLACIER ICE, frost on the upper-left edges, a few icicles hanging from the lower edges, thin cracks in the ice; the three small upright pieces become iron clamp bands crusted with ice, each with one small embedded shard (one gold serpent scale, one green malachite chip, one purple tentacle sucker); the eight corner pieces at the bottom become heavy blocks of ice-cased coal, each with a small glowing ember-orange crystal shard frozen in it (no bone, no rope, no wood, no barnacles, no seaweed).
Palette: near-black coal, icy blue-white, cold grey, small accents of gold, green, purple and ember orange. No text, no labels, no UI, no glow on the background. When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i art/boss/src/kraken/frame_kit_v2.png - 2>&1 | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$OUT" && echo "OK $OUT"; else echo "FAIL $OUT"; fi
