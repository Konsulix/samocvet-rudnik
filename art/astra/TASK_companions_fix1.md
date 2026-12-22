# Copper Mountain — companions by the accepted builders

Branch `astra-copper-companions`, made from `astra-main` with all seven Copper Mountain species and their corrections merged. Rules of
`art/astra/TASK.md` hold where they fit. One session, effort as long as it needs; commit after each step; when done, stop.

## The goal
One mineral has one body in the game. Today a companion is a private, simpler copy: the azurite on a malachite is not the azurite the player
finds by itself. The owner wants the companion to be the same accepted mineral, only small.

A companion is built by that species' own builder through its `companion_piece(seed, size)`:

- malachite: azurite, chrysocolla; azurite: malachite; chrysocolla: malachite, quartz, cuprite; native copper: cuprite, calcite, quartz;
  cuprite: native copper, malachite; emerald: calcite, pyrite.
- Aquamarine's schorl keeps its own body until the game has its own tourmaline. Old Adit's species are not to change.
- Where a builder has no `companion_piece` yet (check quartz, calcite, pyrite), add it with the same contract. Adding it must not change
  that species' own finds.

## How it should look
- Seen at first sight on a phone card, grown from the rock or from the host as if they had grown together, not placed on top.
- It stays the smaller of the two and does not hide the host's own gene.
- Body and habit typical for its species, one or a small group; none of its genes, no movement of its own.
- Colour stands apart from the host.

## Do not change
Shares, seeds, layouts, colours and genes of every species; the hosts' look; the shared modules in `common/`; keys and chips of companions.

## Done when
- `art/astra/fix1_companions.png`: every pair, before / after on the same seeds and angle, as game cards, 2 seeds each.
- Private companion bodies and shaders no longer used by anything are removed.
- Seeds 1–2000 of the six hosts: `genes(seed)` equals the built stone and equals the genes before this task.
- `godot --headless --path godot res://tests/astra_check.tscn -- save=x sp=<species>` for the six hosts and quartz, calcite, pyrite: nothing
  new is wrong (native copper has two accepted notes today: twin, zoned).
- `astra_time.gd` on seeds 1–48 of the six hosts with no errors; the worst build stays under 1 s. Give triangles before / after.
- A short Russian report `art/astra/REPORT_companions_fix1.md`: what changed, what you are not satisfied with.
