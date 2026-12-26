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

## Freedom
The species is yours: forms, layouts, colours, rock, presentation, and **your own genes — as many as the stone gains from**; variety
of genes is your strength. Fantasy geology: it need not be real, but it must never look like a toy (no plastic, candy, icons, neon).
Real deposits only for plausibility, not as a pattern. The goal: the most beautiful and interesting specimen, a reward a player is
delighted to find. What matters most: **the compositions and the look of the stone itself.** Anything called a "hint" here is only a
hint: take it, turn it over or leave it.

The mine is **Whalebone Cove**: an old whaling station on a cliff over a cold northern sea. The mine goes down under the sea floor;
below it the Kraken sleeps. So its stones belong to the sea: tide, depth, pressure, cold light from above, things that lay on the
bottom for a very long time. Fantasy genes may draw on that, never literally (no tentacle icons, no cartoon anchors): a stone that
seems to remember the sea.

## Own fantasy genes — the owner wants more of these
Give this species **at least 4–6 own genes, and at least 2–3 of them impossible in nature** — what makes the stone magical rather
than merely real. Fantasy vs toy: impossible in *meaning*, real in *material and light*. Light inside that behaves as if alive; an
inclusion that cannot exist; a stone that answers time, touch, tilt or the card; a structure no geology makes. Not cartoon colours,
not plastic, not icons. Fantasy genes are never folded into a common gene, even if they faintly resemble a phenomenon. Mark every
gene in the report "реальный" or "фэнтези".

## What the owner wants (lessons of sixteen earlier species)
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path; what is inside is
  inside, rendered in the ray — never painted on top. Opaque stone reads as its real material (silky, waxy, metallic, bone, bark),
  never as clay or plasticine. Highlights are reflections of faces, no starbursts. Imperfection by the seed; near-perfect is rare.
- **What he sent back last time**, so do not repeat it: one bright even colour ("make it darker and deeper, less plastic"); hard
  white patches of light on faces; an even glowing rim along the edges and faces too smooth (candy); the same small spots all over;
  grains that look like scattered beads instead of having grown there; flat ribbons "like a drawn DNA pattern"; a frame that looks
  like a molecule made of sticks; "stars" that are dots on the surface instead of far inside; a gene that is there by the list and
  cannot be seen on a phone card.
- **A gene must be noticed at first sight on a phone card**, from the front, and still look like stone.
- **The rock matters as much as the stone**: contrast with it (2–3 rock colour types by the seed); reads as stone on the card and up
  close (big break planes, a broken underside, fresh break vs weathered crust, no wet plastic or coal, no pale bun of dough); never
  fights the stone; nothing repeats identically on every find; the stone grows into it, contact shadows.
- Small pieces are not toys: uneven, bowed, partly milky, never a row of identical prisms.
- Work from imagination: do not look for photo references — interest and beauty over realism, never a toy.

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
species='''The most common find of the mine (a third of what is dug here), so it must stay interesting the thirtieth time.
A shell of a dead sea turned to stone: whorls, ribs, the fern-like suture lines, chambers inside, and ammolite — mother-of-pearl
turned into plates of fire. Our old generator had whole shells loose and on a slab of sea floor, a sawn and polished half with
chambers (calcite, pyrite, agate, empty with crystals), uncoiled heteromorphs, a pyritized shell, a brood, a shell crushed in shale.
- What the owner loves: **dead organic form + mineral transformation + living overgrowth**, opal and crystals growing over an
  organism; the find as an event. Flat grey-brown fossils bore him.
- What is weak today: most shells are the same dull beige, like modelling clay; the shell lies on the slab as a separate thing.
- He should feel: this was alive, and the stone has been busy with it ever since.
- It is a fossil: the spiral stays readable at a glance whatever has happened to it.''',
common='irid (ammolite is not it: ammolite is this species\' own fire), zoned on a cut face, druzy (inside chambers), silver, atypical, floater (a loose shell), living druse, coral, bubbles, tufts, living tide if you find a good place. No phantom, enhydro, iris veil, dendrite, anomaly, planets, twin, scepter, rutile.',
companions='Welcome: pyrite, calcite, quartz.',
game='''- An award counts the **colour of ammolite**: red, green, blue, violet. Keep ammolite as a gene with
  its area on the chip ("Green ammolite 73%") and put `astra_fire` = `red|green|blue|violet` in the root metadata when there is any.
  Blue and violet are rare. High area is rare and precious.
- The sawn half with chambers and the uncoiled shell were liked: keep both ideas, drawn your way.
- **You make the sea floor bridge for the whole mine.** On a slab, instead of land plants, the game grows a living sea floor from scans
  the owner has accepted (weeds, corals, stars, shells, crabs that walk, fish and giants that swim past:
  `scripts/specimen/spec_reef.gd`, seven awards count them). Do not redraw them. Write `scripts/astra/sea_floor.gd`: it takes your slab,
  the places that are taken and the seed, calls `SpecReef.genes/grow` and returns what grew under the same keys (`sea:<model>`).
  Nothing in it may be about ammonites: the trilobite session connects it after you. List how to connect it in the report. Sun
  through water and bubbles (`spec_sea.gd`) belong to it too. Do this part early and commit it on its own.''',
