# Whalebone Cove: writes art/astra/cove/TASK_<species>.md for every species = one common body + the species' own part.
#   py art/astra/cove/make_tasks.py
import os
HERE = os.path.dirname(os.path.abspath(__file__))
CAP = 4.0

COMMON = '''# {name} — Whalebone Cove

A task on branch `astra-cove-{key}`, made from {base}. You work as a second developer on the game's own code: write inside
`godot/scripts/astra/`, `godot/shaders/astra/`, `godot/assets/astra/`, `art/astra/` (a test key elsewhere only if you truly need
it, and say so); read the rest of the game freely. The contract and mobile limits of `art/astra/TASK.md` hold; its "do not read"
rule no longer does. New builder: `godot/scripts/astra/{script}.gd`, `const TITLE := "{title}"`. A Russian report
`art/astra/REPORT_{key}.md`, kept current after every step.

## Budget: {cap:g}% of the week for this iteration
You are free to keep improving, inside a hard share: **this iteration may use at most {cap:g}% of the owner's weekly Codex limit.**
After every step run `py art/astra/cove/share.py {key}`: it prints how much of your share is used. Plan by it:
- by 40%: the body, the rock and the layouts stand and look good on the card; committed;
- by 75%: genes, signature forms, hooks; committed;
- the rest: the sheets, the report, one more polishing round.
- **At 85% stop improving**: finish the sheets and the report, commit, stop. At 100% you are stopped from outside, in the middle of
  whatever you do, so commit after each step. Most important first. Unspent share is fine; when the stone is done, stop.
Most of the cost is re-reading a long context: read files in parts, keep tool output short, do not print whole files or logs, look
at one combined sheet instead of many single pictures. Never save on the quality of the picture.

## The species
{species}

## Freedom — the main thing
Everything about the look is yours: forms, compositions, colours, rock, presentation, light, and **your own genes — as many as the
stone gains from**. It only has to stay recognisable as {title_low}. Beyond that nothing here is a limit: go beyond wherever the stone gains
from it. Two things decide: **it is the most beautiful and interesting specimen you can make, one a player is delighted to find — and
it is never a toy** (no plastic, candy, icons, neon). Fantasy geology: it need not be real. What matters most: the compositions and
the look of the stone itself.

The mine is **Whalebone Cove**: an old whaling station over a cold northern sea, its galleries under the sea floor; the Kraken sleeps
below. If you want the legend, take it, never literally.

## Own fantasy genes — the owner wants more of these
Give this species **at least 4–6 own genes, and at least 2–3 of them impossible in nature** — what makes the stone magical rather
than merely real. Fantasy vs toy: impossible in *meaning*, real in *material and light*. Light inside that behaves as if alive; an
inclusion that cannot exist; a stone that answers time, touch, tilt or the card; a structure no geology makes. Not cartoon colours,
not plastic, not icons. Fantasy genes are never folded into a common gene, even if they faintly resemble a phenomenon. Mark every
gene in the report "реальный" or "фэнтези".

## What never being a toy means here
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path; what is inside is inside,
  rendered in the ray — never painted on top. Opaque stone reads as its real material. Highlights are reflections of faces, no
  starbursts. Imperfection by the seed; near-perfect is rare.
- **The rock matters as much as the stone**: contrast with it (2–3 rock types by the seed); reads as stone on the card and up close; never
  fights the stone; nothing repeats identically on every find; the stone grows into it, contact shadows.
- A gene can be seen on a phone card, from the front.
- Work from imagination: do not look for photo references.

## What already exists in this branch — use it, do not rewrite
The game's integration branch: your sixteen species of Old Adit and Copper Mountain are here. Shared modules under
`godot/scripts/astra/common/` and `godot/shaders/astra/common/`, and the life bridge (`scripts/astra/life_*.gd`, `our_life.gd`).
See how a neighbour uses them (`REPORT_{like}.md` first) and the table `docs/astra-gene-matrix.md`. A common gene that has a shared
module **is** that module: the species only sets it up (colour, density, place). Do not write a private version, do **not** edit
shared modules or other species' files; if settings are not enough, say in the report what is missing.

## The gene rule (the owner's decisions)
- **Common genes** — one name for the player, a closed list; give the shared module this species' look: rainbow film (`irid`, by area,
  chip "Rainbow film NN%", always still), phantom (only a repeated form of the crystal seen inside it), zoned, twin, scepter, rutile,
  iris veil, dendrite (`inkspots`), enhydro, anomaly (at most 5%, clear stones only), druzy, silver, floater, atypical, living druse
  (`sprout`), coral, bubbles (ours), tufts, planets (clear stones only), living tide (`living_tide`: colour that crawls over a
  surface). Only where the stone can show it.
- The names Malachite mirage, Keeper's loom and Hidden horizon belong to Copper Mountain: not here.
- A variation of a common phenomenon is **the look of that common gene** (same name), not a new gene.
- **Own genes** — invented for this stone; keys start with `{key}_`, the player name is short, says what is seen, and is unique in the
  game (six other cove species are being made at the same time: avoid the obvious words "tide", "sea", "Kraken" in names).
- **Forms, three steps:** an ordinary layout — no chip, no price; `atypical` — common, 5–8%, a truly odd form; a **signature form** —
  rare (≤ 10%), recognisable at a glance, with its own collectors' name — its own gene with a chip.
- **A colour is a gene only when it is another colour, not a shade**: one a player knows at once with no second stone beside it. A
  shade, and the species' most usual colour, stay with no chip, price or callout. The colour key always goes in the root metadata.
- Limonite and other stains of the rock are never genes.
- **Companions**: only species the game already has in your hand, each switchable by a flag, all together on no more than a third of
  the finds. Which ones is yours to decide.
- Legendary effects are not part of this task.

## Nothing from the old version is owed
The game had this species before, with its own forms, genes, scans and awards tied to them. **None of it has to be kept**: draw
everything anew, as you want it. The awards will be rewritten afterwards from what you make. If something of the old version is of
use to you (its scans in `godot/assets/`, a piece of code), take it; if not, leave it. In the report add a list "что можно
коллекционировать": the forms, creatures, colours or kinds a player could collect in this species, with their keys in the root metadata.

## Game hooks (from the start)
- `static func build(seed_v: int, opts := {{}}) -> Node3D`; `opts.integ` 0–100 → Pristine (88+) / Fine (70–87) / Chipped (50–69) /
  Damaged (<50) — damage by the stone's own nature.
- Life where it suits the find, by your judgement: our growth code through the bridge (`life_spots`, `life_area`, `companion_slot` like the
  others: roots on rock, nothing inside a crystal, 0 butterfly collisions), or an environment of your own; a find may carry none.
- Rock share by seed 20/35/45 (`common/rock_share.gd`, `static func rock_share(seed_v)` + root meta `rock_share`) where the find has
  rock; weight from the true volume (`mass`), rock meshes meta `base`.
- Genes in root meta `astra_genes` (key → chip), points in `grown`; a fast `static func genes(seed_v) -> Dictionary` that returns the
  same keys without building.
- Worst build < 1 s, < 200k triangles; shaders as files under `godot/shaders/astra/`, early exit in fragment. Measure and report the
  cost of a frame; do not make the picture poorer for it.

## Tools
Godot: `$env:USERPROFILE\\Desktop\\godot\\Godot_v4.7.2-stable_win64_console.exe`. After new files `& $G --headless --path godot --import`.
Card snapshot: `powershell -File art/astra/shot.ps1 {script} <seed> <C:\\full\\out.png> [delay] [1=callouts]`; build time:
`& $G --headless --path godot -s res://tests/astra_time.gd -- name={script} seeds=1-48`. Look at your PNGs yourself.
Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.

## Done when (then stop)
- `art/astra/final_{key}.png`: 6 seeds, different and all good; `art/astra/genes_{key}.png`: game cards for **every** gene, signature
  form and companion (2 seeds each, where it is visible), 4 seeds mixing 4–5 genes, one stone in the four conditions, 2 with life if it has any.
- The Russian report lists every gene / form / companion: name, key, "реальный/фэнтези", share over seeds 1–2000 (via `genes()`), seeds
  that show it, where it is visible; what is weak, honestly; the share of the week used.
- `genes(seed)` equals the built stone on 200 seeds; `astra_time.gd` on seeds 1–48 without errors; life-layer cost.
- Commit (never push, never switch branches, never touch other worktrees). Then stop.
'''

