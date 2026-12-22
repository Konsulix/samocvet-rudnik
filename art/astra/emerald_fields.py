"""Bake four periodic scalar fields for the beryl material, using only NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image

N = 768
random = np.random.default_rng(74611)
y, x = np.mgrid[:N, :N]
what = Path(__file__).resolve().parents[2] / "godot/assets/astra/emerald_garden.png"


def noise(nx, ny=None):
    """Band-limited, tileable noise. Wavelengths are in texels."""
    fx = np.fft.rfftfreq(N)[None, :] * nx
    fy = np.fft.fftfreq(N)[:, None] * (ny or nx)
    spectrum = np.fft.rfft2(random.standard_normal((N, N)))
    field = np.fft.irfft2(spectrum * np.exp(-2.2 * (fx**2 + fy**2)))
    return (field - field.mean()) / field.std()


def sat(v):
    return np.clip(v, 0.0, 1.0)


def patches(surface, count, long, flat, style):
    # Offset clipped hexagons are stepped growth pits. Much smaller
    # ellipses mark specks and sealed gas on the broken inner sheets.
    for _ in range(count):
        radius = random.uniform(*long)
        ratio = random.uniform(*flat)
        angle = random.choice([0, np.pi / 3, -np.pi / 3]) + random.normal(0, .057)
        if style == "speck":
            angle = random.normal(.37, .25) + random.choice([0, 0, np.pi / 2])
        r = int(radius * 1.35) + 2
        v, u = np.mgrid[-r:r+1, -r:r+1]
        a = (u*np.cos(angle) - v*np.sin(angle))/radius
        b = (u*np.sin(angle) + v*np.cos(angle))/(radius*ratio)
        j = (v + random.integers(N)) % N
        i = (u + random.integers(N)) % N
        if style == "pit":
            dist = np.maximum(abs(b), abs(a)*.866 + abs(b)*.50) + .038*fine[j,i]
            terraces = sat((1-dist)*20) + sat((.81-dist)*26)*.55 + sat((.54-dist)*24)*.44
            surface[j,i] -= terraces * random.uniform(.45, 1.7)
        else:
            d = np.sqrt(a*a+b*b)
            dip = sat((1.11-d)*radius*.76) * random.uniform(.2, 1.0)
            surface[j,i] = np.maximum(surface[j,i], dip)


fine = noise(4)
stone = noise(238) + .65*noise(93) + .33*noise(41) + .23*noise(17) + .09*fine
tarnish = sat(.52 + .42*noise(84, 134) + .18*noise(22))
height = noise(68) * 1.85 + noise(14, 150)*.68
height += (noise(3, 70)*.32 + noise(9, 47)*.44 + fine*.15)*tarnish
patches(height, 680, (3, 23), (.31, 1.0), "pit")
dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1))
dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0))

# A broken feather. Its fragmentary rim, granular edge and enclosed
# bubbles are sampled on several different planes inside each crystal.
fracture = noise(195) + .48*noise(61) + .19*noise(26) + .054*noise(9)
density = sat(.28 + .36*noise(161) + .22*noise(46) + .07*fine)
frost = np.exp(-np.abs(fracture)*3.2) * sat((.31+fine*.13+noise(10)*.22))
frost += .70*np.exp(-np.abs(fracture)*22)*sat(.67+.34*noise(29)+.24*fine)
frost += .39*np.exp(-np.abs(fracture+.135)*27)*sat(.41+.41*noise(74))
beads = np.zeros_like(frost)
patches(beads, 5800, (1.0, 5.5), (.21, .87), "speck")
patches(beads, 160, (4.0, 13.0), (.17, .50), "speck")
frost = frost*sat(.28+density) + beads*sat(.11+1.32*density)
data = np.stack((.5+.47*np.tanh(dx*.85), .5+.47*np.tanh(dy*.85),
                 sat(.49+.169*stone), .017+.96*sat(frost)), -1)
Image.fromarray(np.rint(data*255).astype(np.uint8)).save(what)
