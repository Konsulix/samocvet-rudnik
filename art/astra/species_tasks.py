# The one short task of a species, iteration 1, for every mine (docs/astra-task-template.md, agreed with the owner 26.12.2026).
# A mine gives only its fields; the body is never copied or edited per mine. A field that takes her freedom away stops the build:
#   what  - how the stone is known: material, colour, light. No shape and no demand (it stands after "has to stay recognisable as").
#   ref   - "real ... " : shapes and finds as examples, for reference only.
#   from species_tasks import build; build('fire', HERE, S)
import os, re
FIELDS = {'title', 'a', 'thing', 'what', 'ref'}
SHAPES = r'pyramid|prism|column|cube|cubic|octahed|dodecahed|rhomb|hexagon|(three|four|five|six|eight)-sided|tabular|tablet|blade|sword|needle|spray|star|rosette|\brose|plate|branch|tube|sphere|ball|wedge|tip|geode|druse|cluster|twin|triplet|striat|blocky|single|flat'
DEMAND = r'\b(must|should|need|make sure|always|never|avoid|do not|don.t|please|award|achievement|better|worse|today|now looks)\b'
BODY = '''# {title} — from scratch

New species, new files, a fresh start. Leave every other species' files alone. You may read your own earlier code in
`godot/scripts/astra/`, `godot/shaders/astra/` and `art/astra/` and reuse what serves you, but {title_low} must be its own
stone, not another one recoloured.

All rules of `art/astra/TASK.md` hold (the contract, the mobile limits, what you may not read, where you may write, commit
often, never push), with: this folder, branch **`astra-{mine}-{key}`**, report `art/astra/REPORT_{key}.md` (Russian),
kept current after every step.

**Budget: at most 4% of the owner's weekly limit.** `py art/astra/{mine}/share.py {key}` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside. Most important first,
commit after each step.

## What to build
`godot/scripts/astra/{script}.gd` with `const TITLE := "{title}"` — {a} {title_low} generator with several interesting
genes of your own. Forms, compositions, colours, genes, rock, presentation are yours. It only has to stay recognisable
as {title_low}: {what} For reference only, {ref} This is not a limit: go beyond wherever the stone gains from it. The goal: the
most beautiful and interesting specimen, a reward a player is delighted to find. What matters most: **the compositions and the
look of the {thing}.**

Among your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.
{taken}
## What the owner wants (lessons of earlier species)
- **Mythic geology, never a toy.** Colours may be bright when the stone calls for it — a permission, not a demand;
  muted natural tones are as welcome. No icon, candy, plastic or neon.
- **A stone first.** Clear stone is glass: you see through it, bent; colour lives in the body, deeper with path;
  what is inside is inside, rendered in the ray — never painted on top. Opaque stone reads as its real material. Highlights are
  face reflections, no starbursts. Imperfection by the seed (uneven clarity and colour, bowed or etched faces, chips);
  near-perfect is rare.
- **The rock matters as much as the stone**, where there is rock, judged by the result:
  - most finds sit on rock, by the seed: on some a lot of it, on some a little; finds with no rock at all are the smaller part;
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

# (the owner, 26.12: her species are made apart and repeated each other's wonders) ideas other stones already have; a mine passes build(..., taken=TAKEN)
TAKEN = ['a sun, moon or landscape inside the stone', 'a stone frozen while shattering', 'a crystal floating above its base',
    'a spiral or a breaking wave of crystals', 'an object hanging inside a ring']

def check(key, v):
    bad = []
    if set(v) != FIELDS: bad.append(f'fields must be exactly {sorted(FIELDS)}, got {sorted(v)}')
    else:
        m = sorted({x.group(0) for x in re.finditer(SHAPES, v['what'], re.I)})
        if m: bad.append(f'"what" demands a shape {m}: move it to "ref"')
        for f in ('what', 'ref'):
            m = sorted({x.group(0) for x in re.finditer(DEMAND, v[f], re.I)})
            if m: bad.append(f'"{f}" orders or judges {m}')
            if len(v[f].split()) > 45: bad.append(f'"{f}" is {len(v[f].split())} words, 45 at most')
        if not v['ref'].startswith('real '): bad.append('"ref" starts with "real ..."')
    return [f'{key}: {b}' for b in bad]

def build(mine, out, S, taken=(), sheet='FOR_OWNER.md'):
    bad = [b for k, v in S.items() for b in check(k, v)]
    if bad: raise SystemExit('NOT BUILT, nothing written:\n  ' + '\n  '.join(bad))
    line = 'These ideas are already taken by other stones of the game, find your own: ' + '; '.join(taken) + '.\n' if taken else ''
    for k, v in S.items():
        t = BODY.format(taken=line, mine=mine, key=k, script=k, title_low=v['title'].lower(), **v)
        open(os.path.join(out, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
    # the sheet the owner reads is written here too, from the same fields: it can't lag behind the tasks
    first = next(iter(S)); one = open(os.path.join(out, f'TASK_{first}.md'), encoding='utf8').read()
    rest = ''.join(f"\n## {v['title']}\nHow it is known: {v['what']}\n\nFor reference only: {v['ref']}\n" for k, v in S.items() if k != first)
    open(os.path.join(out, sheet), 'w', encoding='utf8', newline='\n').write(
        f'Общий текст один на все виды, целиком показан на первом. Ниже — поля остальных.\n\n{one}\n---\n{rest}')
    print(f'{mine}: {len(S)} tasks built, all fields pass')
