#!/bin/sh
# The apprentice (Proval's boss): the BASE picture of his fight, in the bosses' pixel book style (style ref - Brontes),
# the man himself from his story portrait (art/story/rival5/s3_base.png). Two tries side by side.
#   sh art/boss/src/apprentice/gen_base.sh <codex.exe>     (from the repo root)
C="$1"; K=art/boss/src/apprentice
WHO="THE APPRENTICE: a young lean miner in his late twenties, the old miner's lost apprentice, possessed by four shards of four mountain spirits he took from them. Dark wavy messy hair with frost in it, stubble, a gaunt tired handsome face, a dark red neckerchief, a long torn brown oilcoat with frost on the shoulders, a brass miner's lantern on a strap. FOUR SHARDS grown into him (keep them exactly as in the second attached picture, it is the same man): his LEFT eye burns ember-orange like a cyclops' forge eye (his single bright accent); his right arm, from the shoulder down, is a monstrous ARMOUR of GOLDEN SERPENT SCALES fused with polished green banded MALACHITE plates, glowing gold seams between them; the hand of that arm is a claw clutching a cluster of raw gems (red, blue, green, gold); dark purple OCTOPUS TENTACLES with pale suckers grow out of his back behind that shoulder and coil around the arm. Seen from the waist up, filling the stage. Calm, cold, sure of himself, a thin knowing smile; the human hand rests on the lantern strap. Palette: dirty browns, frost white, sickly gold, malachite green, bruise purple, one ember orange; dark."
P="\$imagegen GENERATE a new image and save it as ONE PNG file. Do not edit any other files, do not run anything else.
The FIRST attached image is ONLY a style reference: draw in exactly its drawing style - dark fairy-tale book illustration in pixel-art style, inspired by Inscryption; bold dark ink outlines, flat colour fills with 2-3 shade steps, coarse dithered shading, chunky readable shapes, crisp hard edges, no blur, no soft gradients; gloomy, grim and grimy, muted dirty palette, deep near-black shadows, light only from the upper left as a dim rim; the brightest thing is the character's single accent. Do NOT copy its character.
The SECOND attached image shows WHO to draw (his face, clothes, and the four shards in him) - redraw him in the style of the first.
Character: $WHO
Frame: LANDSCAPE 3:2, 1536x1024. Single character only. The head in the LEFT-CENTRE (about 40% of the width and height), facing RIGHT and looking down to the bottom-right; the monstrous arm and the tentacles spread to the RIGHT across the lower half; the body is cut off flat by the bottom edge; the lowest fifth sinks into deep near-black shadow; the TOP-RIGHT quarter stays mostly EMPTY background (a tentacle tip may curl into it); nothing touches the top edge. Solid flat magenta #FF00FF background, no shadow on the background, no glow, no particles. No text, no UI, no frame, no border, no game board, no gems loose on the ground, no watermark.
When done, print the absolute path of the saved image."
go() { R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i "$1" -i art/story/rival5/s3_base.png - 2>&1 | tee "$K/$2.log" | grep -o 'C:.*\.png' | tail -1)
  if [ -n "$R" ]; then cp "$R" "$K/$2.png" && echo "OK $2"; else echo "FAIL $2"; fi; }
go art/boss/src/brontes/p2_base.png base_try1 &
sleep 20
go art/boss/src/kraken/p3_base.png base_try2 &
wait