life='only on finds with a slab, and only through your `sea_floor.gd` (no land plants, moss, mushrooms or butterflies on a sea floor); loose and sawn shells carry none.')

S['trilobite'] = dict(name='Trilobite', script='trilobite', title='Trilobite', like='ammonite', base='`astra-cove-ammonite` (so that the sea floor bridge is already here)',
species='''An animal with stone eyes. The rarest fossil of the mine and the one with a face: the player looks at it, and it looks back.
Our old generator had six genera, whole on a slab, prepared on a carved plate, rolled into a ball, a split nodule with its imprint,
mass plates; black, brown calcite, cream, pyrite and opal shells; a healed bite, a moult, legs and antennae in pyrite; eyes with
lenses that flash one by one as it turns; pearl oysters beside it.
- What the owner loves here: the eyes, the spines, the rolled one, pearls, opal replacement, legs in pyrite.
- What is weak today: on the card the animal is a flat brown patch lost among weeds and shells; the pale one is a slab of plaster.
  The animal must be the hero: read at once, lit well, clearly standing out of the rock.
- He should feel: it only just stopped moving.''',
common='irid, silver, druzy (in the nodule), atypical, living druse, coral, bubbles, tufts, zoned only if it can be seen. No inner genes of clear crystals, no twin, scepter, rutile, anomaly, planets.',
companions='Welcome: pyrite, calcite. The pearl oyster is not a companion but part of this species (see below).',
game='''- The award Crystal Eyes counts the **six genera**: elrathia, phacops, asaphus, dicranurus, walliserops, isotelus. All six stay, each told
  from the others at a glance, with fair shares (none under 8%); `astra_genus` = that key in the root metadata always. A genus is not a
  chip by itself, its striking part may be (stalked eyes, trident, ram's horns).
- The award String of Pearls counts the **pearls**: akoya, south_sea, golden, tahitian. On about a fifth of the slabs lie one to three
  oysters with a pearl; `astra_pearls` = the list of those keys in the root metadata. Tahitian and golden are the rare ones.
- **Do not make a legendary walking trilobite**: the game's own awakened one stays for now.
- The sea floor on slabs: connect `scripts/astra/sea_floor.gd` made by the ammonite session (see `REPORT_ammonite.md`); do not edit it.
  Never let weeds or crabs stand in front of the animal.''',
life='only on finds with a slab, through `sea_floor.gd`; a rolled or loose one carries none.')

