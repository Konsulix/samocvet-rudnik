# The cabinet, step 2: the room is lived in

Your house stands in the game and the author likes it (`REPORT1.md`, `sheet1.png`). Now fill it: every thing you drew goes to its
place, and the empty house becomes the study of someone who has loved stones all his life. On entering, the player should want to
turn round slowly and look at everything. That fullness and warmth in `ref/1_front` and `ref/user_room` is what we are after.

## The things
Your own sheets, `art/astra/cabinet/things/*.jpg`, all approved by the author: front, side, back, top. Model them in Blender from the sheets;
the sizes below and the places in `REPORT1.md` rule where a drawing disagrees with itself.
- `stones` (wall 1; 2.8 wide, 2.5 high): the first thing one sees, the pride of the room. **In its three places stand the player's
  own finds**, never drawn ones: the hearts first (`fav` in `Save.d.coll`, see `Museum.fav_ids`), then the dearest; fewer finds, emptier places. The middle place
  is for the best of them and could stand higher. They must look as good as on the card of a find and turn with the room as real things do.
  Whether they can be live or must be pictures, measure and decide; the game builds and draws finds in `Spec` and `SpecStudio`.
- `niche_a` (wall 8): instead of the niche that is there now, which came out flat. Set into the wall, with real depth. Empty for now, and precious even so.
- `bench` (wall 8) and its stool: on the free left half stands the game's own grinding machine, `godot/assets/lapidary/machine.glb`, small,
  without its ghost hand.
- `desk` with chair, book, letters and lamp (wall 2). `fire`: cup, medals and books on the mantel, logs and irons beside it (wall 3).
- `jewels` (wall 6): next to the stones cabinet the sheet looks plain; bring it up to the same richness. `tapestry` (wall 7): it hides a door; nothing may give it away.
- `garden`: bench, telescope, ferns, candle (wall 5). `carpet` in the middle. The entrance (wall 4) has no sheet: give it what a
  door out into the snow would have, as you see fit.

## The house itself, after the author's look at it
- **The constellations leave the ceiling.** This is a game about stones, not about stars. The blue boards stay; make them good to look at as
  old painted wood. No stars, moons or compass roses in any ornament of the room (the sky outside is as it is).
- The moonlight on the floor is too bright and too cold, it argues with the fire. In your pictures the floor is darker and warmer.
- The timber runs to orange, on the sheets too. The oak in `ref/1_front` is deeper and calmer; house and furniture must be one wood.
- Things need weight: light and shade of the lamps, the fire and the moon on them, dark where they touch the floor and the wall. Rebake what must be rebaked.

## What the game needs
Everything asked in `TASK_cabinet1.md` still holds (the screen, the keys, the phone, the iPhone rules, your own save `save=cab3d quiet`, no push, no merge,
one Godot window at a time). Besides:
- Each thing is its own node under its `place_*`, with its own name, so that a later step can light it up, move it or open it by a tap. The cup, the
  niche's three places and the jewels too. Taps open nothing yet.
- The room opens without waiting for the finds: they may appear a moment later, softly. Three heavy finds must not make the turning stutter.
- Measure as in step 1, with a save that has finds in it (`fill=14`) and with a new one: draw calls, triangles, texture memory, GPU, slow frames, time to open.
  The same figures go to `Diag`.
- The disk has little free space (about 24 GB): no piles of frames left behind.

## Look at it yourself
All eight walls at 1170x2532 beside `ref/` and the sheets. A wall that is flat, empty, plastic or too tidy is not done. The author judges the game's screenshots.

## Hand over
By the deadline in the runner's log (`cabinet2_log.txt`; your share: `py art/astra/cabinet/share.py cabinet`), committed in this branch in Russian with your co-author
line, in small steps: the furnished room by `-- save=cab3d quiet fill=14 screen=cabinet3d`; sources in `art/astra/cabinet/`; `sheet2.png` (eight walls),
`turn2.mp4` (one slow turn, under 20 MB), `REPORT2.md` (what is done, the numbers, what you are not happy with, what the step of taps must know).
