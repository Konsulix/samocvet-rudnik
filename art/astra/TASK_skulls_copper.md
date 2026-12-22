# Skulls — Copper Mountain minerals

A task on branch `astra-skulls-copper`, made from `astra-main` (the game's integration branch). You work as a second
developer on the game's own code. Rules of `art/astra/TASK.md` hold, and everything `TASK_skulls.md` …
`TASK_skulls8.md` said about skulls still holds (re-read the first for what must stay and what not to touch).
A Russian report `art/astra/REPORT_skulls_copper.md`, with the start time, kept current. **Hard stop 3 hours after you
start**; a budget may stop you earlier — commit after each mineral. When done, stop.

## The goal
The owner accepted your skulls with the nine Old Adit minerals: each one grows out of bone in its own way, and the
crown, the sockets and the teeth read at a glance. Now the skull meets **Copper Mountain**. Add seven minerals to
`skull.gd MINERALS`: `azurite`, `cuprite`, `aquamarine`, `emerald`, `malachite`, `chrysocolla`, `nativecu`. All seven
species are yours and accepted by the owner, their builders are in `godot/scripts/astra/<species>.gd`; the mineral's
look is done — use their builders, glass, colour (an option that leaves the species itself unchanged, if you need a
variant). Your job is the skull: make each one grow out of bone as naturally as the nine before.

The mine's beasts are the alligator and the mouflon, but a mineral must work on **all 17 scans and on the human skull**:
guests from earlier mines come here too.

What the owner expects:
- **Malachite, chrysocolla and native copper have no single crystals** — kidneys, crusts, flowstone, the copper tree,
  sheets and leaf. How they live on a skull is yours to decide. We hope these three become the best finds of the mine:
  a skull a collector would put in the middle of the shelf.
- **Azurite and cuprite** in the tone of the accepted species after their fix: azurite deep and dark, cuprite without
  candy gloss.
- Aquamarine and emerald — clear beryl, the bone seen through it.
- The crown, the sockets and the teeth of every new mineral must read as clearly as with the nine.
- Juicy, not a toy: real in material and light.

## No new genes (the owner's decision)
The skull already has enough genes of its own. This task is **only the mineral on the bone**: crystals, kidneys,
crusts, flowstone, the copper tree, sheets — and how they are laid out over each scan. **Add no genes at all**: no
fantasy genes (Malachite mirage, Living tide, Keeper's loom, Hidden horizon or the like), no own skull genes of the
mineral, no inner or common genes (no rutile, phantom, enhydro, anomaly, rainbow film…). For the seven new minerals the
gene and chip fields in `MINERALS` stay empty, as for amethyst and garnet. Colours are shades: no chip, key in root
metadata only. A layout is never a chip. The skull keeps its own genes as they are: bone kind, feathers, life,
Bite down (and King / Prince, which another session is adding).

## What must not move
- The nine Old Adit minerals, the 17 scans, feathers, bone kinds and their shares on the same seeds stay exactly as
  they are. In the game the find sets `opts.mineral`; but the default pick when it is unset must not shift for old
  seeds either — adding keys to `MINERALS` must not change which mineral an old seed rolls (keep the old pick, give
  the new ones their own stream or reach them only through `opts.mineral`; your call).
- Achievement keys stay: `beast` (16 beasts), `skin` copper/silver/gold and all 12 kinds, `skin=feathers` +
  `feather_pal` + `feather_k`, `maw`, `crystal_teeth`.
- Do not touch the skull legends and their cards (`card_*.gd`, `spec_skull_fx.gd`, `spec_beast_fx.gd`), drops
  (`stones.gd`), prices, awards. Another session is adding King/Prince genes to `skull.gd` in the game part — keep your
  changes focused, so the merge stays easy.

## Done when (then stop)
- `art/astra/skulls_copper_sheet.png`: each of the 7 minerals on the mouflon, the alligator and the human skull,
  different finds; some on rock, some loose; some metal bones (contrast matters — choose).
- `art/astra/skulls_copper_close.png`: close-ups of crown, sockets and teeth for each mineral; malachite, chrysocolla
  and copper larger.
- `art/astra/skulls_copper_old.png`: before/after on five old seeds (old minerals) — they must look the same.
- `art/astra/skulls_copper_states.png`: one mineral in the four conditions; 2 with life on rock; a feathered and a
  metal-bone skull with a new mineral.
- Report: per mineral — how it grows from bone, its layouts, what is weak; a check over 2000 seeds that the new
  minerals add no gene keys;
  a check that old seeds roll the same mineral and look the same.
- `astra_time.gd` on human, alligator and mouflon wrappers for every new mineral, seeds 1–12, no errors; worst build
  < 1 s, < 200k triangles with life.
- One more polishing round after you think it is done. Commit. Then stop.

## Added during your run: crown readiness (for King / Prince in the game)
- Every new mineral's builder fills `site.hit` for its main crystals (`s.main`), not only for `lead` — the game puts
  the crown's callout point on the second tall crystal (`crest.hit`).
- In forms `twins` and `halo` each new mineral must read as a crown. If one of them cannot (it lies on the bone in
  patches, like garnet), say so in the report — the game will exclude it from crowns.
