# Round 5d — fluorite: what the game needs from it

The owner went through all your fluorite traits and chose what goes into the game. Not taken: Wire gold, Barite fan,
Crocoite (leave the code, but they must be switchable off — a constant is enough). Everything else is liked. This round
adds what the game already has on its fluorites, so nothing is lost when yours replaces them. Same rules as before
(`TASK.md`), branch `astra`, hard stop 22:00; you may be stopped earlier by a budget — most important first, commit
after each step, keep a Russian section **"Раунд 5г"** at the top of `REPORT.md`.

## 1. Afterglow: blur the phantom
The amber phantom reads too clearly, like a second object inside. Make it a pale core dissolved in the body: no sharp
outline, fading into the glass, visible as a warm glow of depth rather than a shape.

## 2. Hopper — "cube in a cube" (needed)
A growth variant (not a separate visible label is fine either way): a hopper fluorite whose cube is made of stepped
frames, one inside the next, the faces sunk in steps toward the centre. It has to read clearly at card size. In the
game an award is tied to it, so it must be recognisable as "a cube in a cube". Its own frequency (~5–8 %).

## 3. The game's common crystal genes, in your style
These exist in the game for every crystal species. Make each one yours, at its own chance (5–15 %), visible at card
size, combinable with your traits:
- **druzy** — a coat of tiny sparkling crystals ("sugar") on some faces, mostly the upward ones.
- **chlorite** — green mossy dust inside the glass, on a growth surface or phantom, as if the crystal grew over it;
  it may also dust some faces.
- **limonite** — rusty brown stains: from the foot of the crystals, in cracks, along the rock where they touch.
- **anomaly** — a rare whole-stone colour unusual for the species (keep it beautiful, not neon).
- **enhydro** — a sealed cavity inside the crystal with water and a gas bubble; the bubble floats to the top as the
  stone is turned (it lives with the stone's orientation, not painted).

## 4. Hooks for the game (data, not visuals)
`build(seed_v)` may also take an optional second argument `opts: Dictionary` (keep `build(seed_v)` working):
- `opts.integ` (0–100, default 100): the find's condition in the game — 88+ Pristine, 70–87 Fine, 50–69 Chipped,
  below 50 Damaged. Your seed-wear stays, but chips and broken edges grow with damage: Fine — a couple of small
  chips; Chipped — clear chips, a broken corner; Damaged — broken crystals, a piece missing.
- Put on the root:
  - meta `life_spots`: an Array of `[Vector3 position, Vector3 normal]` (in the root's space) — places on the rock
    where moss, small mushrooms, flowers or a resting butterfly could sit: upward-facing pockets and ledges, around
    the crystals' feet and toward the edges, not under crystals; 20–60 of them.
  - meta `companion_slot`: `{pos: Vector3, normal: Vector3, size: float}` — a free spot on the rock where the game may
    place a companion mineral later (for example a pyrite group). Leave that spot clear.

## Done when
- `art/astra/genes_fluorite_r5d.png`: at least one card each for the blurred Afterglow, Hopper, druzy, chlorite,
  limonite, anomaly, enhydro (two frames of the enhydro turned, the bubble moved).
- `art/astra/damage_fluorite_r5d.png`: one seed at integ 100 / 80 / 60 / 30.
- `art/astra/hooks_fluorite_r5d.png`: a few stones with `life_spots` and `companion_slot` drawn as markers.
- All kept traits still work; build under 1 s worst on seeds 1–48; one more polish loop after you think it's done.
