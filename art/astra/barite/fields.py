"""Bake periodic material data for the broad cleavage faces of heavy spar.

    py art/astra/barite/fields.py

The game needs only the baked texture. R,G hold partial derivatives of
etch depth, B a suspended cloudy field and A broken threads of cleavage.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[3] / "godot/assets/astra"
N = 1024
rng = np.random.default_rng(413532)
y, x = np.indices((N, N), dtype=np.float32) / N
clip = lambda a: np.clip(a, 0, 1)


def noise(nx, ny=None, u=x, v=y):
    ny = ny or nx
    r = rng.standard_normal((ny, nx)).astype(np.float32)
    xx, yy = (u * nx) % nx, (v * ny) % ny
    i, j = np.floor(xx).astype(int), np.floor(yy).astype(int)
    a, b = xx-i, yy-j
    i %= nx
    j %= ny
    ii, jj = (i+1) % nx, (j+1) % ny
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    return ((1-a)*r[j, i] + a*r[j, ii])*(1-b) + ((1-a)*r[jj, i] + a*r[jj, ii])*b


def cloud():
    # Crossed, folded films. Fine wisps follow the soft parts of the
    # large whorls. No particular view or lighting is baked into them.
    u = x + noise(4, 5)*0.073 + noise(12)*0.008 + noise(55)*0.0015
    v = y + noise(5, 6)*0.064 + noise(14)*0.013 + noise(49)*0.0014
    a = sum(weight*noise(4*2**i, 7*2**i, u, v)
            for i, weight in enumerate((0.82, 0.53, 0.33, 0.22, 0.136, 0.09, 0.06)))
    return 0.5 + 0.48*np.tanh(a*0.76)


def steps():
    # Low terraces and their offset pits. A few pits have a second floor.
    h = np.zeros_like(x)
    for count, size, scale in [(75, 96, 2.4), (440, 29, 1.4), (1450, 11, 0.67)]:
        for i in range(count):
            px, py = rng.integers(0, N, 2)
            w = int(size*rng.uniform(0.23, 1.0))
            b = max(2, int(w*rng.uniform(0.33, 0.96)))
            u, v = np.arange(-w-1, w+2), np.arange(-b-1, b+2)
            xx, yy = u[None, :] / w, v[:, None] / b
            a = np.abs(xx + rng.normal(0, 0.046)*yy)
            d = np.maximum(np.maximum(a, abs(yy)), (a + abs(yy))*rng.uniform(0.57, 0.97))
            pit = clip((1-d)*b*0.53)
            if rng.random() < 0.44:
                pit += 0.68*clip((rng.uniform(0.31, 0.88)-d)*b*0.86)
            h[np.ix_((py+v) % N, (px+u) % N)] -= pit*scale*rng.uniform(0.21, 1.2)
    return h


def bake():
    body = cloud()
    grain = noise(535)
    worn = clip(0.44 + 0.45*noise(8) + 0.26*noise(21) + 0.14*noise(76))
    bent = y + noise(8)*0.0016 + noise(42)*0.00055
    line = noise(7, 217, x, bent) + 0.47*noise(14, 491, x, bent)
    sill = noise(10, 59, x, bent)
    cleavage = steps()
    height = (1.97*noise(9, 15) + 0.57*noise(22, 35) +
              (0.32 + worn)*(0.18*line + 0.14*noise(67, 87) +
                            0.31*sill + 0.072*grain + 0.54*cleavage))
    def diff(axis):
        return 0.5 + 0.5*np.tanh((np.roll(height, -1, axis)-np.roll(height, 1, axis))*0.96)
    dust = clip(noise(815) + 0.32*grain - 1.38)
    faults = clip((abs(sill + line*0.24) - 0.52)*0.92)
    threads = clip(0.054 + 0.44*dust + 0.052*grain +
                   (0.31 + 0.78*worn)*(0.91*faults + 0.12*abs(cleavage)))
    fields = np.stack([diff(1), diff(0), body, threads], axis=-1)
    Image.fromarray(np.rint(fields*255).astype(np.uint8)).save(OUT / "barite_satin.png")
    print("Baked", fields.shape, np.round(fields.mean(axis=(0, 1)), 3))


if __name__ == "__main__":
    bake()
