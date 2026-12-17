#!/bin/sh
# The apprentice's atlas emblem, the brass socket of Brontes' re-signed.  sh .../gen_emblem.sh <codex.exe>
C="$1"; OUT=art/boss/src/apprentice/emblem.png
[ -f "$OUT" ] && exit 0
P="\$imagegen EDIT the attached image and save the result as ONE PNG file. Do not edit any other files, do not run anything else.
Keep EXACTLY the same round socket: the same thick ring of calm aged brass, the same dark inner disc, the same size, position, style, lighting and flat magenta #FF00FF background.
Change ONLY the embossed sign on the inner disc: replace it with an embossed brass sign of THE APPRENTICE of Proval - a faceted HEART-shaped crystal split by a crack into FOUR shards, around it a small miner's lantern hanging above; tiny touches of enamel in the four shards: gold, green, violet, orange.
No text. When done, print the absolute path of the saved image."
R=$(printf '%s' "$P" | "$C" exec --skip-git-repo-check -s read-only -i art/ui_redesign/collection/emblem_brontes_src.png - 2>&1 | grep -o 'C:.*\.png' | tail -1)
if [ -n "$R" ]; then cp "$R" "$OUT" && echo "OK $OUT"; else echo "FAIL $OUT"; fi
