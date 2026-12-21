# Skulls — a free first iteration (crystals of one species)

A task on branch `astra-skulls`, made from `astra-main` (the game's integration branch). You work as a second
developer on the game's own code: write inside `godot/scripts/astra/`, `godot/shaders/astra/`, `godot/assets/astra/`,
`art/astra/` (a test key elsewhere only if you truly need it, and say so); read the rest of the game freely. The
contract and mobile limits of `art/astra/TASK.md` hold; its "do not read" rule no longer does. A Russian report
`art/astra/REPORT_skulls.md`, kept current after every step (write the start time in it). **Hard stop 3 hours after
you start**; a budget may stop you earlier — most important first, commit after each step. When done, stop.

## What a skull is in this game
Besides ordinary stones the player digs up **skulls**: a human skull (from an old barrow mine) and 16 beasts' skulls
(wolf, bear, alligator, mouflon, T-rex, spoonbill, ram, longhorn bull, musk ox, fox, raven, hornbill, horse, deer,
lion, triceratops). A skull is a find like a stone: the bone itself became something, and crystals grew on and out of
it — a crown, eyes, teeth, a mouth full of druse. The player keeps them, collects every beast, every kind of bone.

Today they are built by our old code (`godot/scripts/specimen/spec_skull.gd`, `spec_skull_fx.gd`, shaders
`godot/shaders/bone.gdshader`, `horn.gdshader`) with our **old** crystals. Next to your new stones they look poor:
the crowns are bland prisms, the bone is a flat material. Read our builder only to understand what exists — **not as a
pattern**: you are free to do it your own way.

## Material for you
- Scans (keep them: they are the skulls, do not model your own): the human skull `godot/assets/specimen/skull.json`
  (parts: cranium, teeth, mandible), the 16 beasts `godot/assets/specimen/beasts/<id>.json` (skull / jaw / horns,
  landmarks `lm`: eye sockets, nose, hinge, maw…), made by `prototype/tools/skull/beast_prep.py` + `beasts.json`;
  credits `godot/assets/specimen/CREDITS.md`. `SpecSkull.body(id)` / `_beast_read` shows how we read them — you may
  use them or read the json yourself.
- Photo references of crystal skulls, mineralised and decorated bone: `art/astra/skull_refs/` (look at them).
- Your own species of Old Adit in this branch (`godot/scripts/astra/`): amethyst2, quartz, smoky, fluorite, garnet,
  gold, alexandrite, calcite, pyrite — and the shared modules `godot/scripts/astra/common/`,
  `godot/shaders/astra/common/`.

## This iteration: crystals of ONE species
All crystals on the skulls are **your amethyst (`amethyst2`)** — its crystals, glass and colour, adapted to grow on
bone (sockets, sutures, broken places, the mouth, horn roots…). Use its builders; if you need a variant, add an option
that leaves the amethyst itself unchanged. Other species will come in later iterations, so keep the crystal species a
parameter of your skull builder (`opts.mineral = "amethyst2"`), even if only one works now.

## Freedom
Everything else is yours: what the bone looks like and what it has become (a fossil, a stone, a metal, a gem…), where
and how the crystals grow, how the skull lies (on rock, loose, half in the ground), what else can happen to a skull as
a find. Invent: **your own genes — as many as the skull gains from, and at least 2–3 impossible in nature**
(impossible in meaning, real in material and light: never a toy, no plastic, no candy, no icons). Mark every gene
"реальный" or "фэнтези". The goal: a find a player is delighted and a little awed to dig up. What matters most: the
bone's material and the crystals growing out of it as one object — the crystal grows *from* the bone, not stuck on.

## What must stay (the game's achievements live on these) — keep the gene keys, the look is yours
- **The beast** — 16 beasts, key `beast` = the json id (Noah's Ark collects all 16). Every beast must still read as
  itself.
- **The kinds of bone** — key `skin`, values `bone, nacre, gilt, kintsugi, glass, agate, opal, pyrite, geode, copper,
  silver, gold` (an achievement collects all twelve; `copper`, `silver`, `gold` — cast metal skulls — are also the
  "Three Kingdoms"). Re-imagine them freely, but keep the names and each must be recognisable as that word. In this
  iteration show at least bone, gold, and two more of your choice.
- **Feathers** — key `skin = "feathers"` with `feather_pal` 0–4 (magpie, starling, pheasant, peacock, owl) and
  `feather_k` 0–1 (how much of the skull they cloak; ≥ 0.75 = "Fully Fledged"). Beasts only. Optional this iteration.
- **Druse in the mouth** — key `maw` (bool): a beast's jaws full of crystals ("Bite Down"). Show it.
- Genes on the root: meta `astra_genes` (key → chip), points in `grown`, like your species.

## Do not touch
- Legendary skull effects and their cards (Yaga's fire, candle, watching eyes, moon, deathless, flutter, fireflies…
  `godot/scripts/specimen/card_*.gd`, `spec_skull_fx.gd`, `spec_beast_fx.gd`): not yours this time; do not build them.
- Moss, flowers, ferns, fungi, butterflies on skulls: another task of yours runs now (`astra-lush`, life on stones) —
  do not build life. Set root meta `astra_life_applied = true` so the game adapter does not grow its life on them.
- Drop rates (`stones.gd`), prices, achievements, shared modules and other species' files (an option that leaves them
  unchanged is fine, say so). Never push, never switch branches, never touch other worktrees.

## Game hooks
- `godot/scripts/astra/skull.gd`, `const TITLE := "Skull"`, `static func build(seed_v: int, opts := {}) -> Node3D`;
  `opts.beast` ("" = human, else a json id), `opts.mineral`, `opts.skin`, `opts.integ` 0–100 → Pristine (88+) /
  Fine (70–87) / Chipped (50–69) / Damaged (<50) — damage by the bone's own nature. Unset options roll from the seed.
- `static func genes(seed_v: int, opts := {}) -> Dictionary` — the same keys without building.
- The card adapter passes only the seed (`-- reveal=N astra=<name>`): for snapshots make thin wrappers
  `skull_human.gd`, `skull_wolf.gd`, `skull_deer.gd`, `skull_raven.gd`, `skull_triceratops.gd` that call
  `build(seed, {beast = …})`.
- Rock (if a skull lies on rock): meshes meta `base`; weight from the true volume (`mass`).
- Cost: worst build < 1 s, < 200k triangles; shaders as files under `godot/shaders/astra/`, early exit in fragment.

## Tools
Godot: `$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe`. First run
`& $G --headless --path godot --import` (a fresh worktree: the first import takes a few minutes).
Card snapshot: `powershell -File art/astra/shot.ps1 skull_wolf <seed> <C:\full\out.png> [delay] [1=callouts]`;
build time: `& $G --headless --path godot -s res://tests/astra_time.gd -- name=skull_wolf seeds=1-24`.
Look at your PNGs yourself. Another session of yours runs beside you on this PC: keep your Godot windows few and short.
The Codex week is already spent near half: do not waste runs.

## Done when (then stop)
- `art/astra/skulls_final.png`: game cards of the **five first skulls — human, wolf, deer, raven, triceratops** —
  3 finds each, different and all good (your different ideas, not one recipe five times).
- `art/astra/skulls_genes.png`: game cards for every gene of yours (2 seeds each), the bone kinds you made, `maw` on
  two beasts, one skull in the four conditions.
- The Russian report: the idea of your skulls in a few lines; every gene / bone kind / form: name, key,
  "реальный/фэнтези", share over 1–2000 seeds (via `genes()`), seeds that show it; what is weak; what you would do next
  (other species of crystals, the other 11 beasts).
- `astra_time.gd` on the five wrappers, seeds 1–24, no errors.
- One more polishing round after you think it is done. Commit. Then stop.
