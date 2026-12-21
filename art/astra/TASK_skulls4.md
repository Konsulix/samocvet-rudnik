# Skulls — iteration 4: feathers that read as feathers (still amethyst)

Same branch `astra-skulls`, same rules as `TASK_skulls.md`, `TASK_skulls2.md`, `TASK_skulls3.md`. Report: add a section
"Итерация 4" to `art/astra/REPORT_skulls.md` with the start time, keep it current. **Hard stop 3 hours after you
start**; commit after each step. When done, stop. Only feathers this time — do not change anything else.

The owner saw iteration 3. **The layout is solved** — rows over the surface, overlapping, no gaps, `feather_k` grows
the cover; keep it. **But the cover now reads as scales, not feathers**: the pieces are small, all alike and laid too
evenly — snake skin, roof tiles, a mosaic. Starling on ram 1199 — green-violet scales; pheasant on wolf 296/203 —
a tiger print; peacock on wolf 1889 — a mosaic of eyes. Almost no loose feathers at the edge, no soft silhouette.
Owl on ram 1231 and magpie on ram 1502 are the best — start from what works there.

## What to do
1. **Bigger and unequal.** Fewer, larger feathers; size grows clearly from the face (small down) to the vault and
   back of the head (long contour feathers, 2–4× the small ones). Neighbours differ in length, width and angle;
   rows wander and break; a few feathers lie askew or are ruffled. No grid you can see.
2. **A feather's own shape.** Each one is a long vane with a pointed or rounded tip, a visible shaft, the barbs
   splitting at the edge (a few gaps in the vane), a soft downy base where it meets the bone. The tip lifts off the
   surface a little — a cover of feathers is fluffy, not flat paint. Light: soft sheen along the barbs, darker
   between feathers (each casts a soft shadow on the one below).
3. **A soft silhouette.** At the cover's edges and at the back of the head, loose 3D feathers stand out and hang past
   the skull's outline, some curling. The edge of the cover is ragged, not a line.
4. **Each bird's pattern lives on each feather, not across the cover.** Magpie: black feathers with blue-green sheen,
   white fields; starling: dark glossy feathers each with a pale tip spot; pheasant: copper feathers each with a dark
   crescent edge (never a tiger stripe across the cover); peacock: small blue-green feathers near the face, a few long
   feathers with one eye at the tip each (not a mosaic of eyes); owl: soft ochre feathers with cross bars and down.
5. **"Fully Fledged" must look fully fledged.** At `feather_k` ≥ 0.75 three quarters of the visible skull is under
   feathers — vault, forehead, cheeks, the back; only the snout tip, the teeth, the sockets (with their ring of down)
   and the crystals stay bare. Check it on wolf, ram, deer, raven, triceratops.
6. Amethyst still breaks through the cover with the feathers lifted and parted around it.

## Done when (then stop)
- `art/astra/skulls4_feathers.png`: game cards — each of the five coats on two beasts; `feather_k` 0.3 / 0.6 / 0.9 on
  ram 1889; before/after on the same seeds as iteration 3 (ram 1199, wolf 296, wolf 1889, ram 1231, raven 175); one
  close-up card zoomed on a feathered skull (so the single feathers can be judged).
- Report: what changed, what is still weak.
- `astra_time.gd` on the four beast wrappers, seeds 1–24 and the fixed feathered seed 1199, no errors; worst build
  < 1 s, < 200k triangles.
- One more polishing round after you think it is done. Commit. Then stop.
