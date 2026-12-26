# Whalebone Cove, iteration 1: the short task of Old Adit (TASK_calcite.md, TASK_amethyst2.md) - the look only.
# What the game needs (the gene rule, the common genes, hooks, life) is iteration 2, after the owner has seen the stones.
#   py art/astra/cove/make_tasks.py
import os
HERE = os.path.dirname(os.path.abspath(__file__))
COMMON = '''# {title} — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but {title_low} must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-cove-{key}`**, report `art/astra/REPORT_{key}.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/cove/share.py {key}` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/{script}.gd` with `const TITLE := "{title}"` — {a} {title_low} generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as {title_low}: {what} For reference only, {ref} This is not a limit: go beyond wherever the stone gains from it. The goal: the
most beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and the
look of the {thing}.**
{fantasy}
## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the ray — never painted on top. Opaque stone reads as its real material. Highlights are
  face reflections, no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips);
  near-perfect is rare.
- **The rock matters as much as the stone**, where there is rock, judged by the result:
  - contrast with the stone: 2–3 rock colour types, by the seed;
  - reads as stone on the card and up close: big break planes, a broken underside, fresh break vs weathered crust,
    no wet-plastic or coal surface;
  - never fights the stone: small things smaller, quieter highlights, no loud spots;
  - nothing repeats identically on every find;
  - tied to the stone: it grows from the rock, contact shadows.
  Real localities only for plausibility, not as the target.

## Done when
- 6 seeds that look clearly different and all good; each of your genes and compositions visible at card size;
  `art/astra/final_{key}.png` (6 game cards) + `art/astra/closeup_{key}.png`.
- The report lists **every** gene, composition and companion you made: name, chance, what it changes, which seed shows it.
- `astra_time.gd name={script} seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.
- One more polish loop after you think it's done; then stop.

Two other Astra sessions run beside you on this PC (other species, other worktrees): keep your Godot windows few and short.
'''
S = dict(
ammonite=dict(title='Ammonite', a='an', thing='shell and what the stone has made of it',
  what='the shell of a sea animal turned to stone — a spiral of whorls, ribs, fern-like suture lines, chambers inside.',
  ref='real ones lie whole or on a slab of sea floor, are sawn and polished, uncoil, and are replaced by pyrite, calcite, agate, opal; '
      'ammolite is their mother-of-pearl turned to fire.'),
trilobite=dict(title='Trilobite', a='a', thing='animal and what the stone has made of it',
  what='a sea animal of the Palaeozoic turned to stone — a shield in three lobes, a segmented body, compound eyes with stone lenses.',
  ref='real ones lie on a slab, are prepared free of the rock, roll into a ball, hide in a split nodule, carry spines, and are replaced by '
      'calcite, pyrite, opal.'),
celestine=dict(title='Celestine', a='a', thing='crystals',
  what='blocky tabular and prismatic crystals with wedge-shaped ends, glassy, a little milky, sky blue.',
  ref='real celestine runs from almost colourless to deep blue and grows as druses, geodes (Madagascar), fans, blades on limestone and sulphur.'),
selenite=dict(title='Selenite', a='a', thing='crystals',
  what='clear crystalline gypsum — blades and swords, soft, perfectly cleaved, with a silky pearly light inside.',
  ref='real selenite makes swallow-tail twins, giant beams, ram\'s horns, satin spar, the desert rose; it sits on clay, gypsum, limestone.'),
opal=dict(title='Precious Opal', a='a', thing='opal',
  what='fire that flashes and rolls as the stone turns, in a dark, clear, honey or milky body.',
  ref='real opal fills seams in brown ironstone, makes nodules, black and clear stones, and has replaced shells, bones, wood.'),
wood=dict(title='Petrified Wood', a='a', thing='wood turned to stone',
  what='a tree turned to stone and still a tree to the eye — bark, fibre, growth rings, knots.',
  ref='real petrified wood is jasper, agate, quartz or opal, and is found as logs, slices, twigs, driftwood, hollow hearts with crystals.'),
amber=dict(title='Amber', a='an', thing='resin and what it holds',
  what='the resin of an ancient forest, warm light through its whole thickness, often with a creature or a plant caught inside.',
  ref='real amber is lemon to cognac and cherry, clear to cloudy, in drops, flows, sea-worn pebbles, crusted lumps.'),
)
# (26.12, the owner, after the two celestines: the short task made the better stone, the long one the bolder ideas)
FANTASY = '''
Among your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.
'''
for k, v in S.items():
    t = COMMON.format(key=k, script=k, title_low=v['title'].lower(),
        fantasy=FANTASY if k in ('trilobite', 'opal', 'amber', 'wood') else '', **v)
    open(os.path.join(HERE, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
