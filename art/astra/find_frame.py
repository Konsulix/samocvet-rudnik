"""Bake the find's fittings in points at the phone's 3x scale. No source images.

Run with Python, numpy and Pillow. The frame and buttons are KitBox nine-patches.
"""
from pathlib import Path

import numpy as np
from PIL import Image

DEST = Path(__file__).resolve().parents[2] / "godot/assets/ui/kit/find"
P = 3


def plane(w, h):
    y, x = np.indices((h * P, w * P), dtype=np.float32)
    return (x + .5) / P, (y + .5) / P


def bell(x, centre, spread):
    return np.exp(-np.square((x - centre) / spread))


def edge(x, t=0):
    return np.clip(.5 + P * (x - t), 0, 1)


def mix(a, b, t):
    return a + (np.asarray(b) - a) * t[..., None]


def write(name, rgb, a=None):
    if a is not None:
        rgb = np.dstack((rgb, a * 255))
    img = Image.fromarray(np.clip(rgb + .5, 0, 255).astype('uint8'))
    img.save(DEST / (name + ".png"), optimize=True)


def contour(x, y, w, h, r):
    # Inward distance and direction of the outward normal, including the turns.
    u, v = x - w / 2, y - h / 2
    a, b = np.abs(u) - w / 2 + r, np.abs(v) - h / 2 + r
    d = np.hypot(np.maximum(a, 0), np.maximum(b, 0))
    nx = np.sign(u) * np.where(d > 0, np.maximum(a, 0) / np.maximum(.001, d), a > b)
    ny = np.sign(v) * np.where(d > 0, np.maximum(b, 0) / np.maximum(.001, d), b >= a)
    return r - d - np.minimum(np.maximum(a, b), 0), nx, ny


def metal(light):
    # Champagne gold in the light, umber in the reflections.
    palette = np.array([[25, 16, 15], [79, 52, 33], [153, 111, 63],
                        [213, 176, 113], [255, 233, 178], [255, 252, 235]])
    return np.stack([np.interp(light, [0, .25, .48, .68, .92, 1.17], channel)
                     for channel in palette.T], axis=-1)


def frame():
    w, h = 350, 312
    x, y = plane(w, h)
    d, nx, ny = contour(x, y, w, h, 24)
    rng = np.random.default_rng(42)
    key = -.58 * nx - .815 * ny
    across = (x + .68 * y) / w
    # Two tall soft boxes and their narrow, bright edges reflected in the gold.
    soft = (.31 * bell(across, .23, .18) + .29 * bell(across, 1.39, .17)
            + .12 * bell(across, .89, .14) - .17 * bell(across, .64, .095))
    glint = (.37 * bell(across, .244, .041) + .26 * bell(across, 1.37, .032)
             + .24 * bell(across, .9, .022) + .32 * bell(np.abs(key), .995, .067))
    profile = np.interp(d, [0, .38, .68, 1.04, 1.43, 2.4, 2.97, 3.28, 3.65, 4.1, 4.53, 5],
                        [.01, .19, .57, .47, .28, .34, .51, .12, .02, .44, .16, 0])
    face = np.interp(d, [0, .5, 1.42, 2.65, 3.28, 4.3, 5], [0, .32, .08, -.18, 0, -.2, 0])
    rough = rng.normal(0, .022, d.shape) + .02 * np.sin(28 * d + .1 * x + .2 * y)
    light = profile + face * key + (soft + glint + rough) * edge(d, .44) * edge(3.21 - d)
    light += (.09 + .24 * soft) * bell(d, 4.08, .27)
    rgb = mix(metal(light), [7, 10, 14], edge(d, 4.54))
    write("frame", rgb, edge(d, .14))


def button(name, high, low):
    w, h = 148, 48
    x, y = plane(w, h)
    d, nx, ny = contour(x - .7, y - .7, w - 1.4, h - 3.4, 11)
    key = -.46 * nx - .89 * ny
    u, v = x / w, y / h
    ref = u + .19 * v
    gloss = .26 * bell(ref, .24, .16) + .24 * bell(ref, .92, .09)
    # A thin turned bezel. Warm reflection at the foot of the plate.
    light = (.35 + .12 * key + gloss + .13 * bell(abs(key), 1, .07)
             + .26 * bell(d, .54, .24) - .25 * bell(d, 1.39, .3)
             + .25 * bell(ref, .28, .035) + .16 * bell(ref, .88, .019))
    rim = mix([8, 8, 10], metal(light), edge(d, .1))
    face = mix(high, low, np.minimum(v * 1.04, 1))
    rng = np.random.default_rng(47)
    l = 20 * gloss + 8 * bell(ref, .3, .32) - 6
    l += (12 + 20 * key) * bell(d, 2.55, .81) - 22 * bell(d, 1.36, .51)
    l += 7 * bell(v, .17, .13) - 6 * bell(v, .88, .17)
    l += 2.1 * rng.normal(size=d.shape) + .85 * np.sin(y * 4.2 + np.sin(x / 8))
    # An incised line just inside the enamel, flashing only on the turns.
    l += (12 + 25 * key**6) * bell(d, 4.37, .25) - 13 * bell(d, 4.02, .25)
    wall = np.clip(.12 - .12 * ny + .22 * bell(ref, .86, .16), .07, .42)
    rgb = mix(metal(wall), rim, edge(d, -.12))
    rgb = mix(rgb, face + l[..., None], edge(d, 1.42))
    rgb = mix([5, 6, 8], rgb, edge(d + np.maximum(ny, 0), -.27))
    write(name, rgb, np.maximum(edge(d, -.36), .89 * edge(d + 1.8 * ny, -.3)))


def lining():
    x, y = plane(340, 168)
    u, v = (x - 170) / 170, y / 168
    depth = np.clip(.55 * u**2 + .75 * v + .26 * bell(y, 0, 4), 0, 1)
    ink = mix([35, 44, 54], [12, 17, 24], depth)
    # A fine geological engraving in the two margins.
    q = np.abs(u)
    f = x + 24 * np.sin(y / 33 + np.cos(x / 45)) + 7 * np.sin((x + y) / 14)
    cut = np.cos(f * 1.03)
    grain = np.random.default_rng(156).normal(0, 1.95, f.shape)
    l = (7 * bell(cut, 1, .09) - 4 * bell(cut, -.97, .15)) * q**3
    write("lining", ink + (l + grain)[..., None])


if __name__ == "__main__":
    DEST.mkdir(exist_ok=True)
    frame()
    lining()
    button("gold", [80, 57, 34], [46, 31, 23])
    button("green", [25, 99, 83], [11, 55, 48])
    button("dark", [55, 66, 81], [21, 28, 39])
    button("ruby", [120, 45, 56], [63, 17, 30])
