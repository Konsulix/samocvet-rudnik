"""Cross sections of gold fibres for barite. No lighting or hue is baked.

Each half of the 1024 square is one variant. Each barb is a separate
tapered strip. The renderer solves the two moving vanes in crystal
coordinates before consulting this map for submillimetre detail.

R coverage, G thickness variation, B transverse normal, A elevation.
All but R are premultiplied for minification at game-card scale.
"""
from pathlib import Path
import numpy as np
from PIL import Image

N, W = 1024, 512
OUT = Path(__file__).resolve().parents[3] / "godot/assets/astra"
rng = np.random.default_rng(7440991)
clip = lambda a: np.clip(a, 0, 1)


def filaments(variant):
    field = np.zeros((N, W, 4), dtype=np.float64)
    for side in (-1, 1):
        # The leading edge is shorter and less ragged than the train.
        n = (155, 184)[variant]
        frets = (7, 12)[variant] if side < 0 else (3, 5)[variant]
        gaps = rng.uniform([0.06, 0.15, 0.006], [0.87, 0.76, 0.032], (frets, 3))
        noise = rng.normal(0.0, 1.0, 31)
        for i in range(-19, n):
            tuft = i < 0
            k = i/(n-1)
            y0 = (0.157+0.84*k + rng.normal(0.0, 0.00042))
            width = (0.563, 0.476)[variant] if side < 0 else (0.370, 0.455)[variant]
            if tuft:
                y0 = rng.uniform(0.103, 0.191)
                length = width*rng.uniform(0.18, 0.74)
                rise = rng.uniform(-0.02, 0.22)
                curl = rng.uniform(-0.039, 0.019)
            else:
                sweep = k**(0.64 if side < 0 else 0.76)
                radius = np.sin(np.pi*sweep)**(0.60+0.20*variant)
                coarse = float(np.interp(k, np.linspace(0.0, 1.0, len(noise)), noise))
                deform = (0.085-0.058*k)*coarse
                length = width*(radius+0.29*(1.0-k)**14)*(1.0+deform+rng.normal(0,0.017))
                rise = min(0.184+0.032*variant, (1-y0)*0.84)
                rise *= (0.81+0.19*np.sin(k*np.pi))*(1.0+0.061*coarse)
                curl = -0.035-0.012*coarse
            span = min(int(length*W/1.30), W//2-2)
            if span < 1:
                continue
            t = np.linspace(0, 1, span+1)
            y = y0+rise*t+curl*np.sin(np.pi*t)
            if not tuft:
                # A notch follows the barb toward its root. Only a
                # handful reach all the way through the vane.
                for cut, depth, amount in gaps:
                    r = k-cut
                    if abs(r) < 0.115:
                        y += np.sign(r)*amount*np.exp(-abs(r)*36.0)*clip((t-depth)/(1-depth))**1.3
            else:
                y += rng.uniform(0.004,0.032)*np.sin(t*7.0+rng.random())*t
            radius = np.maximum(0.38, (1-0.9*t**6)*(1-0.24*t)*rng.uniform(2.06,3.8))
            if tuft:
                radius *= rng.uniform(0.23,0.65)
            y *= N
            dy = np.gradient(y)
            tangent = np.arctan(dy*0.91)
            # Measure the filter perpendicular to a barb. At the outer
            # edge its centre can move many rows per texel, and an
            # axis-aligned footprint would leave a dotted edge on zoom.
            stretch = np.hypot(dy, 1)
            r = np.maximum(radius/stretch, 0.43 if tuft else 0.57)
            pad = int(np.ceil(np.max((r+0.52)*stretch)))
            v = np.floor(y).astype(int)[None, :]+np.arange(-pad, pad+1)[:, None]
            distance = (v+0.5-y)/stretch
            slope = distance/r
            a = clip(r+0.5-abs(distance))*clip(1.0-(t-0.965)*21)
            x = np.broadcast_to(W//2+side*np.arange(span+1), v.shape)
            tone = rng.uniform(0.39,0.94)*(0.91+0.09*np.cos(5.1*t+i*0.17))
            valid = (v >= 0) & (v < N) & (a > 0)
            dst = (v[valid], x[valid])
            vtx = np.stack((a, tone*a, clip(0.5+0.50*slope)*a, (0.5+tangent/np.pi)*a), axis=-1)[valid]
            field[dst] = vtx + field[dst]*(1-vtx[:, :1])
    return field


if __name__ == "__main__":
    data = np.concatenate([filaments(0), filaments(1)], axis=1)
    Image.fromarray(np.rint(clip(data)*255).astype(np.uint8)).save(OUT / "barite_vanes.png")
    print("Baked", data.shape, np.round(data.mean(axis=(0, 1)), 4))
