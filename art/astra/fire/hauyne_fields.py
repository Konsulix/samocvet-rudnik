"""Periodic data for the glass. RG = slope, B = clouds, A = healed fissures.

Run with Python, NumPy and Pillow. No source artwork. All fields are scalar
or vector quantities sampled in linear space.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
DEST = ROOT / "godot/assets/astra"
N = 1024
rng = np.random.default_rng(358021)
v, u = np.mgrid[:N, :N].astype("f") / N


def ease(t):
    return t * t * (3 - 2 * t)


def noise(nx, ny=None, x=u, y=v):
    ny = ny or nx
    a = rng.standard_normal((ny, nx), dtype="f")
    X = (x % 1) * nx
    Y = (y % 1) * ny
    i, j = np.floor(X).astype(int), np.floor(Y).astype(int)
    sx, sy = ease(X - i), ease(Y - j)
    top = a[j % ny, i % nx] * (1 - sx) + a[j % ny, (i + 1) % nx] * sx
    bot = a[(j + 1) % ny, i % nx] * (1 - sx) + a[(j + 1) % ny, (i + 1) % nx] * sx
    return (top * (1 - sy) + bot * sy).astype("f")


def fbm(base, octaves, gain, x=u, y=v):
    return sum(gain ** i * noise(base << i, x=x, y=y) for i in range(octaves))


def mask(t):
    return ease(t.clip(0, 1))


def terraces(t):
    return t + 0.63 * (np.tanh(5 * np.sin(2 * np.pi * t)))


def glass():
    continent = fbm(4, 7, .54)
    domain = fbm(6, 6, .49)
    tooth = fbm(27, 5, .61)
    clouds = .48 + .137 * fbm(4, 8, .68, u + .033 * domain, v + .048 * continent)
    # Dislocations, terrace boundaries and short etch steps parallel to a face.
    sheet = np.maximum(3 * continent + tooth * .078, domain * 2)
    height = .55 * terraces(sheet)
    height += .075 * noise(24, 408) * mask(.8 - domain)
    height += .092 * tooth + .19 * noise(9, 64) + .051 * noise(290)
    # Vugs. The long axes of the pits share the lattice of the affected face.
    for _ in range(580):
        x, y = rng.integers(N, size=2)
        r = 1.8 + rng.random() ** 3 * 18
        j = np.arange(-int(r) - 2, int(r) + 3)
        rows, cols = (y + j) % N, (x + j) % N
        k = np.ix_(rows, cols)
        t, s = np.meshgrid(j / r, j / r)
        a = rng.uniform(.25, .97)
        d = np.maximum(abs(t + s*.32), abs(s) / a) + tooth[k] * .063
        d = np.maximum((abs(t - s*.12) + abs(s) / a) * .68, d)
        height[k] -= rng.uniform(.12, 1.3) * mask((.91 - d) * 4.5)
    gx, gy = [np.roll(height, -1, ax) - np.roll(height, 1, ax) for ax in (1, 0)]
    # Several families of branching, interrupted sheets. Intersect these
    # with a refracted ray, including branches after total internal reflection.
    g = fbm(5, 8, .52, u + domain * .041, v + continent * .031)
    rip = abs(g + tooth * .038)
    feather = np.exp(-rip * 32) + .33 * np.exp(-rip * 6)
    feather *= mask(.45 + fbm(8, 6, .71)*.39)
    facet = mask(1 - abs(.22 + g)*3) * mask(.56 - domain)
    feather += facet * (.24 * mask(tooth*2) + .22 * mask(noise(64, 372)))
    feather += .48 * mask((abs(tooth) - 1.94)*4) * mask(domain + .12)
    data = np.stack((.5 + .85*gx, .5 + .85*gy, clouds, feather), axis=2)
    packed = np.rint(255 * data.clip(0, 1)).astype("uint8")
    Image.fromarray(packed).save(DEST / "hauyne_growth.png")


if __name__ == "__main__":
    glass()