S['celestine'] = dict(name='Celestine', script='celestine', title='Celestine', like='aquamarine', base='`astra-main` (the game\'s integration branch)',
species='''The sky under the sea: tabular and prismatic crystals of the softest blue, in druses, in geodes of Madagascar, in fans on sulphur.
The only truly tender stone of the mine.
- What is weak today: pale grey crystals with a rainbow over them, on a yellow bun of rock; it could be any white quartz. The geode is
  a cut cup with floating dots.
- The owner wants colour with depth: a blue that is almost nothing in a thin edge and a real sky in the thickness. Not baby blue
  plastic, not aquamarine: celestine is softer, a little milky, its crystals are blocky with wedge-shaped ends.
- He should feel: a piece of weather locked in a stone.
- It strongly needs contrast: a dark or warm rock, or its own white bed, never a pale yellow lump.''',
common='all of the clear stones except rutile, scepter and fire plume: irid, phantom, zoned, iris veil, dendrite, enhydro, anomaly, planets, druzy, silver, twin only if it can be seen, floater, atypical, living druse, coral, bubbles, tufts.',
companions='Welcome: calcite, pyrite. Sulphur would be the classic one, but it is not in your hand yet: leave `companion_slot` for it. Celestine is itself a companion of others: expose `static func companion_piece(seed_v: int, size: float) -> Node3D` — a small spray of blue blades; gold already draws a celestine of its own, the look should agree.',
game='''- A geode is loved in this species: keep it as one of the presentations, whole forms by your choice (amethyst has your crescent and
  geode: do not repeat them, find celestine's own).
- Nothing else depends on it: the freest species of the seven.''',
life=LAND)

S['selenite'] = dict(name='Selenite', script='selenite', title='Selenite', like='calcite', base='`astra-main` (the game\'s integration branch)',
species='''Gypsum of the deep: clear blades and swords with a silky inner light, swallow-tail twins, ram's horns, satin spar that glows along its
fibres, the desert rose. In the game's data the id is `gypsum`, the player reads "Selenite". It is the second most common find here
and the cheapest: the player meets it often, so it must charm, not only fill the pool.
- What is weak today: white planks with a rainbow stuck on them, standing in a yellow bun of rock; the owner says of such things "plastic".
- What he liked before: the desert rose of thin sandy blades; clear blades as in the Cave of Crystals; long bent forms.
- It is soft and perfectly cleaved: light runs along the plate and wakes silk inside; edges are thin and clear, bodies slightly milky.
- He should feel: moonlight that has set hard.''',
common='irid (rare and weak here: the rainbow is what made it look like plastic), phantom (sand hourglass inside a blade is its natural look), zoned, twin (swallow-tail: it must be seen at once), iris veil, dendrite, enhydro, anomaly, planets, druzy, silver, floater, atypical, living druse, coral, bubbles, tufts. No rutile, scepter, fire plume. In an opaque desert rose nothing inner.',
companions='Welcome: celestine only when it exists in this branch (it does not yet), calcite, quartz.',
game='''- The award Glass Half Full counts selenite on **its own rock**, gypsum: about a third of the finds with rock stand on white or grey massive
  gypsum (it must still contrast: dirty, layered, stained by clay); `astra_rock` = `gypsum` in the root metadata then, the other rocks
  under their own names.
- The desert rose stays, as a signature form or an ordinary one, by your judgement; it is known to players as "Desert rose".''',
life=LAND)

S['opal'] = dict(name='Precious Opal', script='opal', title='Precious Opal', like='chrysocolla', base='`astra-main` (the game\'s integration branch)',
species='''The jewel of the mine: one find in thirty, the most expensive. Fire that lives in a stone made of water.
Our old generator had boulder opal (veins and faces in brown ironstone), a loose black opal, a milky jelly opal, an opal egg split in
halves; the fire is a mosaic of angular patches, each flashing at its own angle.
- What is weak today: the fire is a flat stained-glass picture on the surface, equally bright everywhere, in neon colours; the jelly
  opal is a glowing piece of soap.
- What the owner wants: depth. Fire at different depths inside a dark or honeyed body, asleep until the stone turns, then rolling
  across; big quiet areas next to it. Rare red. The rock and the opal are one thing: it filled a crack, a hollow, a bone.
- **He loves opal that replaced something once alive** (an opal claw, shell, tooth, wood, vertebra). That is the richest vein of this
  species: use it.
- He should feel: he found treasure, and it is awake.''',
common='zoned (bands of potch), dendrite (moss in clear opal), enhydro and iris veil in clear bodies, druzy, silver, floater (a loose stone), atypical, living druse, coral, bubbles, planets only in a clear body. No irid (its fire is its own), no anomaly, twin, scepter, rutile, phantom.',
companions='Few or none: it needs no help. Its rock is part of it.',
game='''- The kinds of fire (its pattern and its rarest colours) are natural own genes of this species; a collector would name them.
- The game asks elsewhere for opal **in the shape of another mineral** (the old pseudomorphs): keep one such form as `pseudo`, chip
  "<mineral>-shaped", about 6%.
- A tap on the opal egg made it rain and wetted the stone, and the fire woke. The owner liked that: if you keep a dry, milky opal that
  wakes when wet, read how `SpecView` does it (`_wet`, `_eggs`, `opal_rain`) and stay compatible with it.''',
life=LAND + ''' Loose stones carry none.''')

