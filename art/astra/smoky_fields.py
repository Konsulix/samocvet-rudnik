"""Bake four independent periodic scalar fields for the smoky quartz shader.

Run with Python, NumPy and Pillow. No source images. Coordinates are normalized
to one repeat. Noise is sampled in the optical frame, not in screen space.
"""

from pathlib import Path
import numpy as np
from PIL import Image

N = 1024
random = np.random.default_rng(814075)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N


def noise(u, v, nx, ny=None):
    """Cubic value noise on a torus, with unit variance after filtering."""
    ny = ny or nx
    cells = random.standard_normal((ny, nx), dtype=np.float32)
    sx, sy = u * nx, v * ny
    fx, fy = np.floor(sx), np.floor(sy)
    x, y = fx.astype(np.int32) % nx, fy.astype(np.int32) % ny
    xx, yy = (x + 1) % nx, (y + 1) % ny
    dx, dy = sx - fx, sy - fy
    h, k = dx * dx * (3 - 2 * dx), dy * dy * (3 - 2 * dy)
    r = ((1 - k) * ((1 - h) * cells[y, x] + h * cells[y, xx])
         + k * ((1 - h) * cells[yy, x] + h * cells[yy, xx]))
    return (r - r.mean()) / max(0.001, r.std())


def cloud(u, v, size, layers, decay, elongation=1):
    values = sum(noise(u, v, size << j, (size * elongation) << j) * decay ** j
                 for j in range(layers))
    return values / values.std()


# Red: the ragged edge of a smoky plume in an otherwise transparent prism.
a = cloud(X, Y, 4, 5, 0.53)
b = cloud(X, Y, 3, 5, 0.52)
u, v = X + 0.043 * a, Y + 0.034 * b
lift = cloud(u, v, 4, 6, 0.63, 2)
smoke = 0.49 + 0.148 * lift + 0.057 * cloud(u, v, 13, 5, 0.58, 2)

# Green: curtains of minute cavities, forming interrupted feather-like seams.
grain = random.random(X.shape, dtype=np.float32)
fault = cloud(u, v, 6, 6, 0.61, 2)
trace = np.abs(np.sin(4.2 * fault + 2.8 * lift))
lacy = np.maximum(0, 0.28 - trace) * 1.8
particles = np.maximum(0, noise(X, Y, 416) - 0.94) * 0.49
salt = np.maximum(0, 9.0 * grain - 8.18)
feather = (0.095 + 0.18 * np.abs(fault) + lacy + particles + salt)
feather *= np.clip(0.59 + 0.4 * b + 0.33 * fault, 0, 1)

# Blue: asymmetric ledges and interruptions in the horizontal m-face striae.
striations = np.zeros_like(X)
warp = 0.0017 * noise(X, Y, 7) + 0.0004 * noise(X, Y, 52)
for _ in range(187):
    center = random.random()
    width = random.uniform(0.00048, 0.0039)
    dy = (Y[:, :1] - center + 0.5) % 1.0 - 0.5
    rows = np.flatnonzero(np.abs(dy[:, 0]) < 0.021)
    slope = random.uniform(-0.002, 0.002) * np.sin(2 * np.pi * X[0])
    t = (dy[rows] + warp[rows] + slope) / width
    weight = np.clip(random.uniform(0.35, 1.26) + 0.39 * a[rows], 0, 1)
    striations[rows] += (np.exp(-2.3*t*t) - 0.80*np.exp(-0.68*(t-1.10)**2)) * weight
ledges = 0.5 + 0.31 * striations + 0.024 * fault + 0.043 * (grain - 0.5)

# Alpha: small triangular etch pits. Alternating slopes belong to the terminal
# growth faces. Rounded, uneven margins reveal the reflected window below.
etching = np.zeros_like(X)
for _ in range(1750):
    x, y = random.integers(0, N, 2)
    if a[y, x] < -0.5:
        continue
    r = int(random.uniform(2, 5) + random.random()**4 * 19)
    j, i = np.mgrid[-r:r+1, -r:r+1]
    inds = ((y+j) % N, (x+i) % N)
    t = np.maximum(-j, np.abs(i) * 0.866 + j * 0.50) / r
    bevel = np.exp(-168 * (t - 0.46)**2) + 0.34*np.maximum(0, 1.0-2.1*t)
    etching[inds] = np.maximum(etching[inds], bevel * random.uniform(0.33, 1.0))
etching += 0.11 * particles + 0.035 * grain

rgba = np.stack((smoke, feather, ledges, etching), axis=-1)
target = Path(__file__).resolve().parents[2] / "godot/assets/astra/smoky_fields.png"
Image.fromarray(np.uint8(0.5 + np.clip(rgba, 0, 1) * 255)).save(target)
print(target.name, rgba.shape, np.round(rgba.mean(axis=(0, 1)), 4))
