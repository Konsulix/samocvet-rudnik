"""Paint the night in layers: the map's nebula, lights in
the valley, and branches heavy with snow outside the opposite glazing.
The two landscape layers are sampled in different directions in the game.
"""
from pathlib import Path
import math
import shutil
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ASSETS = Path(__file__).resolve().parents[3] / "godot/assets"
MAP = ASSETS / "ui/sky"
OUT = ASSETS / "cabinet3d"
OUT.mkdir(exist_ok=True)
F = np.float32
rng = np.random.default_rng(59137)

def nebula():
    # Rectilinear strip in longitude and elevation. The Milky Way passes
    # the end of the glass roof. Keep the fine, differently coloured stars
    # out of the material noise and let their halos share the same sample.
    w, h = 2048,1536
    y,x = np.mgrid[:h,:w].astype(F)
    gas = np.asarray(Image.open(MAP/"night.png").convert("RGB"), F)/255.
    u = 2376+(x-w*.5)*.81 - (y-768)*.19
    v = 169+y*.64
    parts = np.stack([nd.map_coordinates(ch,[v,u],order=1,mode="wrap") for ch in gas.transpose(2,0,1)],-1)
    strength = parts.mean(2)
    haze = np.exp(-((y/h-.845)*5.82)**2)
    light = np.maximum(0,strength-.183-.069*haze)
    sky = (np.array((3,8,21),F)+haze[:,:,None]*np.array((10,26,48),F)
           + light[:,:,None]**1.58*np.array((149,231,345),F)
           + (parts-strength[:,:,None])*np.array((42,67,84),F))
    sky += (rng.standard_normal((h,w,1),dtype=F)*(.94+light[:,:,None]*5.))
    # A stellar population with many pinpoints for every bright star.
    for count,b,a in [(26000,.42,92),(2450,.65,162),(390,.91,320),(67,1.26,510)]:
        stars = np.zeros_like(sky)
        sy = rng.integers(2,h-2,count)
        sx = rng.integers(2,w-2,count)
        warm = rng.uniform(0.,1.,count).astype(F)**4
        rgb = np.stack((.69+.41*warm,.826+.026*warm,1.-.41*warm),-1)
        value = rng.uniform(.26,1.,count) * (.66+light[sy,sx]*1.6)
        value *= np.clip((.831-sy/h)*8, .0,1.)
        stars[sy,sx] = rgb * (a*value*math.tau*b*b)[:,None]
        sky += nd.gaussian_filter(stars, (b,b,0))
        if a>100:
            sky += nd.gaussian_filter(stars, (b*3.2,b*3.2,0))*.78
            sky += nd.gaussian_filter(stars, (b*7.,b*7.,0))*.86
    Image.fromarray(np.uint8(np.clip(sky,0,255))).save(OUT / "sidereal.png")


if __name__ == "__main__":
    nebula()
    # Original unlit panoramas with alpha. Both windows see the same sky
    # at infinity. Do not flatten the sky onto the closer landscape.
    source = Path(__file__).resolve().parent / "source"
    shutil.copyfile(source / "spruces.png", OUT / "pines.png")
    shutil.copyfile(source / "pass.png", OUT / "valley.png")
