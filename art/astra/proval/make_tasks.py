# Proval (mine 5), iteration 1: only the fields; the text itself and its check are in art/astra/species_tasks.py. Texts accepted by the owner 26.12, all seven; The owner, 26.12: launch when all species of mine 4 are done, then the cabinet in 3D.
#   py art/astra/proval/make_tasks.py
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE))
from species_tasks import build, TAKEN
S = dict(
siderite=dict(title='Siderite', a='a', thing='crystals',
  what='iron carbonate, honey to dark brown, pearly to glassy, with warm light at the thin edges.',
  ref='real siderite makes saddle-curved rhombs, blades, balls and nodules cracked inside, blond to bronze and nearly black, often with quartz, pyrite, sphalerite, iridescent where it has weathered.'),
barite=dict(title='Barite', a='a', thing='crystals',
  what='heavy spar, glassy to pearly, clear or softly coloured, noticeably heavy for its size.',
  ref='real barite is blue, honey, golden, white, pink or colourless, and makes tablets, crested books, roses, sprays and stalactites, on limestone, sandstone or ore.'),
galena=dict(title='Galena', a='a', thing='metal and crystals',
  what='lead ore, blue-grey metal, bright as a mirror on a fresh break and dull with age.',
  ref='real galena makes cubes, octahedra, stepped and skeletal crystals, breaks into little cubes, tarnishes blue and violet, and grows with sphalerite, fluorite, quartz, calcite.'),
sphalerite=dict(title='Sphalerite', a='a', thing='crystals',
  what='zinc ore with a resinous to diamond-like fire, ruby-red to honey and black, light deep in the body.',
  ref='real sphalerite is ruby, orange, honey, green or black, makes tetrahedra, twinned and striated crystals, balls and banded crusts, with galena, dolomite, quartz.'),
agate=dict(title='Svalbard Agate', a='a', thing='agate',
  what='banded translucent chalcedony, waxy to glassy, cool in tone, its bands laid down one after another in a hollow of old lava.',
  ref='real agate is blue, grey, white, brown or red, fills gas bubbles and veins, and shows fortification bands, level bands, eyes, moss, tubes, and a hollow heart lined with quartz.'),
fern=dict(title='Fossil Fern', a='a', thing='plant and what the stone has made of it',
  what='a plant of an ancient warm forest kept in stone, every vein and leaflet still to be read.',
  ref='real plant fossils are ferns, ginkgo, dawn redwood, horsetails, in coal film, pyrite, white mica or iron stain on shale, in split nodules, or turned to solid stone.'),
rhodochrosite=dict(title='Rhodochrosite', a='a', thing='crystals',
  what='manganese carbonate, raspberry to pink and cherry red, glassy, with light glowing through its whole body.',
  ref='real rhodochrosite makes glowing rhombs on white quartz and dark ore, dogtooth crystals, balls, and banded pink stalactites that are sawn and polished.'),
)
build('proval', HERE, S, TAKEN)
