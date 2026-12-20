# Round 3 — Amethyst: the living genes from real scans, gas bubbles as glass

The owner looked at round 2. The crystal step is good; keep it. The four new genes read cartoonish next to the game's
own ones — flat clean colour, no fine texture (the game's look real because they are built from scans of real plants).
This round tests how you work with ready-made materials. Work only on the amethyst. All rules of `TASK.md` hold, except
the new permission below. Usage limit is short: work in order, commit after each step, keep `REPORT.md` current
(a Russian section "Раунд 3" at the top).

## New permission: real scans as files

You may now use these raw files (models, textures, `CREDITS.md`) — files only, still none of the game's code:

- `godot/assets/specimen/fungi/` — scanned mushrooms: `*.obj` + `*_d.png` (colour) + `*_n.png` (normal map). Several
  species (agarics, boletes, chanterelles…). Read `CREDITS.md` there.
- `godot/assets/specimen/fern3d/` — scanned fern fronds `frond_a`, `frond_b` (`.obj`, `_d`, `_n`) and `shoot.png`
  (a young curled fern shoot, as an image).
- `godot/assets/specimen/flora/` — scanned small flowers, if a flower helps a moss cushion or a fern look alive.
- `godot/assets/textures/concrete_moss/`, `godot/assets/textures/rock_pitted_mossy/` — photo-scanned moss surfaces
  (colour, normal, roughness maps).

The `.obj` axes and scale are whatever the scan came with: inspect them (bounds, which way is up) before placing.

## 1. Moss, fern, mushrooms — from the scans

Same genes, same meaning as round 2, now built from these materials so they read as real at card size:

- **moss** — velvety cushions in the rock's hollows and at the crystals' feet: dense, soft, of varied size, the colour
  of real moss (not bright grass green), with fine texture from the moss scans.
- **fern** — the scanned fronds growing from cracks, with a curled young shoot or two; sized to the specimen.
- **mushrooms** — a small group from the scanned mushrooms, of different sizes/ages, standing on the rock.

Colour must sit in the scene: the scans' own colours, darkened/tinted to the rock and the light, never cartoon-clean.

## 2. Gas bubbles — glass marbles

The owner likes how the game's gas bubbles look: **like small glass marbles**. Each bubble is a clear glass sphere
(refracting what is behind it, a bright reflection of the light on its surface, a darker rim where you look along its
edge, nearly colourless). Sizes vary a lot (a few big, many small). Many sit on the rock and at the crystals' feet,
clinging to it; some hang in the air above the rock, rising, up to about half the specimen's height. Roughly 30–40
bubbles. Not inside the crystal.

## 3. Also

- The pyrite reads as wooden boxes up close: give it the look of brass-yellow metal — sharp cubes, striated faces,
  metallic reflection, a little tarnish.
- Keep the crystal of round 2, the agate plate, all the old genes.

## 4. Done when

- `final_amethyst_r3.png`: the same six seeds as round 2 (each new gene shown), plus `genes_amethyst_r3.png` with more
  examples, and a close-up `closeup_amethyst_r3.png` showing moss and mushrooms up close.
- `astra_time.gd` on seeds 1–48: under 1 s on a worker thread; triangles under 200k (scans are heavy: decimate or reuse
  meshes if needed).
- `REPORT.md` "Раунд 3": what you used from each folder, before/after, honest weak points.
