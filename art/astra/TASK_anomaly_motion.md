# Anomaly — make it alive (prototype on smoky quartz)

A short task on branch `astra-smoky`. Rules of `art/astra/TASK.md` hold. A Russian note **"Аномалия: движение"**
at the top of `art/astra/REPORT_smoky.md`. Hard stop 17:30; a budget may stop you earlier — commit after each step.
When done, stop.

The owner looked at smoky quartz live in the inventory: all good. One wish: **the anomaly is a still colour spot,
the eye slides past it in the inventory.** It should catch the eye at once — something alive and slightly wrong
inside the stone. Fantasy geology: it need not be real, it must not look like a toy.

Direction (yours to shape, these are the owner's words and my reading of them):
- **Ink in water.** From the anomaly's core thin dark tendrils slowly unfurl and curl, like a drop of ink in a glass,
  living inside the crystal and shifting with depth as the stone turns (parallax, not a flat decal).
- **Breathing.** The core swells and fades softly, one breath every 3–4 s. A breath, never a blink.
- **Now and then** (every 10–15 s, irregular) a faint wave of the anomaly's colour runs out along the tendrils.
- Your own ideas beyond this are welcome if they make it more alive.

Limits:
- **Quieter than legendary effects** (lightning, jellyfish, northern lights). The anomaly is an ordinary rare gene and
  shows up often; if it shouts as loud as a legend, legends lose their worth. Noticeable from across the inventory
  tile, but calm.
- **Cheap.** The gene is frequent. Compute the motion only near the anomaly, return early everywhere else; no extra
  passes over the whole stone, no `get_image()`, shaders only under `res://shaders`. Read `art/astra/legend-perf.md`
  (our rules against frame drops on iPhone) before you start.
- **Common, not smoky-only.** The anomaly is a common gene: every species keeps its own colour and shape of it, but
  the motion must be one thing the player recognises on any stone. Put it in the shared include
  `godot/shaders/astra/common/eclipse.gdshaderinc` (or next to it) with a small set of parameters, so the other six
  species (rock crystal, amethyst, gold, alexandrite, calcite, pyrite) can switch it on later by a couple of lines.
  Write in the report exactly what a species must add to use it.
- Do not change anything else on smoky quartz.

## Done when (then stop)
- A frame sheet `anomaly_motion_smoky.png`: 3 anomalous seeds × 6 moments over ~5 s, plus the same seeds before.
- A short video `anomaly_motion_smoky.mp4` (~8 s, the stone turning slowly) of one seed, in the game card.
- `astra_time.gd name=smoky seeds=1-48`, one run, no errors; and the GPU cost of one anomalous card against the same
  card without the motion (a few runs, the number in ms). Commit.
