"""Bake lichen pigment/coverage and tangent slopes/height. No source artwork."""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra"
N = 256
rng = np.random.default_rng(76349)
y, x = (np.indices((N, N)) + .5) * (2/N) - 1
# old centre, growing edge, lip, apothecium, basal hyphae (sRGB)
PALETTES = [
    ("91511c", "eda62c", "ffdc72", "b3400a", "462412"),
    ("69702b", "c6d63e", "e1e98a", "24241b", "191714"),
    ("535443", "93ae8b", "d3dac1", "64392a", "29251d"),
    ("837e72", "c9c7b9", "f4f1dd", "654239", "3e3734"),
]


def noise(n):
    # Smooth value noise sampled at the texel centres.
    a = rng.standard_normal((n+1, n+1))
    u = (np.arange(N)+.5)*n/N
    i = u.astype(int)
    t = u-i
    t = t*t*(3-2*t)
    b = a[:, i]*(1-t)+a[:, i+1]*t
    return (b.T[:, i]*(1-t)+b.T[:, i+1]*t).T


def smooth(a, b, q):
    t = np.clip((q-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def mix(a, b, t):
    return a+(b-a)*t[..., None]


def areoles(u, v, size):
    # Distance to a warped Voronoi seam and individual island tones.
    pts = rng.uniform(.08, .92, (32, 32, 3))
    u, v = u/size+15, v/size+15
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    first, second, tone = np.inf, np.inf, 0
    for a in range(-1, 2):
        for b in range(-1, 2):
            p = pts[i+a, j+b]
            d = np.hypot(u-i-a-p[..., 0], v-j-b-p[..., 1])
            second = np.minimum(second, np.maximum(first, d))
            tone = np.where(d < first, p[..., 2], tone)
            first = np.minimum(first, d)
    return second-first, tone


def cups(u, v, count, outer, inner, size):
    circles = []
    d = np.full_like(u, 10.)
    for _ in range(120):
        r = rng.uniform(.48, 1.15)*size
        a, b = rng.uniform(-outer, outer, 2)
        if not inner+r < np.hypot(a, b) < outer-r: continue
        if any(np.hypot(a-i, b-j) < (r+s)*.94 for i,j,s in circles): continue
        circles.append((a,b,r))
        d = np.minimum(d, np.hypot(u-a, (v-b)*rng.uniform(.8, 1.2))/r)
        if len(circles) >= count: break
    return d


def colony(kind, variant):
    old, tip, lip, disc, base = [np.array(list(bytes.fromhex(c))) for c in PALETTES[kind]]
    leafy = kind in (0, 2)
    mapped = kind == 1
    grain = noise(108)
    fine = noise(48)
    broad = noise(8)
    u = x + noise(6)*.035 + noise(23)*.011 + fine*.005
    v = y + noise(6)*.035 + noise(23)*.011 + noise(50)*.005
    r = np.hypot(u, v)
    a = np.arctan2(v, u)
    seam, tone = areoles(u, v, .155 if mapped else .128)
    cells = smooth(.09, .27, seam) if mapped else smooth(.01, .16, seam)
    ring = .31 if variant == 3 else 0
    # Unequal radial folds branch near the edge. A pair of rounded tips
    # grows on each rib, with a deeper cleft between neighbouring ribs.
    phase = a*rng.integers(10, 16) + broad*.46 + .8*np.sin(4*a+variant)
    fold = (.5+.5*np.cos(phase))**.45
    split = (.5+.5*np.cos(phase*2+2.7+.7*noise(7)))**.4
    fringe = smooth(.36, .76, r)
    if leafy:
        outline = .56+.225*fold+.082*split+.039*broad+.012*fine
        ridge = (fold*.67+split*.33)
        relief = cells*(1-fringe)+ridge*fringe
    else:
        outline = .782+.06*broad+.043*(tone-.5)+.045*(fold-.5)+.014*fine
        relief = cells
    edge = np.minimum(outline, .955)-r
    if ring: edge = np.minimum(edge, r-ring+.045*noise(12)+.025*fine)
    border = .05 if mapped else .024
    cover = smooth(-border-.009, -border+.004, edge)
    skin = smooth(-.005, .019, edge)
    curl = np.exp(-((edge-.029)/.035)**2)
    new = smooth(.14, .82, r+.105*broad)
    colour = mix(old, tip, new)
    colour = mix(colour, lip, curl*(.72 if leafy else .25))
    colour *= (1+.26*(tone-.5)+.043*fine+.034*grain+.047*broad)[..., None]
    light = relief if mapped else smooth(.015,.66,relief)*.7+.3
    colour = mix(base, colour, light*skin)
    h = skin*(.22+.32*relief+.034*fine+.021*grain+.07*broad)
    if leafy: h += skin*(.23*curl+.16*fringe*fold)
    # Cushioned discs stand above the old crust, with a sunken centre.
    d = cups(x+.009*noise(19), y+.009*noise(19), (14,6,4,19)[kind],
             .56 if leafy else .7, ring, (.108,.065,.132,.105)[kind])
    rim = smooth(.57,.84,d)
    fruit = smooth(1.13,.91,d)*skin
    colour *= (1-.58*smooth(1.48,1.,d))[...,None]
    colour = mix(colour, mix(disc, lip if not mapped else old, rim), fruit)
    h += (.68+.28*rim+.019*grain-h)*fruit
    dy, dx = np.gradient(h)
    # Encode signed tangent slopes and actual relief separately.
    norm = np.sqrt(dx*dx+dy*dy+.125**2)
    shape = np.stack((.5-.5*dx/norm, .5-.5*dy/norm, h), axis=2)
    pigment = np.dstack((colour/255, cover))
    return pigment, shape


if __name__ == "__main__":
    tiles = [[colony(k, i) for i in range(4)] for k in range(4)]
    for channel, name in enumerate(("lichen", "lichen_relief")):
        atlas = np.vstack([np.hstack([tile[channel] for tile in row]) for row in tiles])
        Image.fromarray(np.uint8(np.clip(atlas*255+.5, 0, 255))).save(OUT / (name+".png"))

