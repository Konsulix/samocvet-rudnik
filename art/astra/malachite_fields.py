"""Periodic growth data shared by the malachite generator and its small companion.
Run with NumPy and Pillow. No baked colour, lighting or specimen-specific pattern.
"""
from pathlib import Path
import numpy as np
from PIL import Image

out = Path(__file__).resolve().parents[2] / "godot/assets/astra"
rng = np.random.default_rng(413890)

def export(name, *channels):
    pixels = np.rint(np.stack(channels, axis=-1).clip(0, 1)*255).astype(np.uint8)
    path = out / ("malachite_" + name + ".png")
    Image.fromarray(pixels).save(path)
    print(path.name, pixels.shape, path.stat().st_size)


def field(w, h, kx, ky, exponent):
    f = (np.fft.fftfreq(w)[None, :]*w/kx)**2 + (np.fft.fftfreq(h)[:, None]*h/ky)**2
    z = np.fft.fft2(rng.standard_normal(f.shape))
    data = np.fft.ifft2(z * (1 + f)**(-0.5*exponent)).real
    return (data - data.mean())/data.std()


def laminae(n, broad):
    # A slow change of concentration ends in a dark wall. The thin, pale
    # precipitates next to it split into two or three lines of different ages.
    x = np.arange(n)
    v = np.zeros(n)
    cuts = np.cumsum(rng.uniform(0.35, 1.65, broad))
    cuts = np.r_[0, np.rint(n*cuts/cuts[-1]).astype(int)]
    for i, (start, end) in enumerate(zip(cuts, cuts[1:])):
        q = (x[start:end] - start)/(end - start)
        lo, hi = rng.uniform(0.03, 0.41), rng.uniform(0.65, 0.99)
        a = rng.uniform(0.26, 2.6)
        zone = lo + (hi-lo) * (1 - q)**a
        zone += rng.uniform(0.01, 0.087)*np.cos(q*np.pi*rng.integers(3, 10))
        if i % 4 == 2:
            zone = np.maximum(0.1, 0.85-zone*0.94)
        elif i % 5 == 1:
            zone *= 0.56
        for j in range(rng.integers(1, 5)):
            g = rng.uniform(0.17, 0.93)
            spread = rng.uniform(1.0, 4.7)/(end-start)
            zone += rng.choice([-0.37, 0.42])*np.exp(-((q-g)/spread)**2)
        zone[:rng.integers(2, 6)] *= 0.20
        if rng.random() < 0.72:
            zone[-rng.integers(1, 5):] = rng.uniform(0.77, 1.0)
        v[start:end] = zone
    return v


# RG store two sequences of growth ages with different rates. BA are
# bundles of parallel fibres and irregular striations along their length.
w, h = 1024, 128
sheaf = field(w, h, 99, 2.8, 1.87)
hair = field(w, h, 285, 6.5, 1.35)
export("ribbon", laminae(w, 16) + 0.033*sheaf, laminae(w, 9) + 0.044*hair,
       0.5 + 0.172*sheaf + 0.078*hair, 0.5 + 0.17*hair + 0.066*field(w, h, 22, 6, 2.0))

# RG distort the growth front. B resolves pores in the rough crust.
# A gives a connected network of old contraction cracks with missing lengths.
n = 768
u, v = (field(n, n, 3.2, 3.2, 2.35) for _ in range(2))
s, t = (field(n, n, 17, 17, 1.94) for _ in range(2))
dust = field(n, n, 128, 128, 1.35)
sand = field(n, n, 69, 69, 1.79)
y, x = np.indices((n, n))
k = 7
px = k*x/n + 0.17*u + 0.065*s + 0.012*dust
py = k*y/n + 0.17*v + 0.066*t + 0.013*sand
near, far = np.full((2, n, n), 100.)
for i in range(k):
    for j in range(k):
        a = (px - i - rng.random() + k/2) % k - k/2
        b = (py - j - rng.random() + k/2) % k - k/2
        d = np.sqrt(a*a+b*b)
        far = np.minimum(far, np.maximum(near, d))
        near = np.minimum(near, d)
width = (0.63 + 0.27*s + 0.10*sand).clip(0.11, 1)
fissure = np.exp(-((far-near)/(0.032*width))**2)
pores = np.maximum(0, 0.6*sand + 0.93*dust - 1.22)
export("rind", 0.5+0.168*u+0.027*s, 0.5+0.169*v+0.026*t,
       0.59+0.107*s+0.094*sand+0.066*dust-0.31*pores, 0.025+0.975*fissure*width)
