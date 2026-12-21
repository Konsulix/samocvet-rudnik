# Skulls — iteration 2 (still amethyst)

Same branch `astra-skulls`, same rules as `art/astra/TASK_skulls.md` (read it again: what must stay, what not to
touch, hooks, tools). Your report `art/astra/REPORT_skulls.md` — add a section "Итерация 2" with the start time, keep it
current. **Hard stop 3 hours after you start**; commit after each step. When done, stop.

The owner saw your first sheets. Bone materials (gold, silver, copper, gilt, kintsugi, opal, agate), the jaw druse
(wolf 289, alligator 416), the deer's twin spires and the human's star sockets (13) are liked — keep them. Do exactly
these, in this order of importance:

1. **The halo (`form = halo`) — remake it.** Now a ring of crystals floats above the skull like a hoop or a tiara
   (human 150, deer 117, raven 150, lion 102): it reads as a toy, not stone. Keep the idea of a crowning form, but it
   must grow *out of the bone* and be held by it — e.g. a crown that rises from a ring of breaks around the vault, a
   druse arch springing from both temples or horn roots, an aureole that is a split skull cap opened into crystal.
   Your call; no hoop in the air.
2. **The crystal grows out of the bone in every form.** Now many growths look glued on as a clump while the bone under
   them barely changes (triceratops 107, raven 95). Everywhere a crystal stands, the bone must show where it came from:
   a crack or break it bursts through, bone lifted and splintered at its foot, the bone turning to mineral around it
   (your dark rim), small crystals leading to it. No crystal base sitting on smooth intact bone.
3. **2–3 fantasy genes inside the bone itself** (not crystal forms): impossible in meaning, real in material and light.
   Something living in the bone — light moving in it, a memory of the beast, the bone answering touch, time or tilt;
   never decals, never cartoon. Own keys, chips, `grown` points; mark them "фэнтези"; shares ≤ ~10% each.
4. **Feathers** — `skin = "feathers"`, `feather_pal` 0–4 (magpie, starling, pheasant, peacock, owl, each recognisable
   by its colours and pattern), `feather_k` 0–1 = how much of the skull they cloak (≥ 0.75 "Fully Fledged"); beasts
   only; real feather material (vane, barbs, sheen), not a texture painted on bone. Show all five birds' coats.
5. **Bird skulls** (raven, spoonbill, hornbill): richer. Find room on them — the crystal may follow the beak, sit in
   the orbit, break out of the braincase, wrap the casque of the hornbill; hide the far orbit wall seen through the
   socket.
6. **Fine condition** must be visible on the card (a hairline crack, a small chipped tooth or crystal tip, scuffs) —
   now Fine looks the same as Pristine. Chipped and Damaged stay as they are.
7. Snapshot sheet: on some cards the gene chips appear twice (above and below the buttons) — check your test scene and
   fix it (do not touch the game's card code).

## Done when (then stop)
- `art/astra/skulls2_final.png`: the five skulls (human, wolf, deer, raven, triceratops), 3 finds each, with the new
  halo, the new fantasy genes and feathers among them.
- `art/astra/skulls2_genes.png`: every gene of iteration 2 (2 seeds each), all five feather coats, the three birds
  (2 each), one skull in the four conditions; before/after of halo and of a glued clump (same seeds as iteration 1).
- Report: what changed, gene table with shares over 2000 seeds (`genes()`), what is still weak.
- `astra_time.gd` on the five wrappers, seeds 1–24, no errors; worst build < 1 s, < 200k triangles.
- One more polishing round after you think it is done. Commit. Then stop.

## Added by the owner while you work (8.)
8. **Crystal teeth** on the human skull only (not beasts: they have the jaw druse): some or all teeth are replaced by
   amethyst crystals growing from the sockets of the jaw — the tooth row becomes a row of crystal points, roots in
   the bone, uneven, a few broken; a gene with its own chip (key `crystal_teeth`), ~10–15% of human skulls. Show it on
   2–3 seeds in `skulls2_genes.png`.
