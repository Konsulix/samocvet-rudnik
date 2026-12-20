"""Numerical thickness fields. Four habits x three independently angled seams.
Run with NumPy. UV (0.5, 0.94) is the common nucleation site of all three.
"""
import math
from pathlib import Path
import numpy as np
from fields import data_png


def deposit(kind, size=512):
    rng = np.random.default_rng(74611 + 351 * kind)
    plate = np.zeros((size, size, 3))
    # Branch spacing, angle to parent, disorder, grain size.
    ribs, spread, jitter, bead = [(21, 1.02, .10, .45), (14, .87, .22, 1.3),
                                  (17, .71, .14, .86), (12, 1.15, .076, .34)][kind]

    def lay(a, b, width, value):
        x0, y0 = np.maximum(0, np.minimum(a, b)-width-1).astype(int)
        x1, y1 = np.minimum(size, np.maximum(a, b)+width+2).astype(int)
        if x1 <= x0 or y1 <= y0:
            return
        y, x = np.mgrid[y0:y1, x0:x1]
        u, v = b-a
        t = np.clip(((x-a[0])*u+(y-a[1])*v) / max(.05, u*u+v*v), 0, 1)
        dist = np.hypot(x-a[0]-t*u, y-a[1]-t*v)
        field = np.clip(width+.62-dist, 0, 1) * (1.-.41*dist/(width+.7))
        old = plate[y0:y1, x0:x1, layer]
        np.maximum(old, field*value, out=old)

    def grow(p, angle, length, width, order):
        count = (2, 4, 8, ribs)[order]
        turn = rng.uniform(-.25, .25)
        for i in range(count):
            frac = (i+.5)/count
            axis = angle + turn*frac + rng.normal(0, jitter)
            q = p + np.array([math.sin(axis), -math.cos(axis)])*length/count*rng.uniform(.78, 1.18)
            r = width*(1-.64*frac)*rng.uniform(.8, 1.23)
            lay(p, q, r, rng.uniform(.86, 1.37))
            p = q
            if rng.random() < bead*.53:
                lay(p, p, r + rng.uniform(.2, 1.45)*bead, 1.)
            if not order or i == count-1 or (order == 3 and i == 0):
                continue
            sign = (-1)**i
            for side in ([sign, -sign] if rng.random() < .39 else [sign]):
                scale = rng.uniform(.17, .44) * (1-.83*frac**2)
                if side != sign:
                    scale *= .78
                grow(p, angle+side*(spread+rng.normal(0, jitter)), length*scale, width*.54, order-1)

    for layer, axis in enumerate([.075, -.83, .91]):
        grow(np.array([.5, .94])*size, axis, (432, 234, 187)[layer], (5.8, 4.1, 3.8)[layer], 3)
    y, x = np.mgrid[:size, :size]/size
    edge = np.maximum(abs(x-.5), abs(y-.5))
    return plate * np.clip((.49-edge)/.043, 0, 1)[:, :, None]


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    atlas = np.vstack([np.hstack([deposit(i), deposit(i+1)]) for i in [0, 2]])
    data_png(target / "dendrite.png", atlas)
