# Task 2: finish the lapidary machine (you made machine.glb with script.py / textures.py — keep using them)

`ingame.png` shows the machine in the game (right half): under the game's warm workshop light the steel disc reads as
bronze/gold. Fix and improve, then rebuild machine.glb and both previews, and update NOTES.md:

1. Disc: clearly cool polished STEEL — a neutral-to-slightly-blue grey base colour (not warm), metallic 1, roughness
   about 0.22 with the concentric grooves breaking it up (roughness varies along the grooves), a faint darker ring of
   wet grit near the middle. Hub stays brass.
2. Belt: give it a UV layout where U runs ALONG the belt loop continuously (0..N over its length, the texture
   repeating along it) and V across its width, with a leather texture that has visible stitching / marks along it, so
   the game can scroll UV.x to make the belt run. Say in NOTES.md which way +U goes (towards the flywheel on top or
   bottom).
3. DripCan: add an empty / tiny node named `DripTip` exactly at the opening of the spout, where a water drop leaves.
   Make sure the spout really reaches over the disc's surface (its tip above the disc, inside radius 0.9).
4. Smaller file: the glb is 9 MB. Keep 1024 px only for the disc; 512 px for everything else; export textures as
   JPEG inside the glb where there is no alpha (or keep PNG if Godot would break — Godot 4.7 imports glb fine with
   JPEG). Aim for under 3 MB. Keep triangle count under 25 000.
5. Keep all node names and pivots as before (Base, Disc, Hub, Flywheel, Crank, Belt, DripCan) plus DripTip.

Write only in this folder. Print DONE when finished.
