# Malachite — Copper Mountain

A task on branch `astra-copper2-malachite`, made from `astra-main` (the game's integration branch). You work as a second
developer on the game's own code: write inside `godot/scripts/astra/`, `godot/shaders/astra/`, `godot/assets/astra/`,
`art/astra/` (a test key elsewhere only if you truly need it, and say so); read the rest of the game freely. The
contract and mobile limits of `art/astra/TASK.md` hold; its "do not read" rule no longer does. New files:
`godot/scripts/astra/malachite.gd`, `const TITLE := "Malachite"`. A Russian report `art/astra/REPORT_malachite.md`, kept current after
every step. Hard stop **3 hours after you start, or at 09:00, whichever comes first** (write the start time in the report); a budget may stop you earlier —
most important first, commit after each step. When done, stop.

## The species
Malachite — the copper carbonate of the Urals: opaque, silky green, banded in light and dark green rings, botryoidal
(kidney crusts of round bubbles), stalactites and stalagmites, velvety fibrous tufts, and polished slabs where the
bands make "eyes", bull's-eyes and flowing rivers. Silk lustre on a fresh break, a waxy polish on a sawn face. Our old
generator had four looks the owner liked: a polished sawn slab (eyes, or one bull's-eye through the middle), a crust of
bubbles on rock, stalagmites on the crust, a single ball — good landmarks, but you are free. It is the stone of the
Mistress herself (the malachite hall, the malachite casket): it can carry the most of the legend.
- Companions wanted: azurite (the classic pair: deep blue crystals among the green — the achievement "Azurite &
  malachite" needs it), chrysocolla. Not cuprite (cuprite will carry malachite itself). Others' companions come later
  from the reworked species; for now build your own small azurite / chrysocolla pieces, each behind a flag.
- Malachite is a companion of others (azurite, cuprite): expose `static func companion_piece(seed_v: int, size: float)
  -> Node3D` — a small malachite piece (crust or tuft) another species can place on its rock.
- Pseudomorph "malachite after azurite" (green malachite in the shape of azurite prisms) is a real classic; if you make
  it, it can be a signature form or an own gene — your call.
- Opaque: no inner genes (no phantom, enhydro, rutile, iris veil, dendrite inside). Rainbow film does not suit it.

## Freedom
The species is yours: crystal forms, layouts, colours, rock, presentation, and **your own genes — as many as the stone
gains from**; variety of genes is your strength. Fantasy geology: it need not be real, but it must never look like a
toy (no plastic, candy, icons, neon). Real deposits only for plausibility, not as a pattern. The goal: the most
beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and
the look of the crystals.**

The mine is **Copper Mountain** (the Urals of the Bazhov tales: malachite and copper, the Mistress of Copper Mountain —
a half-woman, half-lizard who keeps the stone flower and the malachite hall). Fantasy genes may draw on that legend,
never literally (no lizard icons, no cartoon flowers): a stone that seems to remember her.

## Own fantasy genes — the owner wants more of these
Your crystals, layouts and rock are excellent; your genes so far lean to real phenomena — and real phenomena are
mostly covered by our common genes already, so they end up as a look of a common gene, and the species is left with
no genes of its own. Give this species **at least 4–6 own genes, and at least 2–3 of them impossible in nature** —
what makes the stone magical rather than merely real. Fantasy vs toy: impossible in *meaning*, real in *material and
light*. Light inside that behaves as if alive; an inclusion that cannot exist; a stone that answers time, touch, tilt
or the card; a structure no geology makes. Not cartoon colours, not plastic, not icons. Fantasy genes are never folded
into a common gene, even if they faintly resemble a phenomenon. Mark every gene in the report "реальный" or "фэнтези".

## What the owner wants (lessons of earlier species)
- **A stone first.** Clear crystal is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the crystal's ray — never painted on top. Opaque minerals read as their real
  material (silky, waxy, adamantine, metallic), never as clay or plasticine. Highlights are face reflections, no
  starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips); near-perfect is rare.
- **The rock matters as much as the crystal**: contrast with the crystal (2–3 rock colour types by the seed); reads as
  stone on the card and up close (big break planes, a broken underside, fresh break vs weathered crust, no wet plastic
  or coal); never fights the crystal; nothing repeats identically on every stone; the crystal grows into it, contact
  shadows.
- Small crystals are not toys: uneven, bowed, partly milky, never a row of identical plastic prisms.

## What already exists in this branch — use it, do not rewrite
This is `astra-main`, the game's integration branch: all nine Old Adit species of yours are here (quartz, smoky,
amethyst2, fluorite, garnet, gold, alexandrite, calcite, pyrite). Shared modules under `godot/scripts/astra/common/`
and `godot/shaders/astra/common/`, and the life bridge (`scripts/astra/life_*.gd`, `our_life.gd`). Read how other
species use them (`art/astra/REPORT_quartz.md`, `REPORT_calcite.md`, `REPORT_gold.md`, `REPORT_alex.md`,
`REPORT_main.md`). Do **not** edit shared modules or other species' files; if a shared module lacks something, add an
option that leaves every other species unchanged and say so in the report.

## The gene rule (the owner's decisions)
- **Common genes** — one name for the player, a closed list; plug in the shared module and give it this species' look:
  rainbow film (`irid`, by area, chip "Rainbow film NN%"), phantom (all ghosts, green/chlorite, nested, coloured cores
  are its variations), zoned, twin, scepter, rutile, iris veil, dendrite (`inkspots`), enhydro, anomaly (the living
  one), druzy, limonite, silver, floater, atypical, living druse (`sprout`), coral, bubbles (ours), tufts. Fire plume
  is for quartzes only. Only where the stone can show it (no inner genes in opaque stone or metal).
- A variation of a common phenomenon is **the look of that common gene** (same name), not a new gene.
- **Own genes** — invented for this stone; they stay with it.
- **Forms, three steps:** an ordinary layout — no chip, no price; `atypical` — common, 5–8%, a truly odd form;
  a **signature form** — rare (≤ ~10%), recognisable at a glance, with its own collectors' name — its own gene with a
  chip and price. Layout variations that merely look different (combs, cascades, fans) are layouts or `atypical`, not
  own genes.
- **Colours / varieties** of the species are **its own gene with a chip** (e.g. a fluorite colour, a garnet variety).
- **Companions** — only species of the game, each switchable by a flag (see the notes above for which are wanted).

- **Names.** Every own gene key starts with the species (`malachite_…`) and its player name is unique across the game
  (other Copper Mountain species are being made tonight too): one player name — one gene; if two species end up with the same name, the names are changed, not the looks.
- Work from imagination: do not look for photo references — interest and beauty over realism, never a toy.

## Game hooks (from the start)
- `godot/scripts/astra/malachite.gd`, `const TITLE`, `static func build(seed_v: int, opts := {}) -> Node3D`;
  `opts.integ` 0–100 → Pristine (88+) / Fine (70–87) / Chipped (50–69) / Damaged (<50) — damage by the stone's own
  nature (a metal bends and scuffs, a crust cracks and flakes, a crystal chips).
- Life: our real growth code on your rock through the bridge (`life_spots`, `life_area`, `companion_slot` like the
  others) — roots on rock, crowns may hang over the rim, our sizes, nothing inside a crystal; butterflies land mostly
  on rock and plants.
- Rock share by seed 20/35/45 (`common/rock_share.gd`, `static func rock_share(seed_v)` + root meta `rock_share`);
  weight from the true volume (`mass`), rock meshes meta `base`.
- Genes in root meta `astra_genes` (key → chip), points in `grown`; a fast `static func genes(seed_v) -> Dictionary`
  that returns the same keys without building.
- Cost: worst build < 1 s, < 200k triangles; shaders as files under `godot/shaders/astra/`, early exit in fragment.

## Tools
Godot: `$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe`. First run
`& $G --headless --path godot --import` (this worktree is fresh; the first import takes a few minutes).
Card snapshot: `powershell -File art/astra/shot.ps1 malachite <seed> <C:\full\out.png> [delay] [1=callouts]`; build time:
`& $G --headless --path godot -s res://tests/astra_time.gd -- name=malachite seeds=1-48`. Look at your PNGs yourself.
Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and
short.

## Done when (then stop)
- `art/astra/final_malachite.png`: 6 seeds, different and all good; `art/astra/genes_malachite.png`: game cards for **every**
  gene, signature form and companion (2–3 seeds each, where it is visible), 4 seeds mixing 4–5 genes, one stone in the
  four conditions, 2 with life on.
- The Russian report lists every gene / form / companion: name, key, "реальный/фэнтези", share over 1–2000 seeds
  (via `genes()`), seeds that show it, where it is visible.
- `astra_time.gd name=malachite seeds=1-48`, no errors; life-layer cost; butterfly collision check (0).
- One more polishing round after you think it is done. Commit (never push, never switch branches, never touch other
  worktrees). Then stop.
