"""Numerical density fields for three plates of enclosed dendritic silver.

Each channel is the thickness of a separate deposit. Its branching follows
a preferred set of growth directions, with increasingly short side shoots.
Run with NumPy. No photograph, colour or lighting is baked into the lookup.
"""
from pathlib import Path
import math

import numpy as np

from fields import data_png


def make(n=512):
    rng = np.random.default_rng(74611)
    density = np.zeros((n, n, 3), float)

    def branch(channel, a, b, radius, value):
        # Integrate the circular cross-section of a short shoot over the grid.
        r = 1.4*radius+1
        x0, y0 = np.maximum(0, np.minimum(a, b)-r).astype(int)
        x1, y1 = np.minimum(n, np.maximum(a, b)+r+1).astype(int)
        if x1 <= x0 or y1 <= y0:
            return
        y, x = np.mgrid[y0:y1, x0:x1]
        u, v = b-a
        t = np.clip(((x-a[0])*u+(y-a[1])*v) / max(.05, u*u+v*v), 0, 1)
        dist = np.hypot(x-a[0]-t*u, y-a[1]-t*v)
        height = np.clip(radius+.81-dist, 0, 1)
        height *= value*np.sqrt(np.maximum(.19, 1.0-(dist/(radius+.5))**2))
        old = density[y0:y1, x0:x1, channel]
        np.maximum(old, height, out=old)

    def stem(k, p, angle, length, width, order):
        # The main rib feeds the branches. Local spacing and growth rate
        # vary, but angles tend towards the same two crystallographic axes.
        count = (2, 4, 6, 12)[order]
        phase = rng.uniform(-.29, .29)
        sign = rng.choice([-1, 1])
        for j in range(count):
            frac = (j+.5)/count
            a = angle + phase*frac + rng.normal(0, .108)
            q = p + np.array([math.sin(a), -math.cos(a)])*length/count*rng.uniform(.73, 1.20)
            radius = width*(1-.65*frac)*rng.uniform(.83, 1.26)
            branch(k, p, q, radius, rng.uniform(.72, 1.15))
            p = q
            if order == 0:
                if rng.random() < .38:
                    branch(k, p, p, radius*1.7, rng.uniform(.68, 1.0))
                continue
            sign *= -1
            if j == count-1 or (j == 0 and order == 3):
                continue
            for side in ([sign, -sign] if rng.random() < (.24 if order==3 else .10) else [sign]):
                spread = rng.uniform(.71, 1.06) if order == 3 else rng.uniform(.64, 1.26)
                strength = rng.uniform(.23, .43) * (.99-.74*frac**2)
                if side == -sign:
                    strength *= rng.uniform(.56, .93)
                stem(k, p, a+side*spread, length*strength, width*.54, order-1)

    stem(0, np.array([.418, .925])*n, .095, .85*n, .0091*n, 3)
    stem(1, np.array([.436, .864])*n, -.73, .54*n, .0076*n, 3)
    stem(2, np.array([.429, .861])*n, .97, .58*n, .0075*n, 3)
    y, x = np.mgrid[:n, :n]/n
    border = np.clip((.49-np.hypot(x-.5,y-.5))/.048, 0, 1)
    return density * border[:, :, None]


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    data_png(target / "fluorite_lace.png", make())
