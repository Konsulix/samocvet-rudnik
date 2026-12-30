"""Bake periodic material data only. No light, silhouettes or marks in screen space."""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4] / "godot/assets/astra"
N = 1024
Y, X = np.indices((N, N), dtype=np.float32) / N
R = np.random.default_rng(20261226)


def field(w, h=None, x=X, y=Y):
    h = h or w
    tile = R.standard_normal((h, w), dtype=np.float32)
    u, v = x*w, y*h
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    a, b = u-i, v-j
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    return sum(tile[(j+dj) % h, (i+di) % w]*tx*ty
               for di, tx in enumerate([1-a, a]) for dj, ty in enumerate([1-b, b]))


def fbm(w, h, levels, falloff, **args):
    return sum(field(w << i, h << i, **args)*falloff**i for i in range(levels))


def relief():
    # Long parallel growth lamellae. Many split or fade within a single face.
    bend = field(4, 3)*.00072 + field(25, 16)*.00024
    f = fbm(27, 3, 5, .82, x=X+bend)
    axes = fbm(9, 7, 5, .69)
    steps = np.tanh(3.2*field(54, 4, X+bend))
    lines = fbm(107, 9, 3, .81, x=X+bend)
    h = .32*axes + .62*f + .29*steps + .2*lines + .13*field(37, 97)
    # Pairs of short, offset scars, with platy floors and steep walls.
    scars = np.zeros_like(h)
    for count, scale in [(26, 34), (132, 16), (970, 6)]:
        for _ in range(count):
            u, v = R.integers(0, N, 2)
            r = R.uniform(.35, 1)*scale
            width, height = r*R.uniform(.18, .83), r*R.uniform(1.0, 2.6)
            a, b = int(2+width*1.35), int(2+height*1.35)
            j, i = np.ogrid[-b:b+1, -a:a+1]
            sel = np.ix_((j[:, 0]+v) % N, (i[0]+u) % N)
            q, p = i/width, j/height
            g = np.maximum(abs(q), np.maximum(.55*abs(q)+p, -p+.24*q))
            g += .029*f[sel] + .033*lines[sel]
            t = np.clip((1.-g)*min(15., .86*r), 0, 1)
            h[sel] -= R.uniform(.52, 2.96)*(t+.37*np.clip(1.-g, 0, 1))
            scars[sel] += .55*t
    h += .03*field(512)
    dx, dy = [np.roll(h, -1, k) - np.roll(h, 1, k) for k in (1, 0)]
    return [.5 + .49*np.tanh(1.14*dx), .5 + .49*np.tanh(1.56*dy),
            .50 + .177*f + .08*lines, .59 + .13*axes - .59*scars]


def veil():
    # Carbonate clouds, broken sheets of fluid inclusions, and the uneven
    # fine white fibres that scatter grazing light below an etched surface.
    x = X + .027*fbm(4, 5, 6, .54)
    y = Y + .021*fbm(3, 3, 6, .59)
    mist = fbm(4, 5, 7, .72, x=x, y=y)
    layer = fbm(13, 9, 6, .69, x=x, y=y)
    stratum = fbm(3, 11, 6, .73, x=x, y=y)
    dust = np.exp(-14*abs(stratum)) * (layer+.7)
    needles = fbm(39, 3, 4, .82, x=X+.0025*layer)
    flecks = np.maximum(0, field(235)+.49*field(475)-1.04)**2
    return [.5+.163*mist, .47+.15*layer+.28*dust, .53+.175*needles,
            .06+.38*dust+.42*flecks+.16*np.maximum(0, stratum-1.28)]


if __name__ == "__main__":
    for name, generate in (("silk", relief), ("cloud", veil)):
        packed = np.rint(np.clip(np.stack(generate(), axis=2), .005, 1)*255).astype("uint8")
        Image.fromarray(packed).save(ROOT/f"aragonite_{name}.png")
