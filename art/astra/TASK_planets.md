# Planets: spin, Earth & Moon, flares on the Sun

A task on branch `astra-planets` (made from `astra-main`). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_planets.md` with a before/after sheet `art/astra/planets_check.png`. Hard stop 3 hours after you
start; commit after each item. When done, stop.

Your own gene "planets" (`godot/scripts/astra/common/planet.gd`, `planet.gdshaderinc`, the seven species shaders).
The owner loves it and asks for three things. **Your zone: `godot/scripts/astra/`, `godot/shaders/astra/`.** Do not
touch `specimen_builder.gd`, `spec_view.gd`, `reveal.gd`, `museum.gd`, `admin.gd`, `main.gd`.

## Items
1. **Every body turns on its own axis, visibly.** Now `Spin` turns 0.072 rad/s — one turn in ~87 s, nobody sees it.
   Make the turn readable on a phone card within a few seconds: each body its own rate (gas giants faster than the
   rocky ones, Venus slow and backwards, Uranus lying on its side), its own axial tilt (Earth ~23°, Saturn's rings
   follow its tilt), surface features that show the turn (Jupiter's bands and Great Red Spot, Earth's continents and
   clouds drifting slightly faster than the ground, Mars' dark plains and polar cap). Not dizzying: calm and real.
2. **Earth has two versions.** "Earth" as now, and a rarer "Earth & Moon": the Moon (grey, cratered, ~0.27 of Earth's
   size) orbits it inside the same crystal, slowly, passing in front of and behind it (hidden behind Earth, lit by the
   same light). Chip and collection name "Earth & Moon" — a separate gene name. Keep the lottery: Earth & Moon about a
   third of Earth's tickets, taken from Earth, not from the others. The 9-bodies achievement counts either Earth.
   Make `genes(seed)` agree with the build, as now.
3. **The Sun has flares.** Surface boiling (granulation, sunspots drifting with its turn), and from time to time a
   flare: a bright spot flashes, a prominence loop rises off the limb and falls back, the glow around the Sun
   brightens and settles. Every 4–9 s, not in step between stones. It stays inside the crystal.

## Checks
- `genes(seed)` agrees with the build on 40 seeds per species (as you did in fix127).
- Worst build time not worse than now; shaders compile on all seven species (`tests/shader_compile.tscn`).
- Sheet: each of the 10 bodies (Earth & Moon included) at two moments 2 s apart, so the turn shows; the Sun at a
  flare peak and between flares. Do not open Godot windows other than for your shots.
