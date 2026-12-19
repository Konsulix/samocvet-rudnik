# Round 5 — Fluorite: more stone, natural colour, many colours in one stone

Your round 4 fluorite (`godot/scripts/astra/fluorite.gd` and its files) is going into the game; the owner liked its
crystals, its compositions and the light inside. This round you improve **the same generator**, you do not start
again. All rules of `TASK.md` still hold (contract, mobile limits, what you may not read, commit often, never push).
Read `TASK.md` and `TASK4.md` again first.

The usage limit is short (about 30–40 minutes per window); the run resumes by itself after each reset until the hard
stop **22:00** (check with `Get-Date`). Work in steps, commit after each, and keep a Russian section
**"Раунд 5 · флюорит"** at the top of `REPORT.md` current at all times.

## Before you change anything
Render `art/astra/before_fluorite_r5.png`: the six card snapshots of the round 4 final seeds, exactly as they are now.
Every later comparison uses the same six seeds.

## The owner's three requests

### 1. Less game-like, more stone
The fluorite still reads a little like a game item: every cube is equally clear, colour has the same strength
everywhere, faces are perfectly flat with even bevels, growth shells are ruler-straight squares, the colour light
inside glows like a lamp. A real fluorite is a stone first:
- clarity differs between crystals and inside one crystal: milky clouds, a cloudy base, clear only in places;
- colour is uneven: zones, patches, denser near the faces, paler in the core or the other way round;
- faces are not perfect: gentle bowing, growth hillocks, a matte or etched face here and there, chipped edges and
  corners, small cleavage steps (fluorite cleaves along the octahedron);
- growth shells wavy, broken, of uneven spacing;
- nothing inside "glows like a lamp"; light inside is light passing through the stone.
Spread it by the seed: a nearly perfect stone is rare; most are in between; a few are rough.

### 2. Natural colour, less saturated
Today's colours are too saturated, close to candy. Take them toward real fluorite: deep but muted purple, sea and
bottle green, slate and steel blue, pale honey yellow, a soft rose, near-colourless with a faint tint. Dark where the
stone is thick, washed and greyish where it is thin or milky. Rich, never neon. Still no pastel wash-out either:
"rich and natural", not "bright".

### 3. Fluorite of many colours in one stone (a new gene)
Look at `art/astra/refs/fluorite_multicolour.png`: one rough stone, green at the bottom, a pale blue-white band,
purple above; the bands meet in wavy, slightly blurred lines and follow the stone's growth. Real fluorite does this
often (banded "rainbow" fluorite; a purple core with a green rim, or the reverse).
Add a gene for it (your name for it, about 10–15 % of fluorites): two or three colours of the palette in one stone,
as bands across the stone (tilted, wavy, of uneven width, with a pale band between) and/or as a core of one colour
and a rim of another, following the growth shells. It must read clearly at card size. It also works together with
request 1 (the bands are inside a stone, not paint on it).

## Done when
- `art/astra/final_fluorite_r5.png`: the same six seeds after the changes, next to `before_fluorite_r5.png`
  (or one sheet with both rows); `art/astra/genes_fluorite_r5.png`: at least four stones with the new many-colour gene
  and a few rough / nearly perfect ones; `art/astra/closeup_fluorite_r5.png`: one stone up close (imperfect faces,
  chipped edge, colour bands inside).
- Every gene from round 4 still appears and is visible (say so in the report, gene by gene).
- `astra_time.gd` with `name=fluorite seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from
  your files.
- One more polish loop after you think it's done.
- `REPORT.md` "Раунд 5 · флюорит": what changed for each of the three requests, the new gene (name, chance, what it
  does), before/after images, build times, honest weak points.
