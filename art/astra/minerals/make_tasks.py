# Sixteen minerals the owner starts himself in Codex (30.12.2026): only the fields, the text and its check are in art/astra/species_tasks.py.
#   py art/astra/minerals/make_tasks.py
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from species_tasks import build
# accepted by the owner 27.12 (docs/astra-task-wonders.md); the last line: what mines 3-5 have made since
TAKEN = ['a sun, moon, eclipse or landscape inside the stone', 'a stone frozen while shattering', 'a crystal floating above its base',
    'a spiral or a breaking wave of crystals', 'an object hanging inside a ring', 'crystals woven like cloth', 'wings or feathers', 'a Möbius loop',
    'grains or drops streaming upward', 'a flame inside', 'trembling strings', 'a bottomless well of shrinking steps', 'a flower or a rose', 'lightning',
    'a stone holding a smaller copy of itself',
    'an eye', 'parts that come apart and join again', 'living veins or a pulse of blood', 'a false mirror', 'frost that grows', 'an hourglass', 'an infinity sign']
S = dict(
stibnite=dict(title='Stibnite', a='a', thing='metal and crystals',
  what='antimony ore, bright blue-grey steel, soft and brittle, mirror-like on a fresh face and dull lead with age.',
  ref='real stibnite makes long striated swords, sprays, bent and broken blades, felted hair, with white quartz, barite, calcite, yellow antimony ochre.'),
natrolite=dict(title='Natrolite', a='a', thing='crystals',
  what='a zeolite, white to colourless, glassy on its faces and silky in the mass, cool light caught between fine fibres.',
  ref='real natrolite makes needles, four-sided prisms, sprays, tufts, balls and radiating veins, white, cream, pink or salmon, in dark basalt, with apophyllite, stilbite, blue benitoite.'),
chalcopyrite=dict(title='Chalcopyrite', a='a', thing='metal and crystals',
  what='copper ore, deep brass-yellow metal, tarnishing in places to blue, violet, magenta and green while fresh brass still shows.',
  ref='real chalcopyrite makes sphenoids that look like tetrahedra, twins, striated and stepped crystals, balls and massive ore, with white quartz, dolomite, dark sphalerite, galena.'),
cinnabar=dict(title='Cinnabar', a='a', thing='crystals',
  what='mercury ore, scarlet to deep blood-red, heavy, diamond-bright on its faces, red light glowing in its thin edges.',
  ref='real cinnabar makes sharp rhombs, interpenetrating twins, crusts and red dust, on snow-white dolomite or quartz, sometimes with silver drops of liquid mercury.'),
jadeite=dict(title='Jadeite', a='a', thing='jade and the light in it',
  what='tough jade, waxy to glassy, light sinking deep into its body, green in uneven clouds, with quiet white, lavender and ink passages.',
  ref='real jadeite comes as river boulders with a brown or white rind and a window cut to the green, as veins, slabs, and polished pieces.'),
proustite=dict(title='Proustite', a='a', thing='crystals',
  what='ruby silver, a silver ore of dark scarlet to wine red, diamond-bright, red fire inside and a dark metallic film where light has aged it.',
  ref='real proustite makes scalenohedra, prisms and striated twins, with native silver, acanthite, arsenic, calcite, quartz.'),
silver=dict(title='Native Silver', a='a', thing='metal',
  what='the metal itself, white and soft with a warm shine, tarnishing yellow, brown, violet and black in its hollows.',
  ref='real native silver makes curling wires, ropes and horns, ferns and herringbones of small cubes, sheets and nuggets, on white calcite, black acanthite, quartz.'),
cavansite=dict(title='Cavansite', a='a', thing='crystals',
  what='a rare vanadium mineral, vivid greenish blue to peacock blue, glassy to pearly, bright against pale stone.',
  ref='real cavansite makes balls, half balls, rosettes and bow ties of fine blades, on white stilbite, heulandite, calcite, in brown and grey basalt.'),
tourmaline=dict(title='Tourmaline', a='a', thing='crystals',
  what='a glassy gem that changes colour along itself and from the heart outward: pink, green, blue, honey, clear, black, darker when looked at along its length.',
  ref='real tourmaline makes long striated prisms with a rounded triangle section, pencils, sprays, thick stubs, watermelon slices, with quartz, white cleavelandite, lilac mica.'),
crocoite=dict(title='Crocoite', a='a', thing='crystals',
  what='lead chromate, burning orange-red to saffron, glassy to diamond-bright, brittle, light running along inside.',
  ref='real crocoite makes long slender prisms, hollow at the ends, crossed like jackstraws, sprays and crusts, in rusty brown and black ironstone, with white cerussite, green dundasite.'),
wulfenite=dict(title='Wulfenite', a='a', thing='crystals',
  what='lead molybdate, orange, honey, butter-yellow or red, resinous to diamond-bright, so thin in places that light passes through like stained glass.',
  ref='real wulfenite makes square windows and tablets with bevelled edges, stubby pyramids, stacks, on white barite or calcite, brown limonite, with green mimetite balls.'),
bismuth=dict(title='Bismuth', a='a', thing='metal',
  what='a heavy pinkish-silver metal under a thin skin of oxide that shines gold, pink, violet, blue and green, one colour passing into the next.',
  ref='real bismuth is feathery or massive in quartz veins, and from the melt it grows hopper crystals: square steps, hollow staircases, mazes.'),
pallasite=dict(title='Pallasite', a='a', thing='iron and olivine',
  what='a meteorite from the heart of a broken world: bright nickel-iron holding clear olivine, honey, amber to green, lit through from behind.',
  ref='real pallasite comes as etched slices with a woven pattern in the metal, half-cut masses under a dark burnt crust, angular or rounded olivine, rust, troilite, chromite.'),
charoite=dict(title='Charoite', a='a', thing='stone and its fibres',
  what='a rare Siberian stone, lilac to deep violet, silky, its swirling fibres sending light across it as it turns.',
  ref='real charoite is massive and flowing, with white and black passages, golden tinaksite, black aegirine, pale feldspar; found as rough blocks, cut faces, polished pieces.'),
labradorite=dict(title='Labradorite', a='a', thing='stone and its light',
  what='a plain grey feldspar that at the right angle flashes from inside: blue, gold, green, copper, violet, and goes dark again as it turns.',
  ref='real labradorite comes as broken cleavage blocks, twinned crystals with striped flashes, polished faces beside raw grey rind, in dark gabbro and anorthosite.'),
hackmanite=dict(title='Hackmanite', a='a', thing='stone and its changing colour',
  what='a sodalite that remembers light: pale grey, white or rosy, it turns violet to raspberry under ultraviolet, slowly fades, and glows orange in the dark.',
  ref='real hackmanite makes glassy dodecahedra, grains and massive patches, in white marble or grey syenite, with pyrite, winchite, blue lazurite.'),
)
PY = 'py "C:/Users/Максим/Documents/samocvet-rudnik/.claude/worktrees/astra-main/art/astra/minerals/lanes.py"'
build('minerals', HERE, S, TAKEN)
for k, v in S.items():
    f = os.path.join(HERE, f'TASK_{k}.md'); t = open(f, encoding='utf8').read()
    def put(a, b):
        global t
        if t.count(a) != 1: raise SystemExit(f'{k}: the common text has changed, "{a[:40]}" not found once')
        t = t.replace(a, b)
    head = f"# {v['title']} — from scratch\n"
    put(head, head + f'''
## Before anything else: your folder
Model gpt-6.3-astra, effort Persistent. The owner starts this chat himself and will not answer questions: decide yourself, work to the end, then stop.

    {PY} start {k}

It prints your folder and your branch, made fresh from `astra-main`. **Work only there, whatever folder this chat was opened in**; every path below is
inside it. Run it again if you lose the folder. If it says to stop, stop and tell the owner why. This task goes before any `AGENTS.md` or `CLAUDE.md` rules
about branches, notes, merging and reports: no other branch, no merging, no pushing, no edits outside the four `astra` folders.
Not finished until everything is committed and `{PY} finish {k}` has said that the folder is free.
''')
    put(f'`py art/astra/minerals/share.py {k}` shows', f'`{PY} share {k}` shows')
    put('at 100% you are stopped from outside.', 'at 100% stop at once.')
    put('Two other Astra sessions run', 'Up to two other Astra sessions run')
    open(f, 'w', encoding='utf8', newline='\n').write(t)
print('folder rules added')
