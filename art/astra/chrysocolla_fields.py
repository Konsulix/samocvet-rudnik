"""Rebake periodic *data* maps. Python, NumPy and Pillow, no input art.

ore.rg   dissolved copper and suspended chalcedony at different depths
ore.b    seams of pale silica, from advection along the precipitation front
ore.a    desiccation cracks with arrested ends and variable aperture
rind.rg  slopes of the etched rind
rind.b   rough mineral grains
rind.a   broken pits, from microscopic oxidised spots up to open pores
inlay.rg slopes across the lip and hammered copper
inlay.ba copper coverage and depth below the enamel
"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 768
out = Path(__file__).resolve().parents[2] / "godot/assets/astra"
rng = np.random.default_rng(16711929)
y, x = np.indices((N, N), dtype=float)
k = np.fft.fftfreq(N) * N
f2 = k[None, :] ** 2 + k[:, None] ** 2


def field(low, high, decay=1.6):
    wave = np.fft.fft2(rng.standard_normal(f2.shape))
    wave *= (low * low + f2) ** (-0.5 * decay) * np.exp(-f2 / (high * high))
    z = np.fft.ifft2(wave).real
    return (z - z.mean()) / z.std()


def sample(z, u, v):
    i = np.floor(u).astype(int)
    j = np.floor(v).astype(int)
    s, t = u - i, v - j
    a, b = i % N, (i + 1) % N
    c, d = j % N, (j + 1) % N
    return (z[c, a] * (1-s) + z[c, b] * s) * (1-t) + (z[d, a] * (1-s) + z[d, b] * s) * t


def ramp(z):
    z = z.clip(0, 1)
    return z * z * (3 - 2 * z)


def cracks(count, u, v, width):
    # Distance to a bisector, in texels. Adjacent polygons share a crack
    # but a second generation advances only into the most dehydrated beds.
    scale = N / count
    a, b = u / scale, v / scale
    i, j = np.floor(a).astype(int), np.floor(b).astype(int)
    cells = rng.uniform(0.06, 0.94, (count, count, 3))
    first = np.full_like(u, 1e5)
    second = first.copy()
    tag = q = np.zeros_like(u)
    for dz in range(-1, 2):
        for dx in range(-1, 2):
            ox, oy, age = cells[(j+dz) % count, (i+dx) % count].transpose(2, 0, 1)
            dist = ((i+dx+ox-a)**2 + (j+dz+oy-b)**2) ** 0.5
            new = dist < first
            q = np.where(new, tag, np.where(dist < second, age, q))
            tag = np.where(new, age, tag)
            second = np.minimum(second, np.maximum(first, dist))
            first = np.minimum(first, dist)
    gap = (second-first) * scale / (width * (0.44 + 0.60*(tag+q)))
    return np.exp(-gap**1.45) * ramp(0.25 + 0.86 * np.abs(q-tag) + 0.48*(q+tag))


def save(name, *channels):
    path = out / ("chrysocolla_" + name + ".png")
    data = np.stack(channels, axis=-1).clip(0, 1)
    Image.fromarray(np.rint(255*data).astype(np.uint8)).save(path)
    print(path.name, path.stat().st_size)


# The soft translucent ribbons grew before the sharp dry network.
rift = field(3, 45, 1.95)
dust = field(38, 270)
grain = field(104, 440, 1.29)
a = x + 23*field(3, 19, 1.88) + 3.8*field(14, 75) + 0.42*dust
b = y + 32*field(3, 24, 1.89) + 4.7*field(12, 84) + 0.54*grain
copper = sample(field(3, 62, 1.86), a, b)
plume = sample(field(8, 92, 1.65), a*2.0+9*copper, b-12*copper)
wash = 0.61*copper + 0.46*rift + 0.29*plume + 0.067*dust
milk = sample(field(6, 140), x+12*wash, y+28*wash) + 0.25*dust
line = np.abs(wash + 0.19*milk - 0.12)
silk = np.exp(-line*8.6) + 0.63*np.exp(-np.abs(line-0.31)*19)
silk *= ramp(0.62+0.38*field(5, 65)+0.094*dust)
u = x + 7.5*field(4, 33) + 1.00*field(22, 105) + 0.18*grain
v = y + 6.7*field(5, 34) + 1.15*field(26, 149) + 0.16*dust
dry = field(4, 57, 1.75)
fissure = cracks(8, u, v, 2.45) * ramp(0.98+0.31*dry)
hair = cracks(21, u+4.1*plume, v, 1.38) * ramp(0.48+0.41*dry+0.08*dust)
craze = np.maximum(fissure, 0.77*hair)
save("ore", 0.5+0.234*wash, 0.5+0.195*milk, silk+0.12*abs(plume), 0.015+craze)

# Spread along the existing fractures. A channel with a dark moat and a
# convex metal filling. All three profiles share the same periodic field.
spread = np.fft.ifft2(np.fft.fft2(craze)*np.exp(-2*(np.pi*2.35/N)**2*f2)).real
opening = ramp((spread-0.032)/0.101)
metal = ramp((spread-0.122)/0.089)
crown = ramp((spread-0.113)/0.34)
depth = opening*(0.96-0.40*metal-0.43*crown+0.057*plume+0.017*dust)
# Store the convex slope independently of the opposite wall. Otherwise
# they cancel at the card's mip level. Shade the outer lip in the shader.
profile = 0.67*crown+0.32*metal-0.09*plume-0.02*dust
tilt = [0.5+0.49*np.tanh(2.8*(np.roll(profile,1,axis)-np.roll(profile,-1,axis)))
        for axis in (1,0)]
save("inlay", *tilt, metal, depth)

# Clusters of angular holes with a rough, slightly raised broken lip.
pits = np.zeros_like(wash)
relief = (0.093*rift + 0.038*wash + 0.013*plume + 0.014*dust + 0.009*grain
          - 0.28*craze - 0.075*np.roll(craze, -1, 0) + 0.024*silk)
for i in range(4500):
    ix, iy = rng.integers(0, N, 2)
    s = 0.85 + 9.0 * rng.random()**9
    r = np.arange(-int(1.7*s+2), int(1.7*s+3))
    sel = np.ix_((iy+r) % N, (ix+r) % N)
    angle = rng.normal(0.55, 0.58)
    dx = (r[None, :]*np.cos(angle) - r[:, None]*np.sin(angle)) / s
    dy = (r[None, :]*np.sin(angle) + r[:, None]*np.cos(angle)) / s
    dy *= rng.uniform(0.99, 2.7)
    dist = np.maximum(np.abs(dx)*0.92, np.abs(dy)+np.abs(dx)*0.32)
    dist += 0.13*dust[sel] + 0.18*grain[sel]/s
    core = ramp((1.12-dist)*(s*0.68+0.5))
    lip = np.exp(-((dist-1.10)*s)**2)
    power = rng.uniform(0.34, 1.0)*ramp(0.87+0.36*dry[iy, ix])
    pits[sel] = np.maximum(pits[sel], core*power)
    relief[sel] -= power * (0.27*core-0.094*lip) * s**0.48
slope = [0.50 + 0.496*np.tanh(5.1*(np.roll(relief, 1, axis)-np.roll(relief, -1, axis)))
         for axis in (1, 0)]
save("rind", *slope, 0.5+0.139*grain+0.101*dust+0.048*dry, 0.014+pits)
