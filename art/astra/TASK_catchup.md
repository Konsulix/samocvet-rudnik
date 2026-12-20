# Catch-up: fluorite and garnet get today's common modules

A task on branch `astra`. Rules of `art/astra/TASK.md` hold. A Russian note **"Общие модули"** at the top of
`art/astra/REPORT.md` (fluorite) and `art/astra/REPORT_garnet.md` (garnet). Hard stop 3 hours after you start; a
budget may stop you earlier — commit after each step. Do fluorite first, then garnet. When done, stop.

Fluorite and garnet were finished yesterday, before today's common modules. Every other species now has them; bring
these two level. The prototypes live in sibling worktrees (other branches of this repository) — read them there, port
them here (copy the shared files under `scripts/astra/common/`, `shaders/astra/common/`, the life bridge, and the
bridge in `godot/scripts/specimen/specimen_builder.gd` that passes the find's `integ` to builders taking opts), and
wire them in the way each report says. Do not edit the sibling worktrees.
`B = C:\Users\Максим\Documents\samocvet-rudnik\.claude\worktrees`

- **Living anomaly** — `B\astra-smoky`, shared `godot/shaders/astra/common/eclipse.gdshaderinc`; top of
  `art/astra/REPORT_smoky.md`. On a sceptre it covers the whole crystal.
- **Enhydro variety, pockets along the axis, the bubble sloshing with the stone's motion** — `B\astra-amethyst`,
  `godot/scripts/astra/common/enhydro.gd`; top of `art/astra/REPORT_amethyst2.md`.
- **Wave 2** (rainbow film by area, label with the share e.g. "Rainbow film 63%"; one **Phantom** gene with
  variations — any ghost/chlorite variants fold into it; zoned; floater; living druse; coral; our bubbles; `atypical`
  rare at 5–8%, ordinary layouts are looks with no chip and no price) and the **life bridge** (our real growth code on
  your rock: moss cushions, clumped flowers and mushrooms, many mountain violets, big ferns; roots on rock, crowns may
  hang over the rim; nothing inside a crystal; butterflies landing mostly on rock and plants) — `B\astra-quartz`; top
  of `art/astra/REPORT_quartz.md` and its table of what each species should do. A rollout already done on another
  species shows the way: `B\astra-calcite\art\astra\REPORT_calcite.md` («Общие модули»).
- Fluorite: your *silver lace* is the common gene **Dendrite** (key `inkspots`, label "Dendrite"); *iris veil* stays.
  Garnet is opaque-ish: phantom, zones, enhydro and dendrite only where they can be seen through it; say what you
  left off and why.

Keep everything the owner already accepted on these two species as it is (fluorite's bands, Moon gate, Cascade etc.;
garnet's looks).

## Done when (then stop)
- Sheets `catchup_fluorite.png` and `catchup_garnet.png`: each new or changed gene on 2–3 seeds in the game card,
  4 seeds mixing 4–5 genes, 2 with the life layer on.
- Frequencies over 1–2000 seeds each; `astra_time.gd name=fluorite seeds=1-48` and `name=garnet seeds=1-48`, no
  errors; life layer cost. Commit.
