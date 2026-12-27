"""Derive periodic slope, density and healing fields for peridot.

Run this script with Python + NumPy + Pillow from any directory. The four
linear channels form material data. There is no colour or lighting baked in.
"""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 1024
OUT = Path(__file__).resolve().parents[2] / "godot/assets/astra"
rng = np.random.default_rng(85513)
y, x = np.indices((SIZE, SIZE), dtype=np.float32) / SIZE


def noise(nx, ny=None, u=x, v=y):
    ny = ny or nx
    a = rng.standard_normal((ny, nx), dtype=np.float32)
    xx, yy = (u % 1) * nx, (v % 1) * ny
    i, j = np.floor(xx).astype(np.int32) % nx, np.floor(yy).astype(np.int32) % ny
    h, k = (i+1) % nx, (j+1) % ny
    p, q = (xx % 1).astype(np.float32), (yy % 1).astype(np.float32)
    p, q = p*p*(3-2*p), q*q*(3-2*q)
    return ((1-p)*a[j, i] + p*a[j, h])*(1-q) + ((1-p)*a[k, i] + p*a[k, h])*q


def unit(a):
    return (a-a.mean()) / a.std()


def sat(a):
    return a.clip(0, 1)


def pack(filename, *channels):
    values = np.stack(channels, axis=-1)
    print(filename, 'avg/std', values.mean(axis=(0, 1)), values.std(axis=(0, 1)))
    Image.fromarray(np.round(255*sat(values)).astype('uint8')).save(OUT / filename)


def pits():
    # Orthorhombic etch figures: broken terraces and nested, clipped
    # rhombs. The slopes of the little terraces reflect the same banks.
    field = np.zeros_like(x)
    for count, scale in ((83, 47), (490, 17), (4100, 5)):
        for _ in range(count):
            r = rng.uniform(.26, 1)*scale
            i, j = rng.integers(0, SIZE, 2)
            line = np.arange(-int(r)-1, int(r)+2)
            px, py = line[None, :] / r, line[:, None] / (r * rng.uniform(.35, .97))
            d = np.maximum(np.maximum(abs(px), abs(py)),
                           (abs(px)+abs(py)) * rng.uniform(.61, .87))
            mask = sat((1-d)*13)*(.53+.47*sat((.67-d)*19)) * rng.uniform(.18, .99)
            sub = np.ix_((j+line) % SIZE, (i+line) % SIZE)
            field[sub] = np.maximum(field[sub], mask)
    return field


def growth():
    slow = unit(noise(5) + .57*noise(13) + .22*noise(32) + .14*noise(70))
    d = unit(noise(6, 13, x+.036*slow, y) + .8*noise(15, 23) + .4*noise(70, 37)
             + .26*noise(141, 98) + .16*noise(408, 164))
    friable = sat(.26+.27*d+.19*slow)
    scars = pits()
    fabric = (noise(41, 12) + .46*noise(94, 44) + .23*noise(170) + .082*noise(425))
    h = .46*fabric - (1.1 + 2.45*friable)*scars + .35*noise(132, 4)
    h += .18*noise(292, 12) + .024*noise(810)
    dx = unit(np.roll(h, -1, 1)-np.roll(h, 1, 1))
    dy = unit(np.roll(h, -1, 0)-np.roll(h, 1, 0))
    # A sampled plane of healed fissures. Sparse, clustered droplets follow
    # the edge of a boundary warped at several independent length scales.
    wet = unit(noise(7, 11) + .45*noise(18, 30) + .23*noise(42, 69)
               + .14*noise(136, 168) + .074*noise(324, 501))
    pore = noise(356, 447) + .47*noise(531, 871)
    lip = np.exp(-np.abs(wet-.56)*10)
    drops = sat(pore*1.14-.54) * sat(wet+.25)
    marks = sat(drops*.94 + lip*(.28+sat(pore)*.69) + .093*sat(wet-.25))
    pack("olivine_growth.png", .5+.129*dx, .5+.129*dy,
         .46+.137*slow+.11*d-.14*scars, marks)


if __name__ == "__main__":
    growth()
