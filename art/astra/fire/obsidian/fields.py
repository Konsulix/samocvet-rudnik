"""Bake periodic material data for volcanic glass. Requires numpy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[4] / "godot/assets/astra"
N = 1024
rng = np.random.default_rng(1167084)
freq = np.fft.fftfreq(N) * N
f2 = np.square(freq)[:, None] + np.square(freq[:N//2+1])[None, :]


def field(base, decay, high):
    octaves = np.fft.rfft2(rng.standard_normal((N, N)))
    octaves *= (base**2 + f2)**(-0.5 * decay) * np.exp(-f2/high**2)
    a = np.fft.irfft2(octaves)
    return (a - a.mean()) / a.std()


def sample(a, x, y):
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    tx, ty = x - ix, y - iy
    return ((1 - ty) * ((1 - tx)*a[iy % N, ix % N] + tx*a[iy % N, (ix+1) % N])
            + ty * ((1 - tx)*a[(iy+1) % N, ix % N] + tx*a[(iy+1) % N, (ix+1) % N]))


def save(name, *channels):
    data = np.clip(np.round(255 * np.stack(channels, axis=2)), 0, 255)
    Image.fromarray(data.astype('uint8')).save(OUT / (name + ".png"))


def glass():
    y, x = np.indices((N, N))
    slow = field(3, 2.15, 58)
    waves = field(4.5, 1.65, 53)
    flow = sample(field(5, 1.5, 182), x + 47*slow, y + 29*waves)
    grain = field(48, 1.12, 405)
    dust = rng.standard_normal((N,N))
    satin = field(16, 1.43, 268)
    pits = np.zeros_like(grain)
    # A broken rim around a pit catches the light on only one side.
    for _ in range(7400):
        px, py = rng.integers(0,N,size=2)
        r = 0.43 + 3.8*rng.random()**9
        if r > 1.45 and slow[py,px] < 0.3:
            continue
        a = rng.uniform(-np.pi,np.pi)
        extent = int(3*r+1)
        v, u = np.mgrid[-extent:extent+1,-extent:extent+1]/r
        p = u*np.cos(a)+v*np.sin(a)
        q = (v*np.cos(a)-u*np.sin(a))*rng.uniform(1,2.4)
        d = np.sqrt(p*p+q*q)
        ridge = np.exp(-5*(d-1)**2)
        pits[(py+np.round(v*r)).astype(int)%N,(px+np.round(u*r)).astype(int)%N] += (
            ridge * (0.32 + q*0.52) - np.exp(-2*d*d))
    save("obsidian_melt", 0.5+0.192*slow+0.053*waves,
         0.5+0.14*flow+0.055*satin, 0.5+0.154*satin+0.08*grain,
         0.5+0.044*grain+0.041*dust+0.58*pits)


if __name__ == "__main__":
    glass()
