"""Periodic shader lookup. R: sediment, G: warped cell edge, B: pores, A: crystal domain."""
from pathlib import Path
import numpy as np
from PIL import Image

rng = np.random.default_rng(939)
N = 512
y, x = np.indices((N, N)) / N
k = np.fft.fftfreq(N) * N
f2 = k[:, None] ** 2 + k ** 2


def field(period):
    a = rng.normal(size=x.shape)
    b = np.fft.ifft2(np.fft.fft2(a) * np.exp(-f2 / (period * period))).real
    return b / b.std()


def warp(t):
    return t * 9 + sum(field(p) * (1.3 / p) for p in (12, 24, 48, 96, 192))


u, v = warp(x), warp(y)
seeds = rng.uniform(.04, .96, (9, 9, 3))
best = np.full_like(x, 100.)
second = best.copy()
domain = x.copy()
for i in (-1, 0, 1):
    for j in (-1, 0, 1):
        a, b = np.floor(u) + i, np.floor(v) + j
        px, py, cell = seeds[a.astype(int) % 9, b.astype(int) % 9].transpose(2, 0, 1)
        dist = np.hypot(u - a - px, v - b - py)
        second = np.minimum(second, np.maximum(dist, best))
        domain = np.where(dist < best, cell, domain)
        best = np.minimum(best, dist)

grain = .5 + .13 * field(6) + .09 * field(16) + .06 * field(47) + .045 * field(168)
pore = .50 + .15 * field(109) + .075 * field(226) + .056 * field(29)
rgba = np.stack([grain, (second - best) * 2.8, pore, domain], axis=-1)
target = Path(__file__).resolve().parents[2] / "godot/assets/astra/skull_fields.png"
Image.fromarray(np.uint8(np.clip(rgba * 255, 0, 255))).save(target)

