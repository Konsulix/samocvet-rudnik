# Fire Horizon, iteration 1: only the fields; the text itself and its check are in art/astra/species_tasks.py. Texts accepted by the owner 26.12.
#   py art/astra/fire/make_tasks.py
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from species_tasks import build
S = dict(
sulphur=dict(title='Sulphur', a='a', thing='crystals',
  what='lemon-yellow crystals, glassy to resinous, with light glowing in the body.',
  ref='real sulphur runs from pale lemon to honey and amber, clear to milky, and grows as double pyramids, blocky crystals, hoppers, druses, vent crusts, often on limestone or with aragonite, celestine, gypsum.'),
aragonite=dict(title='Aragonite', a='an', thing='crystals',
  what='a pale carbonate crystal, pearly to glassy, with a soft silky light in the body.',
  ref='real aragonite is white, honey, violet, brown or blue-green; it makes six-sided triplets, radiating stars, needle sprays, coral-like "iron flowers".'),
obsidian=dict(title='Obsidian', a='an', thing='volcanic glass',
  what='natural volcanic glass, dark, with smooth shell-like fractures, see-through where it is thin.',
  ref='real obsidian is black, mahogany, snowflake, silver- or gold-sheened, rainbow-banded, and weathers out of grey perlite as Apache tears.'),
fulgurite=dict(title='Fulgurite', a='a', thing='glass and the path of the lightning',
  what='the path of a lightning strike frozen into glass, sand outside, melted glass inside.',
  ref='real fulgurites are white, grey, tan, black or green, branching hollow tubes, whole or in pieces, or a glaze on struck rock.'),
olivine=dict(title='Olivine', a='an', thing='crystals',
  what='olive to yellow-green glass-clear crystals, the gem peridot, born deep in the earth.',
  ref='real olivine fills lava bombs with green grain, grows as single crystals in basalt, and sits like stained glass in iron meteorites.'),
realgar=dict(title='Realgar', a='a', thing='crystals',
  what='deep red to orange-red crystals, resinous, with red light glowing through them.',
  ref='real realgar grows as short prisms and druses on white calcite or dark rock, with yellow orpiment, and slowly turns to orange-yellow powder in the light.'),
hematite=dict(title='Hematite', a='a', thing='crystals and metal',
  what='heavy iron ore, steel-grey to black mirror metal, blood-red where it is thin or powdered.',
  ref='real hematite makes iron roses, bright plates, kidney ore, rainbow-tarnished blades, and red stars within quartz.'),
simetite=dict(title='Simetite', a='a', thing='resin and what it holds',
  what='the red amber of Sicily, warm light through its whole thickness, a blue glow on the surface in sunlight.',
  ref='real simetite is wine-red, orange, brown-black, sometimes greenish or blue, in river-worn lumps with a dark cracked crust, now and then with an insect inside.'),
)
build('fire', HERE, S)
