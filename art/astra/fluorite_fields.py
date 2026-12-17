"""Numerical lookup for cubic growth terraces. Run with Python and NumPy.

Red and green hold signed derivatives. Blue describes the density of tiny
etch pits. Periodic boundary conditions allow independent offsets on faces.
This is linear shader data with no photographic or colour input.
"""
from pathlib import Path

import numpy as np

from fields import data_png, field


def make(n=512):
    rng = np.random.default_rng(180453)
    a, b = field(n, rng), field(n, rng)
    scar = a(4) * .6 + b(15) * .38 + b(45) * .21 + a(114) * .14
    tooth = b(16) * .28 + a(61) * .17 + b(170) * .10
    pits = np.zeros_like(scar)
    height = .064 * b(6) + .032 * a(17) + .008 * b(63) + .004 * a(178)

    def staircase(x, y, radius, depth, levels):
        # Nearly square ledges with a shallow bevel along the rim of each
        # successive stage. Small terraces often share a growth centre.
        r = int(radius * 1.5 + 2.5)
        v, u = np.mgrid[-r:r+1, -r:r+1].astype(float)
        where = np.ix_((np.arange(-r, r+1)+y) % n, (np.arange(-r, r+1)+x) % n)
        theta = rng.normal(0, .011)
        dx = np.abs(u + v * theta) * rng.uniform(.86, 1.16)
        dy = np.abs(v - u * theta) * rng.uniform(.86, 1.16)
        d = np.maximum(np.maximum(dx, dy), (dx + dy) * .541) + tooth[where]
        h = np.zeros_like(d)
        for k in range(levels):
            w = np.clip((radius-d)*.75 + .5, 0, 1)
            h += w*w*(3 - 2*w)*depth*rng.uniform(.39, 1.18)
            radius -= rng.uniform(1.7, 5.3)
            if radius <= .5:
                break
        height[where] += h
        if depth < 0:
            pits[where] -= h

    for size, number, weight in [(72, 32, .21), (28, 73, .24), (10, 210, .33), (3.5, 1570, .54)]:
        for i in range(number):
            x, y = rng.integers(n, size=2)
            if size < 12 and scar[y, x] < -.23:
                continue
            sign = -1 if rng.random() < (.59 if size < 10 else .28) else 1
            staircase(x, y, size*rng.uniform(.27, 1.11), weight*sign, rng.integers(1, 6))

    fx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    fy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    rough = np.clip(.20 + scar*.18 + .73*pits + .65*np.hypot(fx, fy), 0, 1)
    return np.dstack((.5-.55*fx, .5-.55*fy, rough))


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    data_png(target / "fluorite_steps.png", make())
