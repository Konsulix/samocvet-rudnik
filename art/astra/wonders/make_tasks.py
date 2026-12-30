# The run of new impossible genes for species made before the "already taken" line (the owner's yes 27.12.2026; text: docs/astra-task-wonders.md).
#   py art/astra/wonders/make_tasks.py   - writes TASK_wonders_<key>.md into each species' own worktree and commits it there
import os, subprocess
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))))
S = {  # mine, title, its own impossible genes so far
    'ammonite': ('cove', 'Ammonite', ''), 'selenite': ('cove', 'Selenite', ''), 'celestine': ('cove', 'Celestine', ''),
    'trilobite': ('cove', 'Trilobite', "Stone wings, Ammon's crown, Janus"),
    'wood': ('cove', 'Petrified Wood', 'Last light, Endless year, First spring'),
    'amber': ('cove', 'Amber', 'World pine, Amber sea'),
    'opal': ('cove', 'Precious Opal', 'Fossil surf, Eclipse'),
    'aragonite': ('fire', 'Aragonite', 'Eclipse, Inner dawn, Breaker'),
    'obsidian': ('fire', 'Obsidian', 'Night rose, Moonwake, Backflow'),
    'olivine': ('fire', 'Olivine', 'Stillfall, Endless whorl, Buried dawn'),
    'realgar': ('fire', 'Realgar', 'Eclipse, Stopped time'),
    'hematite': ('fire', 'Hematite', 'Still orbit, Rising ore'),
    'sulphur': ('fire', 'Sulphur', 'Suncoil, Upfall'),
    'fulgurite': ('fire', 'Fulgurite', 'Stillfall, Afterbolt, Return'),
}
BODY = '''# {title} — new impossible genes

Your {low} generator is already made: branch `astra-{mine}-{key}`, `godot/scripts/astra/{key}.gd`, `art/astra/REPORT_{key}.md`.
Its look is liked. This run is only about its wonders. All rules of `art/astra/TASK.md` hold; commit often, never push.

**Budget: at most 2% of the owner's weekly limit.** `py art/astra/{mine}/share.py {key}` shows how much of your share is used; look
after each step. At 85% finish the sheet and the report, commit, stop; at 100% you are stopped from outside.

## What to make
**Three new genes that are impossible in nature**: impossible in meaning, real in material and light. What they are is yours.
The best ones could happen to this stone and to no other: they come out of what {low} is, how it grows, breaks, holds light.

These ideas are already taken by other stones of the game, find your own: a sun, moon, eclipse or landscape inside the stone;
a stone frozen while shattering; a crystal floating above its base; a spiral or a breaking wave of crystals; an object hanging inside
a ring; crystals woven like cloth; wings or feathers; a Möbius loop; grains or drops streaming upward; a flame inside; trembling strings;
a bottomless well of shrinking steps; a flower or a rose; {bolt}a stone holding a smaller copy of itself.
{own}
Think of many before you build, try the strongest, throw away what turns out a trick. A wonder is worth keeping if you would turn the
stone in your hand to look again.

## What stays
- Every seed that has none of the new genes looks exactly as before; the earlier genes keep working.
- **Mythic geology, never a toy.** No icon, candy, plastic or neon. What is inside is inside, rendered in the ray, never painted on top.

## Done when
- Each new gene is visible at card size and holds up when turned and up close; 2 good seeds for each.
- `art/astra/wonders_{key}.png`: the three genes, 2 seeds each, as game cards, and one close-up of each.
- The report gets a section: name, chance, what it changes, seeds, and the ideas you rejected, one line each.
- `astra_time.gd name={key} seeds=1-48`: worst build under 1 s, under 200k triangles, no errors from your files.

Two other Astra sessions run beside you on this PC: keep your Godot windows few and short.
'''
# (the owner, 27.12) the last line of taken ideas came after the first five species: only species named on the command line are written again
import sys
for k, (mine, title, own) in S.items():
    if sys.argv[1:] and k not in sys.argv[1].split(','): continue
    w = os.path.join(ROOT, f'astra-{mine}-{k}'); rel = f'art/astra/{mine}/TASK_wonders_{k}.md'
    assert os.path.isfile(os.path.join(w, 'godot', 'scripts', 'astra', f'{k}.gd')), k
    t = BODY.format(title=title, low=title.lower(), mine=mine, key=k, bolt='' if k == 'fulgurite' else 'lightning; ', own=f'Your own earlier ones for this stone: {own}.\n' if own else '')
    open(os.path.join(w, rel), 'w', encoding='utf8', newline='\n').write(t)
    subprocess.run(['git', '-C', w, 'add', rel], check=True)
    subprocess.run(['git', '-C', w, 'commit', '-q', '-m', f'Задание Астре: новые невозможные гены, {k}\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>', '--', rel], check=True)
    print(k, 'ok')
