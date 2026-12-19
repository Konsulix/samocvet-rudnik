# Amethyst — what the game needs

A short iteration, not a free round. Rules of `TASK.md` hold; this folder, branch `astra` (your amethyst lives here: `godot/scripts/astra/amethyst.gd` and its files); a Russian section
**"Аметист · для игры"** at the top of `art/astra/REPORT.md`. Hard stop 21:00; a budget may stop you earlier. Do only
what is listed; one check at the end; no extra polish loop; when done, stop.

Your amethyst (rounds 1–3) is already in the game. Keep its crystals, compositions and genes as they are; not taken into the game: the pyrite, snow-rose and "spirit" companions (leave their code, switchable off by a flag). Do not redesign anything; add only what is listed.

## 1. The game's common genes — plug in the shared modules
Modules in `godot/scripts/astra/common/` and `godot/shaders/astra/common/` (your fluorite and garnet use them):
enhydro, anomaly (= Eclipse), druzy, chlorite, limonite, silver. Plug them into amethyst and tune their look with a
species settings table (`SHARED`): tint, density, scale, cavity shape, where each may appear. Every inner effect inside
the crystal's ray, tinted by the stone — never a sticker. Override a gene with your own version only if the module
cannot suit this species; say why.

## 2. Hooks
- `build(seed_v, opts)`: `opts.integ` 0–100 → Pristine 88+ (natural wear only), Fine 70–87 (a couple of nicks),
  Chipped 50–69 (clear chips, a broken corner), Damaged <50 (broken crystals, a piece missing).
- Root meta `life_spots`: [Vector3 pos, Vector3 normal, float clearance] — 20–60 upward pockets and ledges on the
  rock, not under crystals, not on druzy/silver carpets; and `life_area`: 300–600 points densely covering the open rock
  (for moss cushions).
- Root meta `companion_slot`: {pos, normal, size} — a free spot for a companion mineral; keep it clear.
- Weight: rock meshes meta `base`, crystals meta `crystal`, thin carpets meta `gene`; root meta `mass` =
  {rock = V_rock × 1.47, min = V_crystals × K, span = largest extent} with true volumes (K per species, calibrate on
  the game's own stones of that species).
- Every companion mineral switchable off by a flag.
- The rock amount by the seed, as on your fluorite and garnet: `godot/scripts/astra/common/rock_share.gd` (compact 20 % / medium 35 % / wide 45 %), `static func rock_share(seed_v)` and root meta `rock_share`; open rock around the crystals on medium and wide finds.
- An award needs one rock type that reads as **quartzite** ("Amethyst on quartzite"): make sure one of the amethyst's rock types is a light quartzite, and expose the rock type in root meta `rock_kind`.

## Done when (then stop)
- `art/astra/game_amethyst.png`: one game card per common gene (enhydro in two orientations);
  `art/astra/damage_amethyst.png`: one stone at integ 100 / 80 / 60 / 30;
  `art/astra/hooks_amethyst.png`: a few stones with `life_spots` and `companion_slot` as markers.
- `astra_time.gd name=amethyst seeds=1-48`, no errors (one run). Commit.
