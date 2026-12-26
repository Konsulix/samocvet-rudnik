# Amber — Whalebone Cove

A task on branch `astra-cove-amber`, made from `astra-main` (the game's integration branch). You work as a second developer on the game's own code: write inside
`godot/scripts/astra/`, `godot/shaders/astra/`, `godot/assets/astra/`, `art/astra/` (a test key elsewhere only if you truly need
it, and say so); read the rest of the game freely. The contract and mobile limits of `art/astra/TASK.md` hold; its "do not read"
rule no longer does. New builder: `godot/scripts/astra/amber.gd`, `const TITLE := "Amber"`. A Russian report
`art/astra/REPORT_amber.md`, kept current after every step.

## Budget: 4% of the week for this iteration
You are free to keep improving, inside a hard share: **this iteration may use at most 4% of the owner's weekly Codex limit.**
After every step run `py art/astra/cove/share.py amber`: it prints how much of your share is used. Plan by it:
- by 40%: the body, the rock and the layouts stand and look good on the card; committed;
- by 75%: genes, signature forms, hooks; committed;
- the rest: the sheets, the report, one more polishing round.
- **At 85% stop improving**: finish the sheets and the report, commit, stop. At 100% you are stopped from outside, in the middle of
  whatever you do, so commit after each step. Most important first. Unspent share is fine; when the stone is done, stop.
Most of the cost is re-reading a long context: read files in parts, keep tool output short, do not print whole files or logs, look
at one combined sheet instead of many single pictures. Never save on the quality of the picture.

## The species
A drop of a warm forest thrown out by a cold sea. The player opens it to see **who is inside**.
Our old generator had a flat pebble with one insect or plant lying in the middle, honey, lemon, cognac and cherry resin, flow lines, dust,
bubbles, sun spangles.
- What the owner values: the animals and plants inside are real scans, accepted. The resin was praised once it became clear and lit
  from behind.
- What is weak today: every find has one composition, a yellow lozenge with a black silhouette pinned in the centre; the insect is a
  dark cut-out with no volume; the edge is a pale outline like a sticker.
- The insect must have volume and light on it through the resin: legs, wings, eyes; caught in the middle of something, not laid out.
  The piece has its own shape and story: a drop, a flow over bark, a pebble worn by the sea, a crusted lump with a window.
- He should feel: it blinked a moment ago.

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
See how a neighbour uses them (`REPORT_garnet.md` first) and the table `docs/astra-gene-matrix.md`. A common gene that has a shared
module **is** that module: the species only sets it up (colour, density, place). Do not write a private version, do **not** edit
shared modules or other species' files; if settings are not enough, say in the report what is missing.

## The gene rule (the owner's decisions)
- **Common genes** — one name for the player, a closed list; give the shared module this species' look: rainbow film (`irid`, by area,
  chip "Rainbow film NN%", always still), phantom (only a repeated form of the crystal seen inside it), zoned, twin, scepter, rutile,
  iris veil, dendrite (`inkspots`), enhydro, anomaly (at most 5%, clear stones only), druzy, silver, floater, atypical, living druse
  (`sprout`), coral, bubbles (ours), tufts, planets (clear stones only), living tide (`living_tide`: colour that crawls over a
  surface). Only where the stone can show it. **For this species:** enhydro (a water drop with a moving bubble: natural here), iris veil (the sun spangles are its look), bubbles in the resin as its own thing, druzy, silver, atypical, floater (a loose piece), coral and tufts on the crust, planets, anomaly (at most 5%). No phantom, zoned only as layers of flow, no twin, scepter, rutile, dendrite.
- The names Malachite mirage, Keeper's loom and Hidden horizon belong to Copper Mountain: not here.
- A variation of a common phenomenon is **the look of that common gene** (same name), not a new gene.
- **Own genes** — invented for this stone; keys start with `amber_`, the player name is short, says what is seen, and is unique in the
  game (six other cove species are being made at the same time: avoid the obvious words "tide", "sea", "Kraken" in names).
- **Forms, three steps:** an ordinary layout — no chip, no price; `atypical` — common, 5–8%, a truly odd form; a **signature form** —
  rare (≤ 10%), recognisable at a glance, with its own collectors' name — its own gene with a chip.
- **A colour is a gene only when it is another colour, not a shade**: one a player knows at once with no second stone beside it. A
  shade, and the species' most usual colour, stay with no chip, price or callout. The colour key always goes in the root metadata.
- Limonite and other stains of the rock are never genes.
- **Companions**: only species the game already has in your hand, each switchable by a flag, all together on no more than a third of
  the finds. Pyrite in cracks. No crystals inside the resin.
- Legendary effects are not part of this task.

## What the game counts on
- **37 scans are inside, and three awards count each of them**: 22 insects and other creatures, 6 butterflies and moths, 9 plants. All stay
  possible, with fair shares: `scripts/specimen/spec_flower.gd` (`INSECTS`, `BUGS`, `GROUPS`, `SPRIGS`), models in
  `assets/specimen/insects/`. Do not redraw or replace the scans; pose, light, scale and place them your way (the wings of several can
  open). Root metadata: `astra_bug` = the model key, `astra_sprig` = the plant key, whichever there is; both may be in one piece,
  rarely. About three finds in four hold something alive or green.
- The species also has a rare cousin in another mine, simetite (cherry red, blue glow): keep the resin's colour a setting.

## Game hooks (from the start)
- `static func build(seed_v: int, opts := {}) -> Node3D`; `opts.integ` 0–100 → Pristine (88+) / Fine (70–87) / Chipped (50–69) /
  Damaged (<50) — damage by the stone's own nature.
- Life: only on pieces with bark or rock on them, through the bridge as the others do; a clean pebble carries none.
- Rock share by seed 20/35/45 (`common/rock_share.gd`, `static func rock_share(seed_v)` + root meta `rock_share`) where the find has
  rock; weight from the true volume (`mass`), rock meshes meta `base`.
- Genes in root meta `astra_genes` (key → chip), points in `grown`; a fast `static func genes(seed_v) -> Dictionary` that returns the
  same keys without building.
- Worst build < 1 s, < 200k triangles; shaders as files under `godot/shaders/astra/`, early exit in fragment. Measure and report the
  cost of a frame; do not make the picture poorer for it.

## Tools
Godot: `$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe`. After new files `& $G --headless --path godot --import`.
Card snapshot: `powershell -File art/astra/shot.ps1 amber <seed> <C:\full\out.png> [delay] [1=callouts]`; build time:
`& $G --headless --path godot -s res://tests/astra_time.gd -- name=amber seeds=1-48`. Look at your PNGs yourself.
Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.

## Done when (then stop)
- `art/astra/final_amber.png`: 6 seeds, different and all good; `art/astra/genes_amber.png`: game cards for **every** gene, signature
  form and companion (2 seeds each, where it is visible), 4 seeds mixing 4–5 genes, one stone in the four conditions, 2 with life on.
- The Russian report lists every gene / form / companion: name, key, "реальный/фэнтези", share over seeds 1–2000 (via `genes()`), seeds
  that show it, where it is visible; what is weak, honestly; the share of the week used.
- `genes(seed)` equals the built stone on 200 seeds; `astra_time.gd` on seeds 1–48 without errors; life-layer cost.
- Commit (never push, never switch branches, never touch other worktrees). Then stop.
