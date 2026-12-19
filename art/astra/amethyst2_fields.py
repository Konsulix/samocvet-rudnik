"""Numerical fields for amethyst2.gdshader. Run with Python, NumPy and Pillow.
No lighting or colour in either texture. RGBA = surface gradient, cloudy volume,
healed fissures. The small RGB map stores three independent iron growths.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra"
rng = np.random.default_rng(8551263)
N = 768
y, x = np.mgrid[:N, :N] / N


def lattice(fx, fy, u=x, v=y):
    values = rng.standard_normal((fy, fx))
    s, t = u*fx, v*fy
    i, j = np.floor(s).astype(int), np.floor(t).astype(int)
    s -= i
    t -= j
    s, t = smooth(s), smooth(t)
    a = values[j % fy, i % fx]*(1-s) + values[j % fy, (i+1) % fx]*s
    b = values[(j+1) % fy, i % fx]*(1-s) + values[(j+1) % fy, (i+1) % fx]*s
    return a*(1-t) + b*t


def smooth(s):
    v = np.clip(s, 0, 1)
    return v*v*(3-2*v)


def fbm(f, gain=.55, u=x, v=y):
    return sum(lattice(n, n, u, v)*gain**i for i, n in enumerate(f))


def etch():
    """Terraced trigons and patches of finely stepped prism faces."""
    drift = fbm([4, 9, 17, 33, 72])
    age = smooth(.44 + .55*fbm([6, 12, 32, 63]))
    h = .95*drift + age*.17*fbm([42, 84, 191, 373], .51)
    for count, width in [(62, 4), (177, 14), (365, 26)]:
        steps = lattice(width, count, x, y+.0009*drift)
        h += (.22+.83*age) * .10 * np.tanh(steps*2.7) * (62/count)**.35
    for _ in range(2250):
        i, j = rng.integers(0, N, 2)
        r = 2+rng.random()**7*48
        a = np.arange(-int(1.3*r+3), int(1.3*r+3))
        sel = np.ix_((i+a) % N, (j+a) % N)
        u, v = a[None, :]/r, a[:, None]/r
        v = (v+u*rng.normal(0,.05)) * rng.uniform(.87,1.31)
        d = np.maximum(-v, .58*v+np.abs(u)*.93)
        d += .047*drift[sel] + rng.normal(0,.26/r,d.shape)
        shape = smooth((.60-d)*r*.9)
        if r > 7:
            shape += .61*smooth((.46-d)*r*.8)+.39*smooth((.36-d)*r*.72)
        h[sel] -= rng.uniform(.11,.47)*(.17+age[i,j])*shape
    return [.5+.497*np.tanh(3.2*(np.roll(h,-1,a)-np.roll(h,1,a))) for a in (1,0)]


def internal():
    """Distorted density, microfractures, sparse platelets and capillaries."""
    u = x + .050*fbm([4,9,20,45,95], .48)
    v = y + .048*fbm([5,12,23,49], .50)
    volume = fbm([4,7,17,45,104,224], .68, u, v)
    folded = fbm([4,11,26,64,140,261], .47, u, y)
    dust = rng.exponential(.62, x.shape)
    cloud = .49+.22*volume + .046*fbm([84,173,321],.7)
    line = np.exp(-18*np.abs(folded))
    mist = np.exp(-2.9*np.abs(folded))
    plate = np.maximum(0, lattice(150,165)-1.81)+np.maximum(0, lattice(315,311)-1.17)
    sheets = (line+.33*mist*dust+.50*plate)*smooth(.31+fbm([7,13,35,74],.67))
    return cloud, sheets


def hematite():
    """Fractal plumes nucleate on a thin fracture, growing away in fans."""
    side = 1536
    canvas = Image.new("L", (side,side))
    draw = ImageDraw.Draw(canvas)

    def branch(p, theta, reach, level):
        direction = theta
        length = reach / 13
        for k in range(13):
            direction += rng.normal(0,.11)
            u = np.array([np.sin(direction),-np.cos(direction)])
            q = p+length*u
            width = max(.5,side*reach*.037*(1-k/16))
            draw.line([tuple(p*side),tuple(q*side)],int(rng.integers(97,229)),max(1,int(width)))
            for _ in range(13 if level else 4):
                z = (p+(q-p)*rng.random())*side+rng.normal(0,width*1.95+1.6,2)
                r = rng.uniform(.4,width*.65+1.8)
                draw.ellipse([tuple(z-r),tuple(z+r)],int(rng.integers(53,256)))
            if level and k in (2,4,6,8,10):
                for sign in (-1,1):
                    if rng.random()>.15:
                        branch(q, direction+sign*rng.uniform(.25,1.2),
                               reach*rng.uniform(.14,.41)*(1-.042*k),level-1)
            p = q

    for j in range(5):
        start = np.array([.5+rng.uniform(-.046,.046),.79+rng.uniform(-.06,.08)])
        branch(start, (j-2)*.34+rng.uniform(-.16,.16), rng.uniform(.42,.73),3)
    return np.asarray(canvas.resize((512,512), Image.Resampling.LANCZOS))


if __name__ == "__main__":
    data = np.uint8(np.round(255*np.clip(np.dstack([*etch(), *internal()]), 0, 1)))
    Image.fromarray(data).save(OUT / "amethyst2_fields.png")
    iron = np.dstack([hematite() for i in range(3)])
    Image.fromarray(iron).save(OUT / "amethyst2_iron.png")
    print("fields", data.shape, data.mean((0,1)), "plumes", iron.shape, iron.mean((0,1)))
