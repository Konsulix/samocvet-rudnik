"""Bake three scalar emission densities for the burning haüyne.
The intermediate raw file is consumed by hauyne_volume.gd.
"""
from pathlib import Path
import numpy as np

OUT = Path(__file__).with_name("hauyne_work")
W, H, D = 112, 144, 64
rng = np.random.default_rng(15268)
z, v, x = np.mgrid[:D, :H, :W].astype("f")
x = ((x + .5) / W - .5) * 1.24
y = ((v + .5) / H) * 1.22 - .093
z = ((z + .5) / D - .5) * 1.05


def value_noise(size):
    """Trilinear coherent scalar noise, stretched in the direction of convection."""
    t = rng.standard_normal((size + 2,) * 3, dtype="f")
    X, Y, Z = (x*.74+.5)*size, (y*.55+.21)*size, (z*.87+.5)*size
    i, j, k = X.astype("i"), Y.astype("i"), Z.astype("i")
    a, b, c = (X % 1, Y % 1, Z % 1)
    a, b, c = (s*s*(3-2*s) for s in (a, b, c))

    def layer(dx):
        g = t[k+dx, j, i]*(1-a) + t[k+dx, j, i+1]*a
        h = t[k+dx, j+1, i]*(1-a) + t[k+dx, j+1, i+1]*a
        return g*(1-b) + h*b

    return layer(0)*(1-c)+layer(1)*c


def turbulence(n):
    return sum(value_noise(n << j) * g for j, g in enumerate((.56, .28, .145, .073)))


def smooth(t):
    k = np.clip(t, 0, 1)
    return k*k*(3-2*k)


# An inner cone, the corrugated luminous reaction sheets and cooler mantle
# are kept separate so the optical path can attenuate each in the glass.
large = turbulence(6)
fine = turbulence(13)
X = x + (.038+.082*y)*large + fine*.031
Z = z + turbulence(7)*.069
Y = y + turbulence(8)*.047
mantle = np.zeros_like(y)
edge = np.zeros_like(y)
heart = np.zeros_like(y)


def tongue(x0, z0, bottom, top, width, gain, skew, sway, curl, tilt):
    h = ((Y-bottom)/(top-bottom)).clip(0, 1)
    # A flame is wider just past its base. The upper end thins and
    # detaches in the turbulent boundary layer.
    size = width * (np.sin(np.pi * h**.51).clip(0, 1)**.70 * (1-.52*h))
    size *= (1+.145*large+.125*fine)
    peak = x0+skew*h+sway*np.sin(2.62*np.pi*h+curl)*(h+.22)
    spine = z0+tilt*h+.055*np.sin(5.2*h+curl)
    radial = np.hypot(X-peak, (Z-spine)*1.13)
    r = radial/(size+.0001)
    luminosity = gain*smooth(h*12)*smooth((1-h)*10)
    sheet = np.exp(-((r-.91)/.155)**2)
    inner = .58*np.exp(-((r-.49)/.116)**2)
    ripples = (.79 + .58*fine + .29*np.sin(65*X + 42*Z + 3.1*large)).clip(.08, 1.8)**1.43
    edge[:] += luminosity * (sheet+inner)*ripples
    heart[:] += luminosity * np.exp(-4.8*r*r)*(1.59-h)*ripples
    mantle[:] += luminosity * np.exp(-(radial/(size+.061))**2)


tongue(-.03, .00, .01, 1.00, .163, 1.00, .051, .133, -.24, -.014)
tongue(-.14, -.03, .04, .69, .098, .95, -.158, .081, 1.77, .075)
tongue(.103, -.02, .014, .79, .085, .95, .198, -.086, 1.64, -.09)
tongue(.038, .074, .008, .61, .095, 1.06, -.037, .117, .12, -.18)
tongue(-.19, .00, .035, .48, .049, .79, -.155, .055, 2.91, .035)
tongue(.105, .078, .03, .47, .061, .76, .209, .072, .74, .037)

packed = np.stack((edge*.47, heart*.51, mantle*.36), axis=-1)
packed = np.rint(packed.clip(0, 1)*255).astype("uint8")
OUT.mkdir(exist_ok=True)
packed.tofile(OUT / "fire.rgb")
