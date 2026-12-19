"""Bake periodic material data for pyrite_metal. Run from any directory.

R is the signed slope across the striae, G tracks the steps in growth,
B is weathering and A is a height field of partly dissolved pits.
No lighting or pigment. Requires numpy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra/pyrite_etch.png"
rand = np.random.default_rng(1286381)
y, x = np.indices((N, N), dtype=np.float32) / N


def lattice(nx, ny, u=x, v=y):
    a = rand.standard_normal((ny, nx), dtype=np.float32)
    i = u * nx
    j = v * ny
    ix, iy = np.floor(i).astype(int), np.floor(j).astype(int)
    i, j = i - ix, j - iy
    i, j = i*i*(3-2*i), j*j*(3-2*j)
    t = a[iy % ny, ix % nx]*(1-i) + a[iy % ny, (ix+1) % nx]*i
    b = a[(iy+1) % ny, ix % nx]*(1-i) + a[(iy+1) % ny, (ix+1) % nx]*i
    return t*(1-j) + b*j


def octave(low, count, gain=0.56):
    return sum(lattice(low << k, low << k)*gain**k for k in range(count))


def smooth(t):
    t = np.clip(t, 0, 1)
    return t*t*(3-2*t)


def main():
    frost = octave(4, 8, 0.67)
    wear = octave(6, 6, 0.73)
    # Each step changes the reflection over a narrow lip and a wider
    # sloping shoulder. Individual growth fronts may terminate mid-face.
    drift = x + 0.00052*octave(6, 4)
    ledges = np.zeros_like(x)
    ridges = np.zeros_like(x)
    for count, thickness in ((45, 1.0), (93, 0.52), (226, 0.18)):
        phase = drift*count + 0.27*lattice(count//2, 1) + 0.12*lattice(26, 4)
        width = 0.19 + 0.06*lattice(39, 3)
        f = phase % 1
        ramp = smooth(f/0.115) - smooth((f-width)/0.42)
        presence = smooth(0.62 + 0.56*lattice(count, 5))
        ledges += (ramp - 0.29) * presence * thickness
        ridges += (lattice(count, 3, drift) * 0.32 - 0.43*ramp)*presence*thickness
    ridges += 0.18*lattice(18, 2) + 0.077*lattice(373, 26)
    slope = (np.roll(ledges, -1, 1) - np.roll(ledges, 1, 1)) * 0.74
    # Negative square moulds. Concentrate smaller holes near larger ones.
    pits = np.zeros_like(x)
    for _ in range(4200):
        i, j = rand.integers(0, N, 2)
        if wear[i, j] < -0.5:
            continue
        r = 1.0 + 19.0*rand.random()**9
        a = np.arange(-int(r*2+2), int(r*2+3))
        sel = np.ix_((a+i) % N, (a+j) % N)
        u, v = a[None, :]/r, a[:, None]/r
        lean = rand.normal(0, 0.13)
        dx, dy = np.abs(u + lean*v), np.abs(v - lean*u) * rand.uniform(0.74, 1.8)
        d = np.maximum(np.maximum(dx, dy), (dx+dy)*rand.uniform(0.53, 0.82))
        d += 0.12 * (wear[sel]-wear[i, j])
        shape = 0.56*smooth((1-d)*4) + 0.44*smooth((0.59-d)*7)
        pits[sel] = np.maximum(pits[sel], shape*rand.uniform(0.42, 1))
    pits = np.maximum(pits, 0.53*smooth((wear-1.42)*2.1))
    rgba = np.stack((0.5+0.89*slope+0.089*ridges, 0.56+0.52*ridges,
                     0.5+0.191*frost, 0.99-0.98*pits), axis=-1)
    print("channel std", rgba.std(axis=(0, 1)))
    Image.fromarray(np.rint(np.clip(rgba, 0, 1)*255).astype(np.uint8)).save(OUT)


if __name__ == "__main__":
    main()
