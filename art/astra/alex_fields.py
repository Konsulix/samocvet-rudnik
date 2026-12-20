"""Rebuild the two periodic/volumetric data maps for alexandrite (NumPy, Pillow).

No view, colour or lighting is baked. Each channel is a scalar field.
Run with python art/astra/alex_fields.py from the worktree.
"""
from pathlib import Path
import math

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra"
N = 768
Y, X = np.mgrid[:N, :N] / N
rng = np.random.default_rng(8820371)


def noise(nx, ny, u=X, v=Y):
    """Periodic cubic value noise with independent grain size along each axis."""
    grid = rng.normal(size=(ny, nx))
    a, b = u * nx, v * ny
    i, j = np.floor(a).astype(int), np.floor(b).astype(int)
    a, b = a - i, b - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    top = (1 - a) * grid[j % ny, i % nx] + a * grid[j % ny, (i+1) % nx]
    bottom = (1 - a) * grid[(j+1) % ny, i % nx] + a * grid[(j+1) % ny, (i+1) % nx]
    return (1 - b) * top + b * bottom


def rough(x, y, layers=5, decay=0.56, u=X, v=Y):
    return sum(decay**k * noise(x << k, y << k, u, v) for k in range(layers))


def save(name, channels):
    data = np.uint8(np.rint(255 * np.clip(np.stack(channels, axis=-1), 0, 1)))
    Image.fromarray(data).save(OUT / name, compress_level=9)
    print(name, data.shape, data.mean((0, 1)), data.std((0, 1)))


def lattice():
    # Interrupted parallel growth steps and flat-bottomed etch pits.
    drift = rough(4, 6, 6)
    erode = np.clip(0.52 + 0.39 * rough(5, 5), 0, 1)
    bow = 0.0016 * drift + 0.0024 * noise(3, 4)
    ledges = rough(6, 44, 4, 0.72, X, Y + bow)
    h = 0.63 * drift + 0.14 * ledges + 0.043 * rough(67, 50, 4)
    h += erode * (noise(361, 377) * 0.044 + 0.16 * np.tanh(5 * ledges))
    for _ in range(2700):
        i, j = rng.integers(0, N, 2)
        r = 2.4 + 56 * rng.random()**9
        s = r * rng.uniform(0.24, 0.95)
        ix = np.arange(-math.ceil(1.46*r), math.ceil(1.46*r)+1)
        iy = np.arange(-math.ceil(1.54*s), math.ceil(1.54*s)+1)
        box = np.ix_((j+iy) % N, (i+ix) % N)
        a, b = ix[None, :] / r, iy[:, None] / s
        a = np.abs(a + rng.normal(0.0, 0.16)*b)
        b = np.abs(b)
        d = np.maximum(np.maximum(a, b), (a + b) * rng.uniform(0.61, 0.88))
        d += rng.normal(0.0, 0.47/r, d.shape) + 0.06 * drift[box]
        depth = np.clip((1-d)*s, 0, 1) + 0.64 * np.clip((0.72-d)*s, 0, 1)
        h[box] -= depth * (0.05 + 0.51 * erode[j, i]) * rng.uniform(0.34, 1.0)
    slopes = [0.5 + 0.49 * np.tanh(2.42*(np.roll(h, -1, k) - np.roll(h, 1, k))) for k in (1, 0)]

    # Internal clouds are independent of striations. An oblique healed sheet
    # contains dense islands of tiny droplets, and sharp open sections.
    u = X + 0.032 * rough(4, 3, 6)
    v = Y + 0.035 * rough(4, 6, 6)
    fines = rough(81, 102, 3, 0.74)
    cloud = 0.49 + 0.194 * rough(4, 6, 6, 0.65, u, v) + 0.038 * fines
    plane = rough(6, 5, 6, 0.48)
    mask = np.clip(0.42+0.52*rough(8, 11, 5, 0.73), 0, 1)
    flake = np.maximum(0, noise(216, 246)-1.44) + np.maximum(0, noise(72, 81)-1.86)
    frost = mask * (np.exp(-np.abs(plane)*23) + flake
                    + np.exp(-np.abs(plane)*3.2) * rng.exponential(0.22, X.shape))
    return [*slopes, cloud, frost]


def stroke(grid, p, q, radius, value):
    """Accumulate a segment of a dendrite in one plane of a fracture."""
    a, b = p * N, q * N
    lo = np.maximum(np.floor(np.minimum(a, b)-radius-1).astype(int), 0)
    hi = np.minimum(np.ceil(np.maximum(a, b)+radius+1).astype(int), N)
    if np.any(hi <= lo):
        return
    v, u = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
    d = b - a
    t = np.clip(((u-a[0])*d[0] + (v-a[1])*d[1]) / max(0.00001, d@d), 0, 1)
    dist = np.hypot(u-a[0]-t*d[0], v-a[1]-t*d[1])
    patch = grid[lo[1]:hi[1], lo[0]:hi[0]]
    np.maximum(patch, value*np.clip(radius+0.71-dist, 0, 1), out=patch)


def dendrite(lean, side):
    grid = np.zeros_like(X)

    def branch(point, direction, length, level, width):
        # Leave space for dark glass between branchlets after minification.
        n = (3, 5, 8, 15)[level]
        angle = direction
        for i in range(n):
            angle += rng.normal(0.0, 0.052) - 0.18*(angle-direction)
            d = np.array([math.sin(angle), -math.cos(angle)])
            dest = point + d * length / n * rng.uniform(0.73, 1.26)
            stroke(grid, point, dest, width*(1-0.47*i/n), rng.uniform(0.82, 1.15))
            point = dest
            if level and i > 0 and i < n-1 and rng.random() < 0.91:
                away = (-1)**i * side
                r = length * rng.uniform(0.25, 0.38) * (1.0 - 0.61*i/n)
                branch(point, angle+away*rng.uniform(0.84, 1.15), r, level-1, width*0.65)
    source = np.array([0.43, 0.922])
    branch(source, lean, 0.83 if side==1 else 0.51, 3 if side==1 else 2, 4.1 if side==1 else 3.3)
    return grid * np.clip(0.98+0.16*rough(110, 67, 3), 0.21, 1.2)


def needles():
    # Tapered, parallel bundles with gaps between the copper blades.
    grid = np.zeros_like(X)
    for x, y, angle, count in [(0.23, 0.85, 0.58, 9), (0.32, 0.93, 0.22, 5),
                               (0.13, 0.64, 1.08, 4), (0.49, 0.68, 0.56, 4)]:
        for i in range(count):
            a = angle + rng.normal(0, 0.061)
            p = np.array([x + 0.019*i, y + rng.normal(0, 0.065)])
            d = np.array([math.sin(a), -math.cos(a)]) * rng.uniform(0.32, 0.89)
            width = rng.uniform(1.4, 4.4)
            for j in range(8):
                stroke(grid, p+d*j/8, p+d*(j+1)/8, width*(1-0.074*j), rng.uniform(0.68, 1.08))
    return grid


def silk():
    # Horizontal rutile tubes and patches of optically active fine silk.
    hairs = rough(4, 110, 3, 0.8, X, Y+0.0009*noise(4, 3))
    density = np.clip(0.56+0.26*rough(6, 10), 0.13, 1.0)
    return [dendrite(0.21, 1), dendrite(-0.64, -1), density * (0.72 + 0.29*hairs), needles()]


if __name__ == "__main__":
    save("alex_lattice.png", lattice())
    save("alex_silk.png", silk())
