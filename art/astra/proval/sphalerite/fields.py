"""Bake two seamless, linear data maps. Rebuild with NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

dest = Path(__file__).resolve().parents[4] / "godot/assets/astra"
rng = np.random.default_rng(411382)
n = 768
y, x = np.indices((n, n))


def sat(t):
    return np.clip(t, 0, 1)


def field(w, h=None):
    kx = np.fft.rfftfreq(n)[None, :] * w
    ky = np.fft.fftfreq(n)[:, None] * (h or w)
    spectrum = np.fft.rfft2(rng.standard_normal((n, n)))
    a = np.fft.irfft2(spectrum * np.exp(-2 * (kx*kx + ky*ky)))
    return (a - a.mean()) / a.std()


def sample(a, u, v):
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    s, t = u - i, v - j
    return ((1 - t)*((1 - s)*a[j % n, i % n] + s*a[j % n, (i+1) % n])
            + t*((1 - s)*a[(j+1) % n, i % n] + s*a[(j+1) % n, (i+1) % n]))


def pack(stem, *channels):
    data = np.stack(channels, axis=2)
    Image.fromarray(np.rint(sat(data) * 255).astype('uint8')).save(
        dest / f"sphalerite_{stem}.png")


def facets():
    # Long groups of growth striae, interrupted by offset triangular etch pits.
    sand = field(3)
    bloom = field(137) + .57*field(49) + .33*field(19) + .11*sand
    islands = sat(.52 + .42*field(160, 88) + .15*field(40))
    v = y + .67*field(174) + .24*field(37)
    ribbons = sample(field(280, 6) + .55*field(103, 3), x, v)
    relief = 2.67*field(105) + .81*field(41) + .27*field(12)
    relief += islands*(.46*ribbons + .099*field(20, 2)) + .044*sand
    corrosion = np.zeros_like(sand)
    for k in range(920):
        r = rng.uniform(2, 9) if k > 139 else rng.uniform(6, 33)
        i0, j0 = rng.integers(n, size=2)
        if islands[j0, i0] < rng.uniform(-.31, .75):
            continue
        rmax = int(r)+3
        b, a = np.mgrid[-rmax:rmax+1, -rmax:rmax+1]
        j, i = (j0+b) % n, (i0+a) % n
        u = a + b*rng.normal(0, .08)
        w = b*rng.choice([1, 1, 1, -1])*rng.uniform(.93, 1.77)
        side = np.maximum(w, .866*abs(u)-.50*w)
        trunc = np.maximum(-w, .866*abs(u)+.50*w)*rng.uniform(.49, .82)
        dist = np.maximum(side, trunc)*2 + .26*sand[j, i]
        pit = sat((r-dist)*.72) + .5*sat((r*.68-dist)*.78)
        pit += .65*sat((r*.46-dist)*.73)
        corrosion[j, i] = np.maximum(corrosion[j, i], pit*rng.uniform(.18, .54))
        relief[j, i] -= pit*rng.uniform(.55, 1.73)
    slopes = []
    for axis in (1, 0):
        slope = np.roll(relief, 1, axis) - np.roll(relief, -1, axis)
        slopes.append(.5 + .49*np.tanh(slope*1.12))
    pack("faces", *slopes, .49 + .19*bloom + .077*ribbons*islands,
         .035 + .53*corrosion + .35*islands + .13*sat(.28 + .36*ribbons))


def flux():
    # Broken, partly healed cleavages with trains of tiny negative crystals.
    smoke = field(198) + .6*field(80) + .28*field(35) + .14*field(13) + .047*field(4)
    fog = sample(smoke, x+12*field(160)+2*field(43), y+15*field(137)+2*field(31))
    fault = field(240, 145) + .39*field(93) + .11*field(32) + .032*field(9)
    crack = np.exp(-23*abs(fault)) + .36*np.exp(-30*abs(fault-.13))
    crack += .23*np.exp(-6*abs(fault+.095))
    sieve = sat(.56 + .4*field(118) + .31*field(18) + .15*field(4))
    mica = np.zeros_like(smoke)
    dots = np.zeros_like(smoke)
    for k in range(6400):
        i0, j0 = rng.integers(n, size=2)
        flake = k < 760
        r = rng.uniform(2, 14) if flake else rng.uniform(.68, 3.8)
        m = int(r)+2
        a, b = np.mgrid[-m:m+1, -m:m+1]
        j, i = (j0+a) % n, (i0+b) % n
        t = rng.normal(.43, .12) + rng.choice([0, 0, np.pi/3, -np.pi/3])
        u = b*np.cos(t) + a*np.sin(t)
        v = (a*np.cos(t) - b*np.sin(t))*rng.uniform(1, 3 if flake else 1.34)
        d = np.maximum(abs(u)+.46*abs(v), .57*abs(u)+abs(v))
        patch = sat(.5+r-d) * rng.uniform(.38, 1.0)
        if flake:
            mica[j, i] = np.maximum(mica[j, i], patch)
        else:
            dots[j, i] = np.maximum(dots[j, i], patch)
    veins = crack*sieve + mica*sat(.29 + .61*field(110) + .25*field(9))
    ore = .46 + .17*field(177) + .124*field(57) + .084*field(21) + .051*field(6)
    pack("flux", .48+.188*fog, veins, ore, .007+.983*dots)


if __name__ == "__main__":
    facets()
    flux()
