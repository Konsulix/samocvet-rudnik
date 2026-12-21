# Skulls — iteration 3: feathers that cloak (still amethyst)

Same branch `astra-skulls`, same rules as `art/astra/TASK_skulls.md` and `TASK_skulls2.md`. Report: add a section
"Итерация 3" to `art/astra/REPORT_skulls.md` with the start time, keep it current. **Hard stop 3 hours after you
start**; commit after each step. When done, stop.

The owner liked iteration 2: the new halo out of the vault, crystal teeth, marrow pulse, inner tide, the break bed at
the crystals' foot. Keep all of it. The feather *material* is good (vane, barbs, shaft, sheen; the peacock reads at
once). **What is wrong is how they lie**: the roots sit in one area at the back, so the feathers stick out as a fan on
one side of the skull — the starling on the ram reads as green leaves, the pheasant as a pine cone, the owl as straw.
In the references and in our old version feathers **cloak the skull tightly**, following its shape.

## 1. Feathers lie like a coat (the main task)
- **Shingles.** Feathers grow in rows over the skull's surface, root forward, tip back along the skull's axis (from
  snout toward the back of the head); each row covers the bases of the row behind it. The covered area is closed — no
  gaps where bone shows through between feathers.
- **Size by place.** Around the sockets, nose and beak — small down feathers, a ring around each eye socket (the
  socket itself stays open and dark). On the vault and the back of the head — larger; the longest hang over the edge
  past the silhouette.
- **`feather_k` = the share of the skull cloaked**, spreading from the back of the head toward the snout: at 0.3 only
  the back of the head, at ≥ 0.75 everything but the snout, the teeth and the sockets ("Fully Fledged" must be true to
  its name). Keep the key and the 0–1 range.
- **Volume where it shows.** A dense layer on the surface (shader on the skin, or flat cards hugging it — your call)
  plus a few separate 3D feathers along the edges and at the back for a soft silhouette. Cheaper and denser than
  hundreds of loose vanes.
- **Each bird's coat holds over the whole cover** (`feather_pal` 0–4): magpie — black-and-white fields with blue-green
  sheen; starling — iridescent with pale speckles; pheasant — copper scales with dark arcs; peacock — eyes on the
  large feathers, small blue-green ones near the face; owl — ochre with cross bars and soft down. Recognisable on a
  small card.
- **Amethyst over the feathers.** Where a crystal stands, it breaks through the coat; the feathers around it are lifted
  and parted, not cut flat.
- Beasts only, as before; the five birds' coats on at least wolf, ram, deer, raven, triceratops.

## 2. The spoonbill
Still poor: a thin beak across the whole card, the crystals barely seen. Give it a real find: the crystal can grow
out of the braincase and run along the spatulate beak tip, fill the orbit, or burst from the broken bill. Look at
the card at phone size.

## 3. Crystals still sitting as a clump
On some finds a clump still sits with no bone under it (ram 1199, raven 175): check the forms on all 16 beasts at two
seeds each and fix where the bone beneath does not show the break.

## Done when (then stop)
- `art/astra/skulls3_feathers.png`: game cards — each of the five coats on two beasts, `feather_k` 0.3 / 0.6 / 0.9 on
  one skull, before/after on the same seeds as iteration 2 (ram 1199, wolf 296, raven 175, deer 740, raven 1502).
- `art/astra/skulls3_final.png`: the five skulls (human, wolf, deer, raven, triceratops) 3 finds each, plus spoonbill
  ×3, and the fixed clumps (before/after).
- Report: what changed, shares of feathers / Fully Fledged over 2000 seeds (`genes()`), what is still weak.
- `astra_time.gd` on the five wrappers, seeds 1–24, no errors; worst build < 1 s, < 200k triangles (feathered skulls
  included — test with a fixed feathered seed too).
- One more polishing round after you think it is done. Commit. Then stop.
