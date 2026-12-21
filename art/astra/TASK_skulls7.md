# Skulls — iteration 7: skulls on rock, and life

Same branch `astra-skulls` (now with the newest `astra-main` merged in: the life bridge after your `astra-lush` work —
read `art/astra/REPORT_lush.md`, `REPORT_lush2.md` and `godot/scripts/astra/our_life.gd`). Same rules as
`TASK_skulls.md` … `TASK_skulls6.md`. Report: add a section "Итерация 7" to `art/astra/REPORT_skulls.md` with the start
time, keep it current. **Hard stop 3 hours after you start**; commit after each step. When done, stop. Do not change
crystals, bone coats, feathers or chips unless a point below asks for it.

The owner accepted the skulls (crystals of nine species, coats, chips). Two things are missing that the old builder had.

## 1. A skull on rock (new presentation)
Now every skull is loose. The old builder also laid skulls **on rock**: the skull rests on, or is half embedded in, a
piece of the mine's rock, earth clods around it. Bring that back as a second presentation:
- **On rock: ~40% of finds**, loose ~60% (key `show` = "rock" / "loose", in `genes()`; no chip — it is a layout).
- The rock is real rock of your species' kind (reuse your species' matrices where it fits, or a rock of your own):
  contrast with the bone, reads as stone, a broken underside; the skull sits *in* it — sunk, held, earth and grit in the
  joint, a contact shadow; never balanced on top like on a plinth.
- **The crystals continue from the rock into the bone**: some grow from the rock and climb onto the skull, the break bed
  of the bone meets a vein in the rock. One object, not a skull on a stone.
- The skull stays the hero: the rock is smaller than the skull or as big, not a slab that dwarfs it.
- Rock meshes meta `base`; rock share and weight as your species do (`mass`, `rock_share` if it fits).

## 2. Life on skulls
Stop blocking life (`astra_life_applied`) and let the game's bridge grow on skulls, with these rules:
- **On rock skulls**: the normal life layer grows **on the rock** as on your stones (moss carpets, lichen, ferns,
  flowers, fungi — rolled by `our_life.gd` as usual), roots on rock, never on or through the skull's face or inside a
  crystal; crowns may lean over. The skull must stay visible: plants around it, not over it.
- **Loose skulls**: only butterflies, and sometimes (≈ 15–20%) a small moss or lichen patch on bone — in a socket, at
  the back of the head, along a suture. No ferns, flowers or fungi on a loose skull. Never on metal-coated or feathered
  parts.
- **Butterflies on both**: they land on rock, plants and bone, never inside crystals; flight as on the stones.
- Give the bridge the skull's spots the way your stones do (`life_spots` / `life_area` or what the bridge reads), so
  life lands where it should.
- Legendary skull effects (Yaga's fire, candles, eyes, the butterfly cloud…) are not yours — do not build them.

## Done when (then stop)
- `art/astra/skulls7.png`: game cards — on-rock skulls of the five first beasts (human, wolf, deer, raven, triceratops)
  with different minerals and coats, 2 each; 4 on-rock skulls with rich life (moss, fern, flowers, fungi, butterflies);
  4 loose skulls with butterflies, 2 of them with a moss/lichen patch.
- Report: how the rock is made and how the skull sits in it; shares of `show` over 2000 seeds (`genes()`); life cost;
  butterfly collision check (0); what is weak.
- `astra_time.gd` on human and wolf wrappers for 3 minerals, seeds 1–12, no errors; worst build < 1 s, < 200k
  triangles (with life).
- One more polishing round after you think it is done. Commit. Then stop.
