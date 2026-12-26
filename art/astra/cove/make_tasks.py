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
  surface). Only where the stone can show it. **For this species:** {common}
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
  the finds. {companions}
- Legendary effects are not part of this task.

## What the game counts on
{game}

## Game hooks (from the start)
- `static func build(seed_v: int, opts := {{}}) -> Node3D`; `opts.integ` 0–100 → Pristine (88+) / Fine (70–87) / Chipped (50–69) /
  Damaged (<50) — damage by the stone's own nature.
- Life: {life}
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
  form and companion (2 seeds each, where it is visible), 4 seeds mixing 4–5 genes, one stone in the four conditions, 2 with life on.
- The Russian report lists every gene / form / companion: name, key, "реальный/фэнтези", share over seeds 1–2000 (via `genes()`), seeds
  that show it, where it is visible; what is weak, honestly; the share of the week used.
- `genes(seed)` equals the built stone on 200 seeds; `astra_time.gd` on seeds 1–48 without errors; life-layer cost.
- Commit (never push, never switch branches, never touch other worktrees). Then stop.
'''

LAND = '''our real growth code on your rock through the bridge (`life_spots`, `life_area`, `companion_slot` like the others) — roots on rock,
  crowns may hang over the rim, our sizes, nothing inside a crystal; butterflies land mostly on rock and plants (0 collisions).'''

S = {}
S['ammonite'] = dict(name='Ammonite', script='ammonite', title='Ammonite', like='malachite', base='`astra-main` (the game\'s integration branch)',
species='''The shell of a sea animal turned to stone: a spiral of whorls with ribs, fern-like suture lines, chambers inside; sometimes ammolite, the
shell's mother-of-pearl turned to fire. For reference only: whole and loose, on a slab of old sea floor, sawn and polished, uncoiled forms,
shells replaced by pyrite, calcite, agate, opal. It is the most common find of the mine: variety counts.''',
common='irid (ammolite is not it: ammolite is this species\' own fire), zoned on a cut face, druzy (inside chambers), silver, atypical, floater (a loose shell), living druse, coral, bubbles, tufts, living tide if you find a good place. No phantom, enhydro, iris veil, dendrite, anomaly, planets, twin, scepter, rutile.',
companions='Welcome: pyrite, calcite, quartz.',
game='''- An award counts the **colour of ammolite**: red, green, blue, violet. Keep ammolite as a gene with
  its area on the chip ("Green ammolite 73%") and put `astra_fire` = `red|green|blue|violet` in the root metadata when there is any.
  Blue and violet are rare, a high area is rare.
- **You make the sea floor bridge for the whole mine.** On a slab, instead of land plants, the game grows a living sea floor from scans
  the owner has accepted (weeds, corals, stars, shells, crabs that walk, fish and giants that swim past:
  `scripts/specimen/spec_reef.gd`, seven awards count them). Do not redraw them. Write `scripts/astra/sea_floor.gd`: it takes your slab,
  the places that are taken and the seed, calls `SpecReef.genes/grow` and returns what grew under the same keys (`sea:<model>`).
  Nothing in it may be about ammonites: the trilobite session connects it after you. List how to connect it in the report. Sun
  through water and bubbles (`spec_sea.gd`) belong to it too. Do this part early and commit it on its own.''',
life='only on finds with a slab, and only through your `sea_floor.gd` (no land plants, moss, mushrooms or butterflies on a sea floor); loose and sawn shells carry none.')

S['trilobite'] = dict(name='Trilobite', script='trilobite', title='Trilobite', like='ammonite', base='`astra-cove-ammonite` (so that the sea floor bridge is already here)',
species='''A sea animal of the Palaeozoic turned to stone: a shield in three lobes, a segmented body, compound eyes with stone lenses, spines. For
reference only: on a slab, prepared free of the rock, rolled into a ball, in a split nodule, many on one plate, shells replaced by
calcite, pyrite, opal.''',
common='irid, silver, druzy (in the nodule), atypical, living druse, coral, bubbles, tufts, zoned only if it can be seen. No inner genes of clear crystals, no twin, scepter, rutile, anomaly, planets.',
companions='Welcome: pyrite, calcite. The pearl oyster is not a companion but part of this species (see below).',
game='''- The award Crystal Eyes counts the **six genera**: elrathia, phacops, asaphus, dicranurus, walliserops, isotelus. All six stay, each told
  from the others at a glance, with fair shares (none under 8%); `astra_genus` = that key in the root metadata always. A genus is not a
  chip by itself, its striking part may be (stalked eyes, trident, ram's horns).
- The award String of Pearls counts the **pearls**: akoya, south_sea, golden, tahitian. On about a fifth of the slabs lie one to three
  oysters with a pearl; `astra_pearls` = the list of those keys in the root metadata. Tahitian and golden are the rare ones.
- **Do not make a legendary walking trilobite**: the game's own awakened one stays for now.
- The sea floor on slabs: connect `scripts/astra/sea_floor.gd` made by the ammonite session (see `REPORT_ammonite.md`); do not edit it.''',
life='only on finds with a slab, through `sea_floor.gd`; a rolled or loose one carries none.')

S['celestine'] = dict(name='Celestine', script='celestine', title='Celestine', like='aquamarine', base='`astra-main` (the game\'s integration branch)',
species='''Strontium sulphate, named for the sky: blocky tabular and prismatic crystals with wedge-shaped ends, pale to deep sky blue, a little milky,
glassy. For reference only: druses, geodes of Madagascar, fans, blades on limestone and sulphur.''',
common='all of the clear stones except rutile, scepter and fire plume: irid, phantom, zoned, iris veil, dendrite, enhydro, anomaly, planets, druzy, silver, twin only if it can be seen, floater, atypical, living druse, coral, bubbles, tufts.',
companions='Welcome: calcite, pyrite. Sulphur would be the classic one, but it is not in your hand yet: leave `companion_slot` for it. Celestine is itself a companion of others: expose `static func companion_piece(seed_v: int, size: float) -> Node3D` — a small spray of blue blades; gold already draws a celestine of its own, the look should agree.',
game='''- Nothing in the game depends on its forms or genes.''',
life=LAND)

S['selenite'] = dict(name='Selenite', script='selenite', title='Selenite', like='calcite', base='`astra-main` (the game\'s integration branch)',
species='''Crystalline gypsum: clear blades and swords, soft, perfectly cleaved, with a silky pearly light inside; swallow-tail twins, ram's horns, satin
spar, the desert rose. For reference only. In the game's data the id is `gypsum`, the player reads "Selenite".''',
common='irid, phantom, zoned, twin, iris veil, dendrite, enhydro, anomaly, planets, druzy, silver, floater, atypical, living druse, coral, bubbles, tufts. No rutile, scepter, fire plume. No inner genes in an opaque form.',
companions='Welcome: celestine only when it exists in this branch (it does not yet), calcite, quartz.',
game='''- The award Glass Half Full counts selenite on **its own rock**, gypsum: some of the finds stand on massive gypsum; `astra_rock` = `gypsum` in the root metadata then, the other rocks
  under their own names.''',
life=LAND)

