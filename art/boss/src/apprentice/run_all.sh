#!/bin/sh
# Everything of the apprentice's fight that Codex draws, skipping what exists.  sh .../run_all.sh <codex.exe>  (repo root)
C="$1"; K=art/boss/src/apprentice
for p in 1 2 3 4; do [ -f $K/p${p}_base.png ] || NEED=1; done
[ -n "$NEED" ] && { rm -f $K/phases_ok; sh $K/phases.sh "$C"; }
sh $K/gen_bg.sh "$C" & sh $K/gen_frame.sh "$C" & sh $K/gen_emblem.sh "$C" & wait
sh $K/moods.sh "$C"
# his achievements' icon (Brother's Keeper, Four Shards)
[ -f art/ui_redesign/awards/icons18.png ] || CODEX="$C" CODEX_MODEL="" sh art/ui_redesign/awards/gen_parts.sh art/ui_redesign/awards/icons18.png icons18
