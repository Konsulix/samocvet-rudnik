"""Bake polar fracture data, not colour. x wraps in azimuth, y is distance
from the blow. R opening, G stressed flanks, B shear, A radial arrest.
The same map serves both conchoids. Requires NumPy and Pillow.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 1024
OUT = Path(__file__).resolve().parents[4] / "godot/assets/astra/obsidian_hackle.png"
rng = np.random.default_rng(41397837)
opening = np.zeros((N, N))
stress = np.zeros_like(opening)
tilt = np.zeros_like(opening)
arrest = np.zeros_like(opening)


def branch(theta, start, span, strength, bend, generation):
    """Propagate a flaw outwards. A fork relieves stress in its parent.
    Work in lengths on the sheet so angles narrow with increasing radius.
    """
    stop = min(start + span, N - 1)
    if stop - start < 3 or strength < 0.14:
        return
    fork = start + rng.uniform(0.06, 0.31) * span
    coast = rng.uniform(-0.15, 0.15)
    hand = rng.choice([-1.0, 1.0])
    y = start
    while y < stop:
        t = (y-start)/span
        bend = np.clip(bend*0.86 + coast*0.14 + rng.normal(0, 0.127), -1.02, 1.02)
        if y >= fork and generation < 4:
            turn = rng.choice([-1.0, 1.0]) * rng.uniform(0.29, 0.92)
            length = min(span*0.57, (span+start-y)*1.12)
            branch(theta, y, int(length*rng.uniform(0.21, 1.0)),
                   strength*rng.uniform(0.23, 0.75), bend+turn, generation+1)
            bend -= 0.27*turn
            strength *= 0.946
            fork = y + rng.uniform(0.04, 0.23)*span
        step = min(stop-y, rng.integers(3, 21+generation*2))
        steer = bend+0.086*rng.normal()
        slope = np.tan(steer)
        along = np.arange(step)[:, None]
        rows = y+along
        scale = np.maximum(rows, 38)*(2*np.pi/N)
        turns = theta+along*slope/scale
        width = 0.53+1.79*strength*(1-t**2)
        w = min(90, int(13*width/scale[0, 0])+3)
        x = turns.astype(int) + np.arange(-w, w+1)
        distance = (x-turns)*scale*np.cos(steer)/width
        ix = (rows, x % N)
        boost = min(1.0, strength*1.54)*(1-t**5)
        opening[ix] = np.maximum(opening[ix], boost*np.exp(-0.67*distance**2))
        flank = boost*np.exp(-0.27*np.abs(distance))*(0.68+0.32*hand*np.sign(distance))
        tilt[ix] = np.where(flank > stress[ix], hand*flank, tilt[ix])
        stress[ix] = np.maximum(flank, stress[ix])
        arrest[ix] += 0.19*flank*np.sin(0.38*distance + 0.075*rows)
        theta += step*slope/scale[-1, 0]
        y += step


for i in range(13):
    start = (i+rng.uniform(-0.39, 0.39))*N/13
    length = rng.integers(690, 1300) if i % 3 else rng.integers(270, 653)
    branch(start, 0, length, rng.uniform(0.87, 2.45), rng.uniform(-0.22, 0.22), 0)

# Small stepped delays on either side of the main fault. Mip averaging
# preserves coverage as a branch narrows to a fraction of a card pixel.
grit = rng.normal(0.0, 1.0, opening.shape)
arrest += 0.5 + 0.15*tilt + 0.086*grit
data = np.stack((opening, stress, 0.5+0.49*tilt, arrest), axis=-1)
Image.fromarray(np.round(255*data.clip(0, 1)).astype('uint8')).save(OUT)
