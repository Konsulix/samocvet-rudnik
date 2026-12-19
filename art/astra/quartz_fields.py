"""Bake three periodic scalar functions for quartz. No colour data.
R = transverse growth steps, G = triangular hillocks, B = feather fractures.
Run once with NumPy. Godot mipmaps filter fine steps at card scale.
"""
from pathlib import Path
import numpy as np
from fields import field, data_png


def make(n):
    rng = np.random.default_rng(430901)
    y, x = np.mgrid[:n, :n] / n
    a, b = field(n, rng), field(n, rng)
    coarse, middle, small, dust = a(4), a(16), a(57), a(166)
    flow = b(5)
    torn = b(24)
    grain = b(110)
    # Finely grouped terraces interrupted at different positions across a face.
    v = y + .0021 * coarse + .00082 * middle + .00022 * small
    steps = np.zeros_like(y)
    for count, scale, warp in ((29, .41, .0011), (76, .27, .0005), (153, .19, .00029)):
        h = (np.arange(count) + rng.uniform(-.48, .48, count)) / count
        onset = rng.random(count)
        width = rng.uniform(.0028, .011, count) / np.sqrt(count / 29)
        amp = rng.uniform(.16, 1, count)
        vv = (v + flow * warp) % 1
        for offset in (-1, 0, 1):
            idx = (np.floor(vv * count).astype(int) + offset) % count
            along = np.abs((x - onset[idx] + .5) % 1 - .5)
            strength = np.clip(1.13 - 2.92 * along + .19 * flow + .075 * torn, 0, 1)
            t = ((vv - h[idx] + .5) % 1 - .5) / width[idx]
            edge = np.exp(-6 * (t + .13)**2) - .55 * np.exp(-3 * (t - .5)**2)
            steps += (scale * amp[idx]) * strength * edge
    steps += .009 * grain + .013 * small
    # Rings of triangular pits, with terraces that fade before the next pit.
    triangles = np.zeros_like(y)
    u = x + .0013 * torn + .00042 * grain
    for tiles, level in ((8, .32), (19, .21), (48, .13)):
        params = rng.random((tiles, tiles, 3))
        ix, iy = np.floor(u * tiles).astype(int), np.floor(v * tiles).astype(int)
        x0, y0, size = params[ix % tiles, iy % tiles].transpose(2, 0, 1)
        dx = u * tiles - ix - .35 - .30 * x0
        dy = v * tiles - iy - .35 - .30 * y0
        d = np.maximum(-dy, .5 * dy + .866 * np.abs(dx))
        dist = d / (.08 + .156 * size)
        shelf = np.clip(5 * (1 - dist), 0, 1)
        ring = .38 * np.sin(20 * dist) + .62 * np.sin(6.28 * dist)
        triangles += level * shelf * (size - .22) * ring
    triangles += .037 * coarse + .036 * middle + .024 * grain + .011 * dust
    # Feathered healing front. Fine secondary streaks split from broad fronts.
    q = .63 * flow + .22 * coarse + .12 * middle + .061 * torn + .021 * grain
    filaments = np.exp(-12 * np.sin(10 * q)**2)
    fringe = np.exp(-5 * np.sin(39 * q + .33 * small)**2)
    broken = np.clip(.47 + .38 * middle - .22 * torn + .32 * small, 0, 1)
    trails = (.43 * filaments + .16 * fringe) * broken
    flecks = np.clip((grain + .72 * dust - 1.65) * 1.3, 0, 1)
    feather = trails + flecks * (.23 + .66 * broken) + .13 * np.maximum(q, 0)
    return np.dstack((.502 + steps * 1.32, .502 + triangles * 1.5, feather))


if __name__ == '__main__':
    dest = Path(__file__).resolve().parents[2] / 'godot' / 'assets' / 'astra'
    data_png(dest / 'quartz_growth.png', make(1024))
