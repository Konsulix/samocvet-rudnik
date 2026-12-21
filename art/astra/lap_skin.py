"""Bake tileable material data for gem_carve. Run from the repository root."""
import numpy as np
from PIL import Image, ImageDraw

size = 768
rng = np.random.default_rng(413)
u = rng.uniform
y, x = np.indices((size, size))


def field(w, h=None):
    a = rng.standard_normal((h or w, w)).astype('f')
    im = Image.fromarray(np.tile(a, (3, 3)))
    return np.array(im.resize((3*size, 3*size), Image.Resampling.BICUBIC))[size:2*size, size:2*size]


def sample(a, dx, dy):
    return a[(y+dy.round().astype(int)) % size, (x+dx.round().astype(int)) % size]


def clip(v):
    return np.clip(v, 0, 1)


# Broad cleavage steps, fine lamellae, worn salt-and-pepper islands.
macro = field(6)*.52 + field(15)*.29 + field(45)*.15
fines = field(115)*.27 + field(316)*.18 + field(size)*.11
patch = clip(.38 + macro*.53 + fines*.73)
strata = sample(field(5, 88) + field(11, 311)*.8, x*0, field(6)*2 + macro)
height = macro*4 + field(30)*.68 + field(96)*.26
height += strata*.29 * (1-patch) + fines*(patch+.13)
height += np.round(field(10)*3 + macro*2 + fines*.14)*.37
# Recessed triangular etch pits with stepped rims.
for i in range(900):
    r = int(3 + 47*rng.random()**4)
    dy, dx = np.mgrid[-r:r, -r:r]
    grid = ((dy + rng.integers(size)) % size, (dx + rng.integers(size)) % size)
    a = u(-.12, .12) + rng.integers(2)*np.pi
    d = np.maximum.reduce([dx*np.cos(t)+dy*np.sin(t) for t in a+np.arange(3)*np.pi*2/3])
    pit = clip(1 - 2*d/r + .034*fines[grid])
    height[grid] -= (pit + .21*np.ceil(pit*4))*u(.23, 1.55)
    patch[grid] *= 1 - .5*pit

# Feather inclusions. Main fractures fork into hairlines and tiny voids.
veil = Image.new("L", (size, size))
pen = ImageDraw.Draw(veil)


def feather(p, a, length, weight):
    for i in range(12):
        a += u(-.29, .29)
        q = p + np.array([np.cos(a), np.sin(a)])*length*u(.018, .155)
        strength = weight*(1-i*.061)*u(.35, 1.25)
        for offset in ((x, y) for x in (-size, 0, size) for y in (-size, 0, size)):
            if np.all(p+offset >= -48) and np.all(p+offset <= size+48):
                pen.line([tuple(p+offset), tuple(q+offset)], int(strength), 1+int(strength>138))
        if length > 34 and rng.random() < .26:
            feather(q, a+rng.choice([-1, 1])*u(.35, 1.16), length*u(.2, .54), weight*.71)
        p = q


for i in range(46):
    feather(u(0, size, 2), u(0, 6.28), u(42, 250), u(140, 295))
fracture = np.array(veil)/255
fracture = sample(fracture, field(110)*.6, field(90)*.74)
fracture = clip(fracture + np.maximum(0, fines-.56)*patch*2)
height -= fracture*.69
slopes = [(np.roll(height, -1, k)-np.roll(height, 1, k))*.45+.5 for k in (1, 0)]
rgba = np.stack([*slopes, patch, fracture], axis=2)
Image.fromarray(np.uint8(255*clip(rgba))).save("godot/assets/lapidary/skin.png")
