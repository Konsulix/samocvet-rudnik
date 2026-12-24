"""ref_metal.png: the padlock and the "?" of the medallions (art/astra/medals.py), drawn afresh at a large size - the pattern for gen.sh"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "astra"))
import medals
o = Image.new("RGB", (1500, 760), (24, 24, 25))
for i, f in enumerate((medals.lock, medals.question)):
    x, y, gold, deep, alpha = medals.disc(720, 52, 3.6, 1.35)
    face = f(x, y, medals.slate(x, y))
    o.paste(Image.fromarray(np.clip(face, 0, 255).astype("uint8")), (20 + i * 740, 20))
o.save(Path(__file__).with_name("ref_metal.png"))
