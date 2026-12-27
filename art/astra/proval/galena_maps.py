"""Bake the numerical fields for galena. Run with Python 3 and NumPy."""
from pathlib import Path
import struct
import zlib

import numpy as np

OUT = Path(__file__).resolve().parents[3] / "godot/assets/astra"
rng = np.random.default_rng(814902)


def write(name, *channels):
    # Raw bytes. Both textures are data, with no sRGB transform.
    field = np.rint(255 * np.clip(np.stack(channels, axis=-1), 0, 1)).astype("u1")
    h, w, nc = field.shape
    print(name, w, h, field.mean((0, 1)), field.std((0, 1)))
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))
    header = struct.pack(">IIBBBBB", w, h, 8, 6 if nc == 4 else 2, 0, 0, 0)
    rows = b"".join(b"\x00" + row.tobytes() for row in field)
    (OUT / ("galena_" + name + ".png")).write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def ramp(a, b, x):
    s = np.clip((x - a) / (b - a), 0, 1)
    return s * s * (3 - 2 * s)


def field(n, h, w):
    def axis(k):
        x = np.arange(n) * k / n
        i = x.astype(int)
        return i, (i + 1) % k, ramp(0, 1, x - i)
    a = rng.standard_normal((h, w))
    i, j, t = axis(w)
    b = a[:, i] * (1 - t) + a[:, j] * t
    i, j, t = axis(h)
    out = b[i] * (1 - t[:, None]) + b[j] * t[:, None]
    return (out - out.mean()) / out.std()


def lattice(n=1024):
    # Nested growth ledges, dissolution pits and lines of slip. Wrapping
    # every stamp at the boundary also gives periodic height derivatives.
    def cloud(f):
        return sum(field(n, k, k) * (f ** i) for i, k in enumerate([4, 8, 16, 32, 64, 128, 256, 512, 1024]))
    oxide = cloud(.79)
    relief = cloud(.72)
    fine = field(n, n, n)
    steps = np.zeros((n, n))
    for count, reach, lo, hi in [(35, 185, .22, .61), (304, 62, .07, .53), (2500, 15, .12, .92), (9800, 3, .11, .33)]:
        for i in range(count):
            x, y = rng.integers(0, n, 2)
            w = rng.uniform(.26, 1) * reach
            h = w * rng.uniform(.54, 1.03)
            if rng.random() < .32:
                h *= .13
            if rng.random() < .41:
                w, h = h, w
            m = int(max(w, h)) + 6
            dx = np.arange(-m, m + 1)
            ij = np.ix_((dx + y) % n, (dx + x) % n)
            tilt = rng.normal(0, .016)
            u = abs(dx - tilt * dx[:, None])
            v = abs(dx[:, None] + tilt * dx)
            profile = np.maximum(np.maximum(u - w, v - h), (u + v - w - h + min(w, h) * rng.uniform(.03, .4)) * .707)
            t = profile + min(1., reach * .023) * (.44 * relief[ij] + .23 * fine[ij])
            scale = rng.uniform(lo, hi) * (-1 if rng.random() < .64 else 1)
            if reach < 18:
                scale *= ramp(-2.2, 1.25, oxide[y, x] + .5)
            steps[ij] += scale * ramp(1, -.55, t)
            if reach >= 18:
                for k in range(rng.integers(1, 5)):
                    t = t + rng.uniform(1, 7)
                    steps[ij] += scale * rng.uniform(.13, .72) * ramp(.83, -.46, t)
    lines = .039 * field(n, 12, 280) + .051 * field(n, 27, 820) + .024 * field(n, 133, 16)
    wear = (oxide * .092 + .49 + .045 * steps + .046 * fine)
    relief = steps + .071 * relief + lines + (.016 + .044 * wear) * fine
    slopes = []
    for axis in (1, 0):
        slope = (np.roll(relief, 1, axis) - np.roll(relief, -1, axis)) * .69
        slopes.append(.5 + .48 * np.tanh(slope * 2.4))
    write("slip", *slopes, wear, .5 + steps * .107 + lines * .72 + .039 * fine)


def room(n=512):
    # Octahedral map of reflected radiance. Softboxes surround a small
    # black camera opening. The split in the silk gives a thin moving glint.
    v, u = (np.indices((n, n)) + .5) * 2 / n - 1
    z = 1 - abs(u) - abs(v)
    x = np.where(z >= 0, u, np.sign(u) * (1 - abs(v)))
    y = np.where(z >= 0, v, np.sign(v) * (1 - abs(u)))
    x, y, z = np.stack((x, y, z)) / np.sqrt(x*x + y*y + z*z)
    a = .951*x - .309*y
    b = .951*y + .309*x
    def box(s, lo, hi, edge):
        return ramp(lo-edge, lo+edge, s) * ramp(hi+edge, hi-edge, s)
    horizon = ramp(-.26, .79, y)
    floor = ramp(-.28, -.95, y)
    sky = (np.array([.037, .045, .066]) + horizon[..., None] * np.array([.46, .51, .62])
           + floor[..., None] * np.array([.18, .144, .133]))
    def add(amount, rgb):
        sky[:] += amount[..., None] * np.array(rgb)
    def flag(amount):
        sky[:] *= (1 - amount[..., None])
    # Different sides of the ore can be dark, even above the horizon.
    flag(.91 * box(b - .25*z, .42, .83, .092) * ramp(.45, -.27, a))
    flag(.81 * box(b + .36*x, -.53, -.13, .092))
    key = b - .28*z
    add(box(key, .04, .54, .027) * ramp(-.08, .045, z - .32*x) * (.19 + 1.85*ramp(.68, .01, key)), [1, .973, .91])
    add(box(key, .66, .72, .014) * ramp(-.32, .096, z + .14*x), [2.4, 2.4, 2.55])
    column = a + .17*z
    add(box(column, -.81, -.37, .034) * box(b, -.47, .83, .059) * ramp(-.54, .23, z)
        * (.32 + .85*ramp(-.69, .18, b)), [1.73, 1.59, 1.45])
    flag(.96 * box(column, -.29, -.117, .008) * ramp(-.21, .16, z))
    add(box(a - .11*z, .33, .495, .015) * box(b, -.36, .86, .087) * ramp(-.09, .24, z), [2.8, 3.14, 3.4])
    add(box(b - .33*x, -.515, -.41, .016) * ramp(-.49, .21, z), [1.1, 1.29, 1.69])
    flag(.93 * box(a + .7*b, .52, .845, .044) * ramp(.09, -.34, z))
    add(box(b - .13*x, -.18, .23, .017) * ramp(.13, -.64, z) * (.42 + .94*ramp(.32, -.08, b)), [1.63, 1.84, 2.11])
    add(box(x + .35*z, -.081, .019, .011) * ramp(.14, -.46, z), [1.78, 1.55, 1.28])
    add(box(a + .16*b, .758, .899, .023) * ramp(-.55, .28, b), [.92, 1.1, 1.42])
    flag(.95 * box(a + .25*z, .036, .165, .012) * ramp(-.52, -.11, b))
    add(box(a + .25*z, .165, .187, .005) * ramp(-.34, .18, b), [2.9, 3.15, 3.63])
    # sqrt encoding preserves small values on dark faces when stored as UNORM.
    write("room", *np.moveaxis(np.sqrt(sky / 5.), -1, 0))


if __name__ == "__main__":
    lattice()
    room()
