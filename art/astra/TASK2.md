# Round 2 — Amethyst: less game-like crystal, four new genes

The owner looked at your amethyst in the game, next to ours, blind. Your result won on colour, composition and rare
forms. Keep all of that. Two things to change, then four genes to add. Work only on `amethyst.gd` (and its shaders and
helpers); leave Aster Opal as it is.

All rules of `TASK.md` still hold (what you may not read, where you may write, mobile limits, commit often, no push). Your usage limit is short (about 40 minutes of work per window): do the items in order,
commit after each, and keep `REPORT.md` current (a short Russian section "Раунд 2" at the top) so that stopping at any
moment loses nothing.

## 1. The crystal: transparent, not painted (most important)

Right now the prism reads as an almost opaque, saturated gem icon with bands painted inside. The owner wants it a step
toward real quartz, while staying beautiful:

- **Transparency.** Quartz is clear. Through a crystal you should see what is behind it — the background, the
  neighbouring crystals, the agate — bent by refraction. The violet is in the body of the stone: deeper where the light
  travels farther (thick parts, the tip, looking along the prism), paler at thin edges. Inner phantoms, zones and veils
  stay, but as things *inside clear glass*, not as paint on the surface.
- **Edges.** Remove the star/cross sparkles and flash glints on the edges and tips. Highlights should be reflections of
  the light on a face: long, shaped like the face, sliding across it as the stone turns. Fine edge light is fine;
  starbursts are not.
- **Keep:** the hero prism, the rich colour, the agate plate under the crystals (the owner likes it a lot), the rare
  forms (crescent geode, cathedral, sceptre, twins…), sun silk, pyrite, snow roses, spirit.

Check it the same way as before: the six cards and a close-up, and compare with your previous `final_amethyst.png`.
The colour must not wash out to pale lilac — clear *and* deep violet.

## 2. Four new genes (rare traits on the amethyst)

Only what each gene *is*. How to make it is yours. Each one: a gene in `astra_genes`, a point in `grown` where it
actually grew (so the card's thread leads to it), a chance you choose (rare, 8–20%), visible at card size.

- **moss** — soft cushions of moss growing on the rock: in its hollows, at the feet of the crystals, along cracks in the
  agate plate. Never on the crystal faces. Several cushions of different size, living green, soft and velvety.
- **fern** — young fern fronds growing out of cracks in the rock, rising up and outward beside the crystals; one or a
  few, some still curled. A plant, not a crystal: it should read as alive.
- **mushrooms** — a small group of little mushrooms on the rock, of different ages (a cap still closed, one open, one
  small), standing on their stems.
- **gas bubbles** — bright, glassy bubbles of gas hanging in the air above and around the base of the stone, as if it
  breathes gas: different sizes, clustered near the rock, a few drifting higher. Not inside the crystal.

None of them may grow inside a crystal or float off the stone (except the bubbles, which hang in the air on purpose).

Make the plants yourself, by any means `TASK.md` allows (code, shaders, your own generated images, Blender). Do not
use the game's own plant models in `godot/assets/specimen/` — the owner wants to see what you make. A warning from our
side: plants made purely as code geometry tend to look stiff and poor next to beautiful crystals; aim for them to read
as alive at card size.

## 3. Done when

- Six amethyst cards (same seeds as before where the forms still show; add seeds showing each new gene), saved as
  `final_amethyst_r2.png`, and a close-up `closeup_amethyst_r2.png`.
- `astra_time.gd` on seeds 1–48: build under 1 s on a worker thread, triangles within the limit.
- `REPORT.md` "Раунд 2": what changed, chances of the new genes, before/after, honest weak points.
