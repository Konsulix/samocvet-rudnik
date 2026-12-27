"""Bake four periodic *data* fields for arsenic sulphide, in linear space.

R, G = slopes of the growth surface. B = density of the cloudy bands.
A = thin, interrupted sheets of entrained particles. The latter two
are sampled in the ray, independently of the face parametrisation.
Run with py art/astra/fire/realgar_fields.py. Needs NumPy and Pillow.
"""
from pathlib import Path

import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(8720557)
Y, X = np.indices((N, N), dtype=np.float32)


def curve(f):
    return f * f * (3 - 2 * f)


def limit(f):
    return np.clip(f, 0, 1)


def field(w, h=None, u=X, v=Y):
    """C1 periodic value noise, with independent pitches."""
    h = h or w
    g = rng.standard_normal((h, w), dtype=np.float32)
    a, b = u * (w / N), v * (h / N)
    i, j = np.floor(a).astype('i'), np.floor(b).astype('i')
    s, t = curve(a - i), curve(b - j)
    k, m = (i + 1) % w, (j + 1) % h
    i, j = i % w, j % h
    return ((1 - t) * (g[j, i] * (1 - s) + g[j, k] * s) +
            t * (g[m, i] * (1 - s) + g[m, k] * s)).astype('f')


def octave(f, n, gain, ratio=1, **kw):
    return sum(gain**i * field(f << i, ratio * (f << i), **kw) for i in range(n))


def facet():
    # Long striae break off at irregular cross-steps. Narrow bands
    # are interrupted by dull, pitted patches on the basal planes.
    warp = 1.32 * octave(7, 5, .47)
    run = X + .42 * warp + 1.9 * field(12, 4)
    scars = octave(8, 6, .69)
    mask = curve(limit(.58 + .42 * field(13, 8) - .1 * scars))
    lines = (1.22 * field(76, 5, run) + .84 * field(224, 18, run) +
             .49 * field(488, 43, run) + .36 * field(822, 61, run))
    surface = mask * lines + .84 * scars
    bands = octave(6, 5, .44, 3) + .13 * warp
    surface += 1.0 * np.tanh(bands * 6) + .49 * np.tanh(bands * 18 - 12)
    # A family of nested, skewed negative crystals. Wrap stencils so
    # even depressions crossing the tile boundary remain continuous.
    pitting = np.zeros_like(surface)
    for _ in range(2010):
        a, b = rng.integers(N, size=2)
        r = 1.25 + 25 * rng.random()**5
        if rng.random() > .36 + .23 * scars[b, a]:
            continue
        x, y = np.meshgrid(np.arange(-int(2*r+2), int(2*r+3)),
                           np.arange(-int(2*r+2), int(2*r+3)))
        u, v = (a+x) % N, (b+y) % N
        q = x + .21 * y + .44 * warp[v, u]
        z = (.58 + rng.random()) * y - .12 * q
        d = np.maximum(np.maximum(abs(z), abs(q)), .63*abs(z)+.69*abs(q))
        pitting[v, u] += rng.uniform(.7, 2.3) * (
            curve(limit((r-d)/1.8)) + .61*curve(limit((.63*r-d)/1.5)))
    surface -= pitting
    surface += (.045 + .13 * limit(.6 + scars)) * field(910)
    return [(.5 + .478 * np.tanh((np.roll(surface, -1, axis) -
                                   np.roll(surface, 1, axis)) * .96))
            for axis in (1, 0)]


def inner():
    # Fold soft density layers, then shear a different, finer family
    # into feathers interrupted by sharp little windows.
    z = 66 * octave(3, 6, .49)
    q = 38 * octave(5, 6, .51)
    f = octave(4, 6, .61, 2, u=X + q, v=Y + z)
    fog = .51 + .19 * f + .073 * octave(13, 6, .68)
    veins = field(6, 17, X+z*.26, Y+q*.47) + .19*octave(17, 5, .60)
    sheets = .8 * np.exp(-abs(veins)*10) + .49 * np.exp(-abs(veins+.27)*21)
    splinters = limit(field(38, 234, X, Y + 2*X + 6*veins)*1.25 - .4)
    grains = limit(1.05 * field(595) - .9)
    buried = limit(.37 + .31*octave(8, 5, .73) - .19*f)
    inclusions = (sheets+grains*.84+splinters*.82)*buried
    return [fog, inclusions]


if __name__ == "__main__":
    out = Path(__file__).resolve().parents[3] / 'godot/assets/astra/realgar_fields.png'
    channels = facet() + inner()
    for c in channels:
        print(np.round(np.percentile(c, [1, 10, 50, 90, 99]), 3))
    packed = np.rint(limit(np.stack(channels, axis=-1))*255).astype('uint8')
    Image.fromarray(packed).save(out)
