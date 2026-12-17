#!/bin/sh
# The apprentice's four phases, one per board, edits of his base (p_base.png): on each board ONE shard is awake
# (glows, moves), the shards of the boards already lost are dulled, cracked, dead.  sh .../phases.sh <codex.exe>  (repo root)
C="$1"; E="sh art/boss/gen_edit.sh"; K=art/boss/src/apprentice
[ -f $K/p1_base.png ] || $E "$C" $K/p_base.png $K/p1_base.png "the SERPENT's shard is awake: the golden snake scales of his arm GLOW bright molten gold along every scale's edge (the brightest thing besides his eye), a few golden scales also creep up his neck onto his jaw; the green malachite plates and the tentacles stay dim and still. His face calm and cold, a thin knowing smile." &
sleep 15
[ -f $K/p2_base.png ] || $E "$C" $K/p_base.png $K/p2_base.png "the MISTRESS's shard is awake: the green malachite plates of his arm GLOW bright emerald green from inside, their bands shining, tiny green sparks round the gems in his claw; the golden serpent scales are now DULL dark grey-brown, cracked, a few scales broken off; the tentacles stay dim. His face colder, no smile, the burning eye narrowed." &
sleep 15
[ -f $K/p3_base.png ] || $E "$C" $K/p_base.png $K/p3_base.png "the KRAKEN's shard is awake: the purple tentacles on his back are TWICE as many and thicker, writhing wildly, lifting high over his shoulder, their suckers glowing pale violet, wet and dripping; the golden scales and the malachite plates are DULL dark grey, cracked, chipped, with frost on them; his face strained and angry, teeth bared." &
sleep 15
[ -f $K/p4_base.png ] || $E "$C" $K/p_base.png $K/p4_base.png "the SMITH's (cyclops') shard is awake, his last: the burning eye BLAZES white-hot orange, glowing red-hot CRACKS run from the eye down his cheek, neck and chest like cooling lava, wisps of smoke rise off his hair; the golden scales and malachite plates are DEAD dark grey, cracked and chipped, frosted; the tentacles hang limp, grey, frost-bitten. His face in fury, a desperate snarl." &
wait
