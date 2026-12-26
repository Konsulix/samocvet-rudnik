"""Bake periodic material data for sulphur.gdshader. Requires NumPy and Pillow.
Run from the worktree root. The channels are signed slope X/Y, turbidity
and microfracture density. No lighting or surface colour is stored here.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(755031)
y, x = np.indices((N, N), dtype=np.float32) / N


def norm(v):
    return (v-v.mean()) / v.std()


def sample(v, s, t):
    sy, sx = v.shape
    u, w = (s % 1) * sx, (t % 1) * sy
    i, j = u.astype('i') % sx, w.astype('i') % sy
    p, q = (i+1) % sx, (j+1) % sy
    a, b = u % 1, w % 1
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    return ((1-a)*v[j, i] + a*v[j, p])*(1-b) + ((1-a)*v[q, i] + a*v[q, p])*b


def noise(nx, ny=None, s=x, t=y):
    return norm(sample(rng.standard_normal((ny or nx, nx)), s, t))


def fractal(base, steps, decay, s=x, t=y):
    return norm(sum(noise(base << i, None, s, t)*decay**i for i in range(steps)))


def delta(v, axis):
    return (np.roll(v, 1, axis)-np.roll(v, -1, axis))*0.5


def make_field():
    # Platelets bounded by the three fast growth directions on a {111} face.
    # Competing growth fronts meet along a sharp angular line.
    warp = fractal(6, 6, 0.62)
    warp_y = fractal(8, 6, 0.63)
    s = x + 0.0016*warp
    t = y + 0.0014*warp_y
    floor = np.zeros_like(s)-10
    for _ in range(64):
        u = (s-rng.random()+0.5) % 1-0.5
        v = (t-rng.random()+0.5) % 1-0.5
        thick = rng.uniform(0.7, 1.6)
        dist = np.maximum(-v*0.88, 0.43*v+abs(u)*thick)
        floor = np.maximum(floor, rng.uniform(-0.05, 0.08)-dist)
    steps = 136*floor + 0.093*warp
    h = (np.arctan(3.2*np.sin(steps*6.283)) + 0.72*np.sin(steps*1.65))
    scuff = fractal(17, 5, 0.71)
    use = np.clip(warp_y*0.26+scuff*0.22+0.29, 0, 1)
    h = h*use*0.60 + floor*51 + noise(9, 122, s, t)*0.46 + 0.63*scuff*use + 0.18*warp
    # Long curved feathers of fluid with entrained islands of vapour.
    u = x + 0.021*fractal(4, 6, 0.53)
    v = y + 0.022*fractal(5, 6, 0.53)
    cloud = fractal(6, 7, 0.73, u, v)
    river = noise(9, 16, u, v) + 0.067*scuff
    fissure = np.exp(-15*abs(river)) * np.clip(0.76+0.46*warp, 0, 1)
    arc = np.exp(-18*abs(river+0.22+scuff*0.055))
    haze = np.clip(0.17+0.29*cloud+0.12*scuff, 0, 1)
    grit = np.maximum(0, noise(227, 324, u, v)-1.21)
    powder = 0.84*fissure + haze*(0.39*arc+grit) + 0.34*np.maximum(0, scuff-1.42)
    return np.dstack((0.5+0.25*np.tanh(delta(h, 1)*2.65),
                      0.5+0.25*np.tanh(delta(h, 0)*2.65),
                      0.46+0.21*cloud, powder))


if __name__ == "__main__":
    dest = Path('godot/assets/astra/sulphur_fields.png')
    pix = np.rint(255*np.clip(make_field(), 0, 1)).astype('uint8')
    Image.fromarray(pix).save(dest)
