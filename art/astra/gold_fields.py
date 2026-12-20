"""Rebuild the periodic relief data for native gold. Run with Python + NumPy + Pillow.

RG = slopes of the hammered skin, B = large faults, A = etch depth.
Nothing in the map depends on the light, camera, colour or specimen seed.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 768
out = Path(__file__).resolve().parents[2] / "godot/assets/astra/gold_etch.png"
rng = np.random.default_rng(8145021)
y, x = np.indices((N, N))
k = np.fft.fftfreq(N) * N
f = k[:, None] ** 2 + k[None, :] ** 2


def crust(low, high, power=1.5):
    spectrum = np.fft.fft2(rng.standard_normal(f.shape))
    spectrum *= (1 + f / low**2) ** (-power * 0.5) * np.exp(-f / high**2)
    a = np.fft.ifft2(spectrum).real
    return (a - a.mean()) / a.std()


def ramp(x):
    t = x.clip(0, 1)
    return t * t * (3 - 2 * t)


fold = crust(3, 43, 2.0)
swells = crust(7, 64, 2.15)
ripples = crust(32, 180, 1.8)
grit = crust(91, 360)
hammer = 0.61 * swells + 0.12 * ripples + 0.024 * grit
etch = np.zeros_like(hammer)
# Multiple generations of scoops, angular dissolution pits and rolled rims.
for i in range(3200):
    r = 1.65 + 44 * rng.random() ** 10
    ix, iy = rng.integers(0, N, 2)
    d = np.arange(-int(1.7 * r + 2), int(1.7 * r + 3))
    sel = np.ix_((iy + d) % N, (ix + d) % N)
    t = rng.normal(0.35, 0.17) + rng.integers(0, 3) * np.pi / 3
    u = (np.cos(t) * d[None, :] - np.sin(t) * d[:, None]) / r
    v = (np.sin(t) * d[None, :] + np.cos(t) * d[:, None]) / r * rng.uniform(1, 2.4)
    q = np.hypot(u, v)
    lip = np.maximum(u, np.abs(v) * 0.866 - u * 0.5)
    b = rng.random()
    dist = q * b + lip * (1 - b) * 1.32
    dist += 0.097 * ripples[sel] + 0.27 / r * grit[sel]
    depth = ramp(1.26 - dist * 1.30) + 0.43 * ramp((0.79 - dist) * r / 1.9)
    height = depth - 0.17 * np.exp(-((dist - 0.92) * 8) ** 2)
    intensity = rng.uniform(0.17, 0.93) * ramp(0.78 - fold[iy, ix] * 0.39)
    hammer[sel] -= height * intensity * r**0.39
    etch[sel] = np.maximum(etch[sel], depth * intensity)

slope = [0.50 + 0.49 * np.tanh((np.roll(hammer, -1, a) - np.roll(hammer, 1, a)) * 3)
         for a in (1, 0)]
fault = fold + 0.41 * swells + 0.155 * ripples + 0.074 * grit
fields = np.stack([*slope, 0.5 + 0.195 * fault, 0.06 + 0.86 * etch], axis=-1)
Image.fromarray(np.rint(fields.clip(0, 1) * 255).astype(np.uint8)).save(out)
print(out.name, out.stat().st_size, "bytes", fields.shape)