S = {}
S['ammonite'] = dict(name='Ammonite', script='ammonite', title='Ammonite', like='malachite', base='`astra-main` (the game\'s integration branch)',
species='''The shell of a sea animal turned to stone: a spiral of whorls with ribs, fern-like suture lines, chambers inside; sometimes ammolite, the
shell's mother-of-pearl turned to fire. For reference only: whole and loose, on a slab of old sea floor, sawn and polished, uncoiled forms,
shells replaced by pyrite, calcite, agate, opal. It is the most common find of the mine: variety counts.''')

S['trilobite'] = dict(name='Trilobite', script='trilobite', title='Trilobite', like='garnet', base='`astra-main` (the game\'s integration branch)',
species='''A sea animal of the Palaeozoic turned to stone: a shield in three lobes, a segmented body, compound eyes with stone lenses, spines. For
reference only: on a slab, prepared free of the rock, rolled into a ball, in a split nodule, many on one plate, shells replaced by
calcite, pyrite, opal.''')

S['celestine'] = dict(name='Celestine', script='celestine', title='Celestine', like='aquamarine', base='`astra-main` (the game\'s integration branch)',
species='''Strontium sulphate, named for the sky: blocky tabular and prismatic crystals with wedge-shaped ends, pale to deep sky blue, a little milky,
glassy. For reference only: druses, geodes of Madagascar, fans, blades on limestone and sulphur.''')

