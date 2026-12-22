# The other genes live on in the gem — part A: the common ones

The owner looked at your Horsetail and Rutile: **«excellent — now do the other genes too, the most different ones»**: what is
inside the crystal, its colours, and also **films on the surface**. Continue your system (`shaders/astra/gem_inside.gdshaderinc`,
`scripts/astra/gem_inside.gd`, `REPORT_gem_genes.md`); `astra-main` is merged in, gene names are the current ones.

**TIME LIMIT 60 minutes** (start time at the top of the report); at +48 stop improving and deliver. The week's quota is nearly
gone and may cut you off at any moment: **commit after every gene or pair of genes**, most frequent first; few shots.

## The goal
Each gem personal and worth cutting for. At a phone card's first glance the gene is **recognised as the one the player saw in
the rough** (look at how you drew it there) and still belongs to a faceted, transparent, fiery gem. Every gene its own
character — twelve genes must not become twelve kinds of haze. How is your call. What you learnt on the plume holds: readable
as one thing through the table, held *in* the glass, tied to the facets' light, alive in the turn. Dislikes as before: decals,
plastic, cloudy or dirty gems, noise, a gem duller than without.

## The genes, in this order (key — badge — species: seeds that have it)
1. `phantom` — Phantom — quartz 18,30 · smoky 30,71 · amethyst2 7,32 · calcite 163 · alexandrite 3 · fluorite 5 · garnet 337 · emerald 71 · aquamarine 7
2. `irid` — "Rainbow film NN%" — quartz 103 · amethyst2 16 · fluorite 16 · garnet 2 · emerald 96 · azurite 2 · cuprite 9. **New: a film on the
   polished facets.** The gem must stay transparent, not turn into metal or a CD. The badge's percent is its area.
3. `zoned` — Zoned — quartz 7 · amethyst2 48 · fluorite 54 · garnet 51 · emerald 176 · aquamarine 15 · azurite 5; `ametrine` — amethyst2 5,157;
   `bands` — Rainbow bands — fluorite 122,142. The gem has a crude old two-colour (`zone_k`, `body2`; no longer set for your
   stones): use or replace it, only the colours should be those of that very stone's rough.
4. `iris_veil` — quartz 108 · smoky 66 · amethyst2 1 · aquamarine 31 · emerald 36; `inkspots` — Dendrite — smoky 5 · quartz 159 · calcite 764 · emerald 67
5. `enhydro` — quartz 50 · aquamarine 10 · fluorite 31 · emerald 168. Water with a living bubble: it rises as the gem is turned, lags,
   settles (as in your roughs). It must work on the card, where the player turns the gem, and not break at the wheel.
6. `chlorite` — Chlorite garden — fluorite 91; `fire_plume` — quartz 169 · amethyst2 74; `anomaly` — the living one — quartz 23 · garnet 31 · emerald 91

Own genes of the species (looms, tides, trapiche, silk…) are the next task — leave room for them, do not start them.

## Together
A stone often has 2–3 of these at once. They must not fight: each still readable, one composition. Check at least:
quartz with phantom+rutile, garnet with horsetail+irid, fluorite with bands+enhydro (the test's `genes=a,b` forces any set).

## Game side (mine, ready)
`dress()`/`marks()` now get `keys` as a Dictionary key → badge (so the percent is there; `in`/`has` work as before). It also carries the
stone's colour gene (e.g. `demantoid`) — nothing to draw. A gene without a mark gets a default callout. If a gene needs a frame's
time (the bubble), put the node/script where the card's and the wheel's gem both have it, without editing the lapidary's rules.
**Do not touch** `lapidary.gd` at `_next_step`, `_hit`, `_process`, the dial and sound — another session is working there.

## Must hold
- A gem without genes: to the pixel (`same.py`, max 0) and no dearer. **Mind the phone**: the shader is heavy already; a gem should
  pay only for the genes it has (variants, early exits — your call). Measure: frame time of the gem viewport without genes, with each
  gene, and with three at once. No NaN on Metal (no `normalize(0)`, no `pow` of a negative). A new shader file must be under `res://shaders`.
- All six cuts intact (at least a glance at rose, emerald and pear for one gene of each kind).

## Your shots
`godot --path godot --resolution 585x1266 res://tests/gem_genes.tscn -- save=gg quiet stones=quartz:18,garnet:2 px=640 out=<abs folder>`
(rough | gem now | gem with genes; `cards`, `callouts=1`, `spin=N`, `genes=a,b`, `cut=<id>`, `plain`).

## Deliver, then stop
- Code committed step by step (Russian, `Co-Authored-By: GPT-6.3 Astra <noreply@openai.com>`).
- `art/astra/gem_genes3_check.png`: one row per gene (rough / gem now / gem with it), and the three combinations.
- Russian section on top of `art/astra/REPORT_gem_genes.md`: what is done, what is not, weak points, the table of costs.
