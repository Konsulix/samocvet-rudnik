"""Numerical lookup tables for Starry sky. Run from anywhere with
    python fields.py <path/to/milkyway_2020_8k_gal.exr>
or pass --fetch to put the original 125 MB field in godot/build/starry-work.
Requires numpy, scipy, Pillow and OpenEXR. Only the baked textures ship.

Radiance data for the disk: NASA's Scientific Visualization Studio,
Ernie Wright (USRA), Deep Star Maps 2020, https://svs.gsfc.nasa.gov/4851/
Gaia DR2, Gaia team/ESA. Galactic coordinates, without the bright stars.
The nebula, stellar PSFs and turbulence are synthetic, in periodic domains.
"""
from pathlib import Path
import argparse
import hashlib
import urllib.request

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[3] / "godot"
OUTPUT = ROOT / "assets/astra/starry"
FIELD = "milkyway_2020_8k_gal.exr"
URL = "https://assets.science.nasa.gov/content/dam/science/cds/svs/a000000/a004800/a004851/" + FIELD
DIGEST = "d319113f35e45f7f66f2844f088639cc07cda74a5049299a6098d41e2ade3d28"


def sat(x):
    return np.clip(x, 0, 1)


def edge(a, b, x):
    u = sat((x - a) / (b - a))
    return u * u * (3 - 2 * u)


def save(name, *channels):
    data = np.stack(channels, axis=-1)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    file = OUTPUT / (name + ".png")
    Image.fromarray(np.rint(sat(data) * 255).astype("uint8")).save(file)
    print(file.name, data.shape, file.stat().st_size)


def galaxy(path):
    import OpenEXR

    if hashlib.sha256(path.read_bytes()).hexdigest() != DIGEST:
        raise ValueError(f"Expected {FIELD} from Deep Star Maps 2020")
    with OpenEXR.File(str(path)) as exr:
        flux = exr.channels()["RGB"].pixels[1280:2816, 2560:5632].astype("f")
    r, g, b = np.moveaxis(flux, -1, 0)
    y, x = np.mgrid[-768:768, -1536:1536].astype("f")
    # Estimate extinction from the observed colour excess. Keep compact
    # objects in their own channel so they can be integrated during a spin.
    light = g * .5 + r * .34 + b * .16
    disc = ndi.gaussian_filter(np.minimum(.24, light), .94)
    dust = ndi.gaussian_filter(r - b, 3.4) / (.009 + disc)
    bed = ndi.gaussian_filter(disc, 8)
    ridge = np.maximum(0., disc * 1.34 - .34 * bed)
    stop = edge(.004, .022, ridge)
    mask = edge(1533, 1340, abs(x)) * edge(760, 545, abs(y))
    # Blue branches and orange stellar bulge are separate coefficients.
    # This transfer curve keeps the rift dark after 2x/3x mobile filtering.
    cold = stop * (1. - np.exp(-14.6 * ridge))
    warm = (.32 + .68 * np.exp(-((x + 25) / 400)**2)) * edge(.013, .193, ridge)
    warm += .25 * cold * edge(.22, .72, dust)
    hot = sat(warm) ** .68
    cold = sat(cold * (1 - .63 * hot))
    grit = np.maximum(0., light - .83 * bed)
    points = 1 - np.exp(-grit * 23.)
    points *= (.42 + .58 * stop)
    def resample(data):
        return ndi.zoom(mask * data, 2 / 3, order=1)
    save("galactic", resample(cold), resample(hot), resample(points))


