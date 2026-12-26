# Fire Horizon, the jewel instead of simetite (the owner, 26.12: simetite is a variety of amber, not a mineral of its own). Text accepted and launched by the owner 27.12.
#   py art/astra/fire/make_hauyne.py
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from species_tasks import build, TAKEN
build('fire', HERE, dict(hauyne=dict(title='Haüyne', a='a', thing='crystals',
  what='a rare gem of volcanoes, electric to deep sea blue, glassy, with light burning inside like a blue flame.',
  ref='real haüyne is blue, sometimes white, green or yellow, and sits as small rounded grains and dodecahedra in pale pumice and dark lava of Vesuvius and the Eifel, with sanidine, mica, augite.')),
  TAKEN, 'FOR_OWNER_hauyne.md')
