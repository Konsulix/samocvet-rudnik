# TASK: two mineral specimens for Gemcore, built from scratch (overnight run)

You are working alone overnight. Nobody will answer questions: decide yourself, write down why, keep going.
Hard stop: **07:30 local time** (check with `Get-Date`). By then `art/astra/REPORT.md` must exist and describe
the final state. Better a finished, polished result than an ambitious half-built one.

## The game
Gemcore is a mobile match-3 (Godot 4.7.2, Mobile renderer, shipped on iPhone) about mines and minerals.
After a level the player finds a **mineral specimen**: a small 3D object shown on a card that slowly turns,
can be spun with a finger and zoomed. Finds are generated procedurally from a seed: every find of a species
must be recognisably that species, yet different from the others, with rare "genes" (variants) the player
is happy to discover. Players collect them; the specimen is the main reward of the game. It has to look
**rich, juicy, beautiful and surprising** — not a programmer-art primitive.
**Realism is NOT the goal.** The goal is the most beautiful and interesting specimen you can make: fantasy,
magic, impossible combinations are welcome. The species only needs to stay recognisable (amethyst = violet quartz
crystals); everything else is yours to invent.

## What to build
1. `godot/scripts/astra/amethyst.gd` — an **amethyst** specimen generator (crystals on a piece of rock/matrix;
   druse, cluster, geode, sceptre… your call) with **several interesting genes**: rare variants that change how
   the find looks (e.g. habit, colour zoning, inclusions, companions, growths, damage… your choice — surprise us).
2. `godot/scripts/astra/own.gd` — **the most interesting mineral specimen you can come up with**. Any mineral
   (real, real-ish or invented) and any presentation, with its own genes. Pick something that will make a player say "wow".

Each: a generator, not one fixed model. Same seed → same specimen; different seeds → visibly different finds.

## Rules of fairness (important)
This is an experiment: we compare what *you* build from scratch with the game's existing generator.
- **Do not read** anything of the existing generator or its docs: `godot/scripts/specimen/**`,
  `godot/scripts/autoload/spec.gd`, `godot/shaders/*` (except `godot/shaders/astra/`), `CLAUDE.md`, `docs/**`,
  `art/**` (except `art/astra/`). Do not search them with grep either.
- You **may** use: Godot's own API/docs, the web (inspiration), your image generation,
  Blender 5.2 (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`, headless `-b -P script.py`), Python,
  and the rock photo scans in `godot/assets/textures/` (CC0, from Poly Haven / ambientCG — reading them is fine).
- Write only inside: `godot/scripts/astra/`, `godot/shaders/astra/`, `godot/assets/astra/`, `art/astra/`.
  Do not edit any other file (the adapter is already done for you). `godot/scripts/astra/probe.gd` is only the
  adapter's test — ignore it, don't copy its style.
- Work on the current branch `astra` only. Commit often (`git add` your folders, `git commit`). Never push,
  never switch branches, never touch other worktrees.

## The contract (adapter already in place)
```gdscript
extends RefCounted
const TITLE := "Amethyst"            # the name shown on the card
static func build(seed_v: int) -> Node3D
```
- `build` runs **on a worker thread**: no scene tree access, no `await`, no reading back from the GPU
  (`get_image()` of a viewport/texture). Creating meshes, materials, `Image`s and `ImageTexture`s is fine.
- Return a root `Node3D` with your meshes under it. **+Y is up.** The card camera looks from **+Z** toward
  the origin, slightly from above; the studio scales and centres your root automatically (by your meshes'
  AABBs), lights it with its own lamps and a soft studio sky, and slowly sways it around Y. Make the side
  facing +Z the best one.
- Genes on the card: set on the root
  - `astra_genes`: `{gene_id: "short name"}` for the genes this find has (shown as badges under the stone);
  - `grown`: `{gene_id: [[Vector3 point, Vector3 normal]]}` in the root's own space — where each gene shows
    (a tap draws a callout thread to that point). Only genes listed in both are shown; max ~5 matter.
  - optional `glow`: `Color` — the tint of the card's backdrop glow behind the stone.
- Shaders: put them as files in `godot/shaders/astra/` (`.gdshader`), load them with `load()`.
- Nodes with a `_process` (animation) are allowed — the card keeps them running.

## Mobile limits (it must run on an iPhone)
- Per-pixel cost matters most: no long loops in fragment shaders (stay under ~32 iterations), no screen
  reading of the whole screen per object, few transparent layers stacked.
- Triangles are cheap-ish: up to ~200k per specimen is fine. Build time: **under 1 s** on this PC
  (measure, see below). Textures: ≤ 1024² each, a handful per specimen.
- No errors or warnings from your scripts in Godot's output.
  (Godot already prints some boot backtraces, "ObjectDB instances leaked" and "1 resources still in use at exit" — those
  are the game's own, ignore them. Only messages pointing at your files count.)

## Your tools (ready)
- Godot: `$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe` (project: `godot/`).
- After adding new files: `& $G --headless --path godot --import`.
- Snapshot in the real game card (390×844 pt, takes ~20 s):
  `powershell -File art/astra/shot.ps1 amethyst 12 C:\full\path\out.png` (args: name, seed, output,
  optional delay in s (default 12), optional `1` to open the callouts).
  Look at your PNGs yourself (view the image) — that is how you judge your work.
- Build time and triangles: `& $G --headless --path godot -s res://tests/astra_time.gd -- name=amethyst seeds=1-8`
- For close-ups or turntables you may write your own small test scenes/scripts inside your folders.

## How to work (until done or 07:30)
Loop: build → snapshot several seeds → look critically (beauty, surprise, variety) → fix → repeat.
After each loop append to `art/astra/PROGRESS.md`: time, what changed, what you see, what is still weak
(score yourself 1–10 honestly), then commit.

Done for a specimen means all of:
- 6 seeds that look clearly different and all good; each gene appears on at least one of them and is visible;
- a contact sheet `art/astra/final_<name>.png` (the 6 card snapshots side by side) + one close-up;
- you honestly judge it as a game reward: would a player be delighted to find it? Is it more beautiful and
  more interesting than an ordinary specimen photo? (No need to match real specimens.)
- build ≤ 1 s, no errors, the mobile limits above;
- one more polish loop after you think it's done.

Start with the amethyst, then your own mineral. If time remains, polish both.

## Final report: `art/astra/REPORT.md` (in Russian)
What you built, the genes (name, how rare, what it changes), what is weak, timings (total time, loops),
build times and triangle counts, the list of the final images. Last commit with the report.