S['opal'] = dict(name='Precious Opal', script='opal', title='Precious Opal', like='chrysocolla', base='`astra-main` (the game\'s integration branch)',
species='''Hydrous silica with a play of colour: fire that flashes and rolls as the stone turns, in a dark, clear, honey or milky body. For reference
only: seams in brown ironstone (boulder opal), black opal, clear opal, nodules, opal that replaced shells, bones, wood. The rarest and
most precious find of the mine.''',
common='zoned (bands of potch), dendrite (moss in clear opal), enhydro and iris veil in clear bodies, druzy, silver, floater (a loose stone), atypical, living druse, coral, bubbles, planets only in a clear body. No irid (its fire is its own), no anomaly, twin, scepter, rutile, phantom.',
companions='Yours to decide.',
game='''- The game asks elsewhere for opal **in the shape of another mineral** (the old pseudomorphs): keep one such form as `pseudo`, chip
  "<mineral>-shaped", about 6%.''',
life=LAND + ''' Loose stones carry none.''')

S['wood'] = dict(name='Petrified Wood', script='wood', title='Petrified Wood', like='malachite', base='`astra-main` (the game\'s integration branch)',
species='''A tree turned to stone, still a tree to the eye: bark, fibre, growth rings, knots, in jasper, agate, quartz or opal. For reference only: slices,
logs, twigs, driftwood, hollow hearts with crystals. In the game's data the id is `petrified_wood`.''',
common='zoned (rings on a cut face), druzy (in hollows), silver, atypical, floater (a loose piece), living druse (in the heart), coral, bubbles, tufts, dendrite on a pale cut face, irid. Nothing else inner; no twin, scepter, rutile, phantom, anomaly, planets.',
companions='Welcome: quartz, amethyst, calcite, pyrite as fillings of the heart and cracks.',
game='''- The award Fairy Ring needs **honey fungus**, and it grows only on this species: about two finds in five carry it, on bark or the side of
  the trunk, never on the polished face. It is a scan the owner accepted (`SpecFungi`, kind 4): connect it, do not redraw it; gene key
  `shroom_4`, chip "Honey fungus".
- Real bark, wood and tree-end scans are in `godot/assets/textures/` (`pine_bark`, `jolcham_oak_bark_01`, `bark_willow_02`, `sakura_bark`,
  `weathered_wood`, `tree_end`, `onyx`), if you want them.''',
life=LAND + ''' On this species plants grow on the bark side too; a polished face stays clean.''')

S['amber'] = dict(name='Amber', script='amber', title='Amber', like='garnet', base='`astra-main` (the game\'s integration branch)',
species='''The resin of an ancient forest: clear to cloudy, lemon to cognac and cherry, warm light through the whole thickness, often with a creature or a
plant inside. For reference only: drops, flows, sea-worn pebbles, crusted lumps with a window.''',
common='enhydro (a water drop with a moving bubble: natural here), iris veil (the sun spangles are its look), bubbles in the resin as its own thing, druzy, silver, atypical, floater (a loose piece), coral and tufts on the crust, planets, anomaly (at most 5%). No phantom, zoned only as layers of flow, no twin, scepter, rutile, dendrite.',
companions='Pyrite in cracks. No crystals inside the resin.',
game='''- **37 scans are inside, and three awards count each of them**: 22 insects and other creatures, 6 butterflies and moths, 9 plants. All stay
  possible, with fair shares: `scripts/specimen/spec_flower.gd` (`INSECTS`, `BUGS`, `GROUPS`, `SPRIGS`), models in
  `assets/specimen/insects/`. Do not redraw or replace the scans; pose, light, scale and place them your way (the wings of several can
  open). Root metadata: `astra_bug` = the model key, `astra_sprig` = the plant key, whichever there is; both may be in one piece,
  rarely. About three finds in four hold something alive or green.
- The species also has a rare cousin in another mine, simetite (cherry red, blue glow): keep the resin's colour a setting.''',
life='only on pieces with bark or rock on them, through the bridge as the others do; a clean pebble carries none.')

for k, v in S.items():
    t = COMMON.format(key=k, cap=CAP, title_low=v['title'].lower(), **v)
    open(os.path.join(HERE, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
    print(k, len(t))
