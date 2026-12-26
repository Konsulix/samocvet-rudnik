# Fire Horizon, iteration 1: the agreed short task (docs/astra-task-template.md). The body is the cove's own text, only the
# fields differ. Not launched: the owner reads the texts first.
#   py art/astra/fire/make_tasks.py
import os, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, '..', 'cove', 'make_tasks.py'), encoding='utf8').read().split('\nS = dict(')[0]
ns = {'__file__': __file__}; exec(src, ns)
COMMON = ns['COMMON'].replace('astra-cove-', 'astra-fire-').replace('astra/cove/', 'astra/fire/')
FANTASY = '\nAmong your own genes make **2–3 that are impossible in nature**: impossible in meaning, real in material and light.\n'
S = dict(
sulphur=dict(title='Sulphur', a='a', thing='crystals',
  what='lemon-yellow blocky crystals, steep double pyramids with cut-off tips, glassy to resinous, light glowing in the body.',
  ref='real sulphur runs from pale lemon to honey and amber, clear to milky, grows as single crystals, druses, hoppers and vent crusts, on limestone, '
      'with aragonite, celestine, gypsum.'),
aragonite=dict(title='Aragonite', a='an', thing='crystals',
  what='three crystals grown into one six-sided column with a flat top and seams down its sides, pearly to glassy.',
  ref='real aragonite is white, honey, violet, brown or blue-green, and grows as columns, radiating stars, needle sprays and branching "iron flowers".'),
obsidian=dict(title='Obsidian', a='an', thing='volcanic glass',
  what='natural black glass — smooth shell-like fractures, razor edges, see-through where it is thin.',
  ref='real obsidian is black, mahogany, snowflake, silver- or gold-sheened, rainbow-banded, and weathers out of grey perlite as Apache tears.'),
fulgurite=dict(title='Fulgurite', a='a', thing='glass and the path of the lightning',
  what='a lightning strike frozen in sand — a branching hollow tube, a rough sandy crust outside, melted glass inside.',
  ref='real fulgurites are white, grey, tan, black or green, a finger thick and up to metres long, and are found whole, in pieces, or as glaze on struck rock.'),
olivine=dict(title='Olivine', a='an', thing='crystals',
  what='olive to yellow-green glassy crystals and grains, the gem peridot, brought up by lava from deep in the earth.',
  ref='real olivine fills lava bombs with green grain, grows as short flattened prisms in the pockets of basalt, and sits like stained glass in iron meteorites.'),
realgar=dict(title='Realgar', a='a', thing='crystals',
  what='deep red to orange-red short striated prisms, resinous, light glowing red through them.',
  ref='real realgar grows as druses and single prisms on white calcite or dark rock, with yellow orpiment, and slowly turns to orange-yellow powder in the light.'),
hematite=dict(title='Hematite', a='a', thing='crystals and metal',
  what='heavy iron ore — steel-grey to black mirror metal, blood-red where it is thin or powdered.',
  ref='real hematite makes iron roses, stacks of bright plates, kidney ore with a radiating inside, rainbow-tarnished blades, and red stars within quartz.'),
simetite=dict(title='Simetite', a='a', thing='resin and what it holds',
  what='the amber of Sicily — deep wine-red to ruby and smoky resin, warm light through its whole thickness, a blue glow on the surface in sunlight.',
  ref='real simetite is red, orange, brown-black, sometimes greenish or blue, in river-worn lumps with a dark cracked crust, now and then with an insect inside.'),
)
for k, v in S.items():
    t = COMMON.format(key=k, script=k, title_low=v['title'].lower(), fantasy=FANTASY, **v)
    open(os.path.join(HERE, f'TASK_{k}.md'), 'w', encoding='utf8', newline='\n').write(t)
