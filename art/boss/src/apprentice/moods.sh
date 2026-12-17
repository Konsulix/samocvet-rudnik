#!/bin/sh
# The apprentice's moods, each an edit of its phase's base, 4 at a time.  sh .../moods.sh <codex.exe>  (repo root)
C="$1"; E="sh art/boss/gen_edit.sh"; K=art/boss/src/apprentice
run() { [ -f "$K/$2.png" ] && return; $E "$C" "$K/$1.png" "$K/$2.png" "$3"; }
BLINK="both eyes fully CLOSED (a blink) - the burning eye's lid shut, no orange showing; nothing else changes."
HURT="he FLINCHES in pain: eyes squeezed shut, the head jerked back a little, teeth gritted; cracks of white frost and a few chips burst off the shard that glows; nothing else changes."
for p in 1 2 3 4; do
  run p${p}_base p${p}_blink "$BLINK" &
  run p${p}_base p${p}_hurt "$HURT" &
  case $p in
  1) CAST="he STRIKES with the serpent's shard: the scaled arm thrust forward, the golden scales flaring blinding gold, the burning eye wide, a cold grin.";
     SCREAM="he SHOUTS in rage: mouth wide open, the burning eye blazing, golden scales bristling up on the arm like a snake's.";;
  2) CAST="he CASTS with the Mistress's shard: the claw raised, the gems in it flaring bright green, emerald light on his face, the burning eye wide.";
     SCREAM="he SHOUTS in rage: mouth wide open, the burning eye blazing, the malachite plates cracking with green light.";;
  3) CAST="he LASHES with the Kraken's shard: the tentacles whip forward toward the bottom-right, suckers glowing, the burning eye wide, teeth bared.";
     SCREAM="he ROARS: mouth wide open, the head thrown back, the tentacles rearing up high behind him.";;
  4) CAST="he BURNS with the Smith's shard: the burning eye flares white-hot, the lava cracks on his face and chest blaze brighter, sparks burst from them.";
     SCREAM="he SCREAMS, breaking: mouth gaping wide, the head thrown back, the burning eye flaring and the lava cracks spitting sparks, a shard of gold scale flying off his arm.";;
  esac
  run p${p}_base p${p}_cast "$CAST" &
  run p${p}_base p${p}_scream "$SCREAM" &
  wait
done
run p4_base p4_fall "he is BEATEN: the burning eye dims to a dull dark red, the head sags forward, the mouth slack; the lava cracks gone dark grey; the dead shards hang off him, chips of them falling; wisps of grey smoke and frost." &
wait
run p4_fall p4_defeated "he COLLAPSES, the spell broken: both eyes closed, no glow anywhere, the head slumped on his chest, a tired human face; the tentacles fallen limp and grey, the arm's plates dead grey stone; frost settling on him." &
wait
echo MOODS DONE
