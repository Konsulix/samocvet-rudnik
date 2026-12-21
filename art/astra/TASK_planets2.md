# Planets, round 2: made of stone, not of a textbook

A task on branch `astra-planets` (continue from its tip). Rules of `art/astra/TASK.md` hold. A Russian report
`art/astra/REPORT_planets2.md` and a sheet `art/astra/planets2_check.png` (same seeds and angles as
`planets_check.png`: before = current tip, after = yours). Hard stop 3 hours after you start; commit after each step.
Do not open Godot windows other than for your shots.

The owner looked at `planets_check.png`: spin, the Moon and the flares are good, keep them. But several bodies look
like toys: Earth is a cartoon globe (flat saturated blue sea, flat green-yellow continents, white blob clouds), Jupiter
a striped candy with a perfect red oval, Saturn a cream plastic toy. Mercury, the Sun, Mars, Uranus, Neptune are
closer, still too "painted". Our rule for fantasy genes: **impossible in meaning, real in material and light.** The
planets keep only the first half.

## What to do (only in the shared `common/planet.gdshaderinc` / `common/planet.gd` — no per-species work)
1. **Each body is made of a real stone that resembles it**, with that stone's own texture, grain, polish and light:
   - Earth — lapis lazuli sea with pyrite flecks, malachite continents (banded), clouds of milky quartz;
   - Moon — grey moonstone / labradorite with soft craters;
   - Jupiter — banded agate (wavy, uneven bands, not stripes), the Great Red Spot a carnelian eye with rings;
   - Saturn — onyx/chalcedony banding, the ring a thin sheet of mica: glittering flakes, gaps, translucent;
   - Mars — red jasper with darker plains, the polar cap white quartz;
   - Mercury — hematite / iron meteorite (Widmanstätten hint), craters;
   - Venus — honey calcite or yellow opal with soft swirling clouds;
   - Uranus — aquamarine, Neptune — sodalite (deep blue with white veins) and the dark storm;
   - Sun — fire opal glowing from inside; granulation, spots and flares stay.
   Every body must still be recognisable in a row of nine by pattern and colour. Lower saturation; no flat fills.
2. **Size**: about a quarter of the host crystal (now about a third), still inside the clear window.
3. **One light tint from the host glass**, in the shared function only: the planet is seen through the glass, so the
   absorption the ray already carries (`sigma`) tints it lightly (amethyst — a lilac haze, smoky — brown, rock crystal
   — almost nothing). One coefficient, easy to set to zero; say its value in the report. No per-species optics
   (no blur, no doubling at faces).

## Checks
- `genes(seed)` agrees with the build on 40 planet seeds per species; zero inner-gene overlaps as before.
- Worst build time not worse; shaders compile on all seven species.
- The sheet as before, plus one row: all ten bodies side by side at card size, to judge "toy or stone".