S['selenite'] = dict(name='Selenite', script='selenite', title='Selenite', like='calcite', base='`astra-main` (the game\'s integration branch)',
species='''Crystalline gypsum: clear blades and swords, soft, perfectly cleaved, with a silky pearly light inside; swallow-tail twins, ram's horns, satin
spar, the desert rose. For reference only. In the game's data the id is `gypsum`, the player reads "Selenite".''')

S['opal'] = dict(name='Precious Opal', script='opal', title='Precious Opal', like='chrysocolla', base='`astra-main` (the game\'s integration branch)',
species='''Hydrous silica with a play of colour: fire that flashes and rolls as the stone turns, in a dark, clear, honey or milky body. For reference
only: seams in brown ironstone (boulder opal), black opal, clear opal, nodules, opal that replaced shells, bones, wood. The rarest and
most precious find of the mine.''')

S['wood'] = dict(name='Petrified Wood', script='wood', title='Petrified Wood', like='malachite', base='`astra-main` (the game\'s integration branch)',
species='''A tree turned to stone, still a tree to the eye: bark, fibre, growth rings, knots, in jasper, agate, quartz or opal. For reference only: slices,
logs, twigs, driftwood, hollow hearts with crystals. In the game's data the id is `petrified_wood`.''')

S['amber'] = dict(name='Amber', script='amber', title='Amber', like='garnet', base='`astra-main` (the game\'s integration branch)',
species='''The resin of an ancient forest: clear to cloudy, lemon to cognac and cherry, warm light through the whole thickness, often with a creature or a
plant inside. For reference only: drops, flows, sea-worn pebbles, crusted lumps with a window.''')

for k, v in S.items():
    t = COMMON.format(key=k, cap=CAP, title_low=v['title'].lower(), **v)
    open(os.path.join(HERE, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
    print(k, len(t))
