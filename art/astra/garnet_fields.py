"""Generate the periodic growth fields and optional horsetail densities.

From the repository root, run python art/astra/garnet_fields.py (NumPy).
RG store the slope of a partly dissolved face, B the cloud density, A
healed fissures and mica dust. No colour, highlights or lighting are baked.
"""
from pathlib import Path
import struct
import zlib

import numpy as np


SIDE = 768
OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra/garnet_growth.png"
rng = np.random.default_rng(625210)
y, x = np.mgrid[:SIDE, :SIDE] / float(SIDE)


def field(n, u=x, v=y):
    """Smooth lattice noise, periodic in both directions."""
    grid = rng.normal(size=(n, n))
    a, b = u * n, v * n
    i, j = np.floor(a).astype(int), np.floor(b).astype(int)
    a, b = a - i, b - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    lo = (1 - a) * grid[j % n, i % n] + a * grid[j % n, (i + 1) % n]
    hi = (1 - a) * grid[(j + 1) % n, i % n] + a * grid[(j + 1) % n, (i + 1) % n]
    return lo * (1 - b) + hi * b


def noise(scales, gain=0.6, u=x, v=y):
    return sum(field(n, u, v) * gain**i for i, n in enumerate(scales))


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def plane():
    # A warped growth front overlaid by nested rhombic etch pits.
    drift = noise([5, 10, 20, 40, 80], 0.52)
    mask = smooth(0.55 + 0.48 * drift)
    height = 0.75 * drift + 0.094 * noise([31, 77, 142, 310], 0.49)
    height += mask * (0.084 * field(146) + 0.046 * field(340))
    for k in range(2600):
        i, j = rng.integers(0, SIDE, 2)
        r = 2.8 + 50 * rng.random() ** 10
        a = np.arange(-int(1.4 * r + 2), int(1.4 * r + 3))
        sel = np.ix_((a + i) % SIDE, (a + j) % SIDE)
        u, v = a[None, :] / r, a[:, None] / r
        aspect = rng.uniform(0.95, 1.7)
        drift_x = rng.normal(0, 0.083)
        d = np.abs(u + drift_x * v) + np.abs(v - drift_x * u) * aspect
        d += 0.055 * drift[sel] + rng.normal(0, 0.48 / r, d.shape)
        shape = smooth((1.0 - d) * r / 1.6)
        if r > 6:
            shape += 0.77 * smooth((0.71 - d) * r / 1.3)
            shape += 0.34 * smooth((0.55 - d) * r / 1.6)
        height[sel] -= shape * (0.09 + 0.42 * mask[i, j]) * rng.uniform(0.36, 1.0)
    return [0.5 + 0.48 * np.tanh((np.roll(height, -1, a) - np.roll(height, 1, a)) * 3.2)
            for a in (1, 0)]


def volume():
    u = x + noise([6, 12, 24, 48], 0.46) * 0.038
    v = y + noise([4, 8, 16, 32], 0.53) * 0.043
    fine = noise([80, 160, 320], 0.7)
    body = noise([4, 8, 16, 32, 64], 0.66, u, v)
    cloud = 0.5 + 0.21 * body + 0.045 * fine
    # Short, partly healed sheets of dust. A broken central seam has a
    # diffuse border and an irregular population of sharper grains.
    fault = noise([5, 12, 27, 74, 173], 0.5)
    line = np.exp(-np.abs(fault) * 16)
    veil = np.exp(-np.abs(fault) * 3)
    dust = rng.exponential(1.0, x.shape)
    fill = smooth(0.50 + noise([7, 17, 47, 143], 0.78) * 0.53)
    flakes = np.maximum(0, field(265) - 1.36) + np.maximum(0, field(96) - 1.71)
    mica = (line + veil * (0.14 + 0.19 * dust) + flakes * 0.80) * fill
    return cloud, mica


def fibres():
    # Three fans share a tiny source grain. The shader splits the density
    # channels across non-parallel planes, so their parallax differs.
    for k in range(3):
        density = np.zeros_like(x)
        t = 0.79 - y[:, 0]
        for bundle in range(8):
            curve = (bundle + 0.35 * k + rng.uniform(-0.2, 0.2)) / 8.0
            speed = -0.61 + 1.21 * curve
            bow = 0.28 + 0.36 * curve + rng.normal(0.0, 0.08)
            for _ in range(rng.integers(4, 10)):
                along = speed + rng.normal(0, 0.023)
                end = rng.uniform(0.42, 0.80) - 0.24 * (curve - 0.5)**2
                tilt = rng.normal(0.0, 0.028)
                u = 0.385 + t * (along + t * (bow + tilt - t * 0.39))
                u += 0.0016 * np.sin(28.0 * t + rng.uniform(0.0, 6.28))
                r = rng.uniform(0.51, 1.33) * (1.0 - 0.42 * t)
                c = np.floor(u * SIDE).astype(int)
                xi = c[:, None] + np.arange(-5, 6)[None, :]
                yi = np.arange(SIDE)[:, None]
                dist = (xi - u[:, None] * SIDE) / r[:, None]
                fade = smooth((end - t) * 9) * smooth(160 * t)
                fade *= 0.71 + 0.23 * np.sin(18 * t + 0.12 * c) + rng.normal(0, 0.05, t.shape)
                alpha = np.exp(-0.5 * dist**2) * fade[:, None] * rng.uniform(0.35, 1.35)
                density[yi, xi % SIDE] += alpha
        yield 1.0 - np.exp(-density)


def save(fields, path):
    def block(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    data = np.uint8(np.round(255 * np.clip(np.stack(fields, axis=2), 0.0, 1.0)))
    header = struct.pack(">IIBBBBB", SIDE, SIDE, 8, 6 if len(fields) == 4 else 2, 0, 0, 0)
    rows = b"".join(b"\0" + row.tobytes() for row in data)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + block(b"IHDR", header)
                    + block(b"IDAT", zlib.compress(rows, 9)) + block(b"IEND", b""))
    print(path.name, data.shape, data.mean((0, 1)), data.std((0, 1)))


if __name__ == "__main__":
    save([*plane(), *volume()], OUT)
    save(list(fibres()), OUT.with_name("garnet_fibres.png"))
