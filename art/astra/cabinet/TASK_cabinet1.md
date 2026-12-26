# The cabinet, step 1: the house itself, in 3D, in the game

Gemcore is a match-3 game about a miner who brings home minerals like nothing on earth. This is his cabinet: a small eight-sided
timber house on a mountain slope at night, where he keeps his stones. The player stands inside, holds the phone upright and
turns round with a finger, as he turns the night sky of the map (`godot/scripts/screens/mines_sky.gd`), the part of the game its
author loves most: you open it and go quiet. That is the feeling to reach here.

The pictures you drew for it are approved; now build it. **This step is the house without its furniture**: walls, posts, roof,
floor, windows, the glass garden, door, fireplace with a live fire, lamps, the niche, and the night outside. It must already be a
place one wants to stay in. Furniture, stones and small things come in the next steps, on the places the model marks.

## What you have (`art/astra/cabinet/`)
- `house.py` — the grey model (Blender 5.2, metres): the sizes, the walls and what stands at each are agreed with the author.
  `blender -b -P house.py -- <out dir> [furn] [pics=phone,wide,out]`. Wall k looks at 45*(k-1) degrees clockwise from wall 1:
  1 stones, 2 big window, 3 fire, 4 door, 5 winter garden, 6 jewels, 7 tapestry, 8 workbench under the niche.
  Its shape is agreed, its surfaces and joints are nobody's yet: a carpenter would do them better than those sticks.
- `ref/1_front, 2_back, 3_garden_phone, 4_bench_phone` — your pictures, the look to reach. The garden in them is of an older shape:
  take it from the model (`ref/model_back, model_phone_5, model_outside`): one space with the room, the glass runs steeply from the
  ring of the roof to the eaves and then almost level over the garden, whose far end has three sides.
- `ref/user_room` — the author's own picture, the richness and warmth he wants in the end. `ref/f0` — the sky of the map.

The author's words: solid timber, warm, dark, quiet; not a mosque (no domes, no round arches but the big window), not a poor hut,
not a photograph, not a cartoon. The ceiling between the beams is the deep blue of night, not black; on a phone it is the upper third
of the screen, so give it something to look at. The floor is wide old boards, worn, not varnished. The big window looks over a valley
with a few lights of a village; the garden looks into a dark snowy forest with no light at all, under the thick sky of the map; the
moon falls from there across the floor towards wall 1. Someone has lived here for years. And it is alive: the fire, the lamps, the
snow or the clouds outside - quietly.

How you get there is yours: modelling, textures, baked or live light, shaders, scans (CC0 only, sources noted).

## What the game needs
- A screen of its own, `class_name Cabinet3D` in `godot/scripts/screens/cabinet_3d.gd` with `signal go(screen: String)`, opened by the
  test key `screen=cabinet3d` (a case in `main.gd` beside "museum"). The present `Cabinet` screen and its tab stay as they are.
  The top bar and the tabs (`Chrome.top_bar()`, `Chrome.nav_bar(...)`, see `cabinet.gd`) lie over the room.
- It opens facing wall 1. A finger turns the view round without end, with inertia, and tilts it a little up and down; a wall fills
  the upright screen, its neighbours show at the edges. The camera stands back from the middle (1.75 m in the model): find what feels
  roomy, never cramped, never through a wall.
- The places for later: an empty node for each thing (`place_stones`, `place_desk`, `place_fire`, `place_door`, `place_garden`,
  `place_jewels`, `place_tapestry`, `place_bench`, `place_niche_0..2`, `place_carpet`), at its foot, facing the middle.
- Phone: iPhone 15 Pro Max, mobile renderer, 60 frames a second. It is one screen that is mostly still: most of the light can be baked.
  Report draw calls, triangles, texture memory and the GPU time on this computer at 1170x2532. Nothing may stutter while turning.
- Its cost must also be measured on the phone itself: the author opens it there from the admin (`screens/admin.gd`: a button "Cabinet 3D"),
  and the diagnostics log (`Diag`, hold the note button) must show for this screen the frame rate, the slow frames, the time to open and
  the memory.
- iPhone rules: every canvas item needs the game's own material (`UI._plain` gives it by itself - do not work round it); no `pow` of a
  negative, no `normalize(0)`; shaders live in `res://shaders` (they are warmed up on the loading screen). Typed GDScript.
- Read `CLAUDE.md` ("Как работать") for the keys of screenshots. Always run the game with your own save: `save=cab3d quiet`.
  Never touch `save.json`. Do not push, do not merge. Two other tasks run on this computer: one Godot window at a time, close it.

## Look at it yourself
Turn the view through all eight walls at 1170x2532 and put each beside its picture. Where yours is flat, plastic, black or empty,
it is not done. The game screenshots are what the author will judge, not Blender renders.

## Hand over
By the deadline in the runner's log (`art/astra/cabinet/cabinet1_log.txt`; your share of the weekly limit: `py art/astra/cabinet/share.py cabinet`, look at it now and then), committed in this branch in Russian with your co-author line, in small steps:
- the screen working by `-- save=cab3d quiet screen=cabinet3d` after a clean import;
- the Blender script and textures' sources in `art/astra/cabinet/`;
- `art/astra/cabinet/sheet1.png`: the eight walls from the game, upright; a film of one full slow turn, `turn1.mp4`, under 20 MB;
- `art/astra/cabinet/REPORT1.md`: what is done, the numbers, what you are not happy with, what the furniture step must know.
