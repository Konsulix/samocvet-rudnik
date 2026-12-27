"""Bake coverage of healed fissures and strings of minute inclusions.
Single-channel periodic material field. Light and depth come from the ray.
"""
from pathlib import Path
from math import cos, sin, pi
from random import Random
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[3] / "godot/assets/astra"
N, SS, MARGIN = 1024, 3, 560
rng = Random(52311786)
f = rng.uniform
canvas = Image.new("L", ((N+2*MARGIN)*SS,)*2)
pen = ImageDraw.Draw(canvas)


def line(a, b, coverage, width):
    pts = [(round((v.real+MARGIN)*SS), round((v.imag+MARGIN)*SS)) for v in (a,b)]
    pen.line(pts, fill=round(255*coverage), width=max(1, round(width*SS)))


def seam(start, tangent, length, strength, fork=True):
    # A healed joint is dashed on two scales. Its inclusions prefer
    # either flank of the break, with only a few outlying grains.
    side = rng.choice([-1j, 1j])*tangent
    p = start
    s = 0
    while s < length:
        piece = min(f(6, 48),length-s)
        q = p+piece*(tangent+side*rng.triangular(-0.25, 0.19, 0))
        w = rng.triangular(0.13, 1.7, 0.29)
        if rng.random() < 0.81:
            line(p,q,strength*f(0.27,0.96),w)
        if rng.random() < 0.44:
            step = f(0.81,6)*side
            line(p+step,q+step*0.88,strength*f(0.18,0.63),0.72)
        if fork and rng.random()<0.27:
            split = f(0.28,1.10)
            seam(p,tangent*cos(split)+side*sin(split),f(16,87),strength*f(0.36,0.89),False)
        spread = f(1.05,16.0)
        for _ in range(round(piece*f(0.27,1.12))):
            a = p+(q-p)*rng.random()+side*rng.gauss(0,spread)
            grain = rng.random()**3
            b = a+tangent*(f(0.3,1.7)+grain*3.4)
            line(a,b,f(0.36,1.0)*strength,f(0.54,1.51)+grain*0.58)
        p = q
        if rng.random()<0.24:
            p += side*f(-6,13)
        s += piece


def bake():
    for _ in range(42):
        p = complex(f(0,N),f(0,N))
        angle = rng.choice([0,pi*0.48,pi*0.81,pi*1.17])+f(-0.156,0.139)
        t = complex(cos(angle),sin(angle))
        size = f(59,312)
        for i in range(rng.randint(1,4)):
            delta = 0 if i==0 else f(-0.18,0.18)
            direction = t*complex(cos(delta),sin(delta))
            start = p if i==0 else p+t*complex(f(-34,34),f(-47,47))
            length = size if i==0 else size*f(0.22,0.76)
            seam(start,direction,length,f(0.37,1.0))
    small = canvas.resize((N+2*MARGIN,)*2,Image.Resampling.LANCZOS)
    coords = (np.arange(small.width)-MARGIN)%N
    film = np.zeros((N,N), np.uint8)
    np.maximum.at(film,(coords[:,None],coords[None,:]),np.asarray(small))
    Image.fromarray(film).save(OUT / "barite_seams.png")
    print("Coverage", film.mean()/255.0, "Peak",film.max())


if __name__=="__main__":
    bake()