class Field:
    """Continuous on the torus, including the derivatives at the wrap."""
    def __init__(self, size, seed):
        self.rng = np.random.default_rng(seed)
        self.y, self.x = np.mgrid[:size, :size].astype("f") / size

    def cloud(self, freq, n, u=None, v=None, decay=.56, aspect=1):
        u = self.x if u is None else u
        v = self.y if v is None else v
        z = np.zeros_like(u)
        for k in range(n):
            nx = freq << k
            ny = int(nx * aspect)
            lattice = self.rng.standard_normal((ny, nx)).astype("f")
            z += decay**k * ndi.map_coordinates(lattice, [v * ny, u * nx], order=3,
                                                  mode="grid-wrap")
        return z / np.std(z)

    def vapour(self):
        # UV displacements by eddies of decreasing diameter. The bright
        # ionisation fronts and the extinction lanes are two different
        # slices of the volume. There is no common tiled frequency.
        u, v = self.x, self.y
        for freq, amount in [(3,.037), (7,.019), (18,.006), (51,.0017)]:
            dx = self.cloud(freq, 3, u, v)
            dy = self.cloud(freq, 3, u, v)
            u, v = u + amount * dx, v + amount * dy
        z = self.cloud(4, 7, u, v, .53)
        wisps = self.cloud(6, 6, v, u, .61, 2)
        fronts = z + .16 * wisps
        curl = 2*np.pi*(v - .135 * np.cos(2*np.pi*u) - .22)
        w = np.sin(curl) + .43 * fronts + .21 * np.cos(6*np.pi*u)
        cloud = np.exp(-1.64 * (w-.46)**2)
        filaments = np.exp(-13.0 * abs(w-.29)) + .61*np.exp(-25.0 * abs(w-.53))
        knots = self.cloud(3, 6, u, v)
        blue = cloud * (.47 + .22 * wisps + .13 * knots) + filaments * .53
        red = .48 * cloud * edge(-.7, 1.3, knots) + .41 * edge(-.27, 1.67, z)
        soot = sat(.42 - .23 * fronts + .24 * wisps + .31 * np.cos(curl*2))
        # Store square-root radiance, not sRGB. Light is integrated in
        # the material using two independent refracted ray samples.
        save("lagoon", np.sqrt(sat(blue)), np.sqrt(sat(red)), soot)

    def plasma(self):
        u = self.x + .028 * self.cloud(3, 4)
        v = self.y + .039 * self.cloud(4, 4)
        detailed = self.cloud(5, 6, u, v, .62)
        # Separate hot cell boundaries for tumbling fragments.
        from scipy.spatial import cKDTree
        seeds = self.rng.random((73, 2))
        d, _ = cKDTree(seeds, boxsize=1.).query(np.stack((u,v), -1), k=2)
        fissure = np.exp(-96 * (d[...,1] - d[...,0])) * edge(-1.2,.3,detailed)
        save("plasma", .49 + .19 * detailed, .46 + .2 * self.cloud(4, 6),
             fissure + .13 * np.maximum(.0, self.cloud(21, 4)))


def lanterns():
    """Unresolved binaries, bright blue giants, yellow and orange dwarfs.
    The wings of the point-spread function cross the atlas seam."""
    size = 1024
    rng = np.random.default_rng(74492)
    data = np.zeros((size, size, 3), "f")
    palette = np.array([[.39,.60,1.], [.66,.83,1.], [.85,.95,1.], [1.,.86,.55],
                        [1.,.51,.21], [.96,.58,.9], [.33,.86,1.]])
    for n, power, sigma in [(2700,.086,.76), (420,.37,1.), (94,1.08,1.32), (20,3.8,1.81)]:
        for i in range(n):
            cx, cy = rng.random(2) * size
            spread = rng.uniform(.72, 1.25) * sigma
            energy = rng.uniform(.28, 1.34) * power
            extent = int(spread * (26 if power>1 else 8))
            y, x = np.mgrid[-extent:extent+1,-extent:extent+1]
            j, k = (y + int(cy)) % size, (x + int(cx)) % size
            x, y = (x-cx%1)/spread, (y-cy%1)/spread
            dist = x*x + y*y
            col = palette[rng.choice(len(palette),p=[.27,.20,.14,.12,.13,.06,.08])]
            light = np.exp(-.5 * dist)
            if power > .1:
                light += .125 / (1 + dist*.22)
            if power > 1:
                light += .04 * np.exp(-.04 * dist)
                ang = .18 + .12 * rng.normal()
                ax = x * np.cos(ang) + y * np.sin(ang)
                ay = y * np.cos(ang) - x * np.sin(ang)
                light += .131 * (np.exp(-abs(ax)*2.6 - .19*abs(ay)) +
                                 np.exp(-abs(ay)*2.6 - .23*abs(ax)))
            taper = edge(.98, .51, dist * spread**2 / extent**2)
            data[j,k] += (taper * light * energy)[...,None] * col
    save("lanterns", *np.moveaxis((data * .24)**.48, -1, 0))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("exr", nargs="?", type=Path)
    cli.add_argument("--fetch", action="store_true")
    args = cli.parse_args()
    path = args.exr or ROOT / "build/starry-work" / FIELD
    if args.fetch and not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(URL, path)
    galaxy(path)
    Field(768, 216).vapour()
    Field(384, 177).plasma()
    lanterns()