S['wood'] = dict(name='Petrified Wood', script='wood', title='Petrified Wood', like='malachite', base='`astra-main` (the game\'s integration branch)',
species='''A tree that became a stone without forgetting it was a tree. In the game's data the id is `petrified_wood`.
Our old generator had a polished slice with rings, a broken log, an opal twig, driftwood with an opal or a glowing crystal in the
split; jasper colours; quartz, amethyst or citrine in a hollow heart; honey fungus on the bark, bark-beetle galleries, an iron staple.
- What the owner loved: driftwood with fire or a crystal in the split, the hollow heart with crystals, mushrooms on the dead wood,
  long twisted grain. Slices like a sausage cut bored him, and "a sausage with warts" was his word for an early log.
- What is weak today: the log is a smooth cork; the slice is flat with a drawn star; bark, wood and stone are not told apart.
- Three materials must be felt at once: bark that still breaks like bark, wood fibre, and the polished stone it has turned into.
- It has lain under the sea: worn, bored, bleached wood belongs here.
- He should feel: count the rings, and the tree is still going on.''',
common='zoned (rings on a cut face), druzy (in hollows), silver, atypical, floater (a loose piece), living druse (in the heart), coral, bubbles, tufts, dendrite on a pale cut face, irid. Nothing else inner; no twin, scepter, rutile, phantom, anomaly, planets.',
companions='Welcome: quartz, amethyst, calcite, pyrite as fillings of the heart and cracks.',
game='''- The award Fairy Ring needs **honey fungus**, and it grows only on this species: about two finds in five carry it, on bark or the side of
  the trunk, never on the polished face. It is a scan the owner accepted (`SpecFungi`, kind 4): connect it, do not redraw it; gene key
  `shroom_4`, chip "Honey fungus".
- Real bark, wood and tree-end scans are in `godot/assets/textures/` (`pine_bark`, `jolcham_oak_bark_01`, `bark_willow_02`, `sakura_bark`,
  `weathered_wood`, `tree_end`, `onyx`): use them, do not draw bark by noise.''',
life=LAND + ''' On this species plants grow on the bark side too; a polished face stays clean.''')

S['amber'] = dict(name='Amber', script='amber', title='Amber', like='garnet', base='`astra-main` (the game\'s integration branch)',
species='''A drop of a warm forest thrown out by a cold sea. The player opens it to see **who is inside**.
Our old generator had a flat pebble with one insect or plant lying in the middle, honey, lemon, cognac and cherry resin, flow lines, dust,
bubbles, sun spangles.
- What the owner values: the animals and plants inside are real scans, accepted. The resin was praised once it became clear and lit
  from behind.
- What is weak today: every find has one composition, a yellow lozenge with a black silhouette pinned in the centre; the insect is a
  dark cut-out with no volume; the edge is a pale outline like a sticker.
- The insect must have volume and light on it through the resin: legs, wings, eyes; caught in the middle of something, not laid out.
  The piece has its own shape and story: a drop, a flow over bark, a pebble worn by the sea, a crusted lump with a window.
- He should feel: it blinked a moment ago.''',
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
    t = COMMON.format(key=k, cap=CAP, **v)
    open(os.path.join(HERE, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
    print(k, len(t))
