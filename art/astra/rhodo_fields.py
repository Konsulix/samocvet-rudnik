"""Bake periodic material data for rhodochrosite, no input images.

The output has linear scalar channels. Skin stores a two-component slope
and etch coverage. Mist holds pigment, veil density and little faceted
reflectors for the cleavage planes. A different patch is used on each face.
"""
from pathlib import Path
import numpy as np
from PIL import Image

out = Path(__file__).resolve().parents[2] / "godot/assets/astra"
rng = np.random.default_rng(34913401)
N = 1024
y, x = np.indices((N, N), dtype=np.float32) / N


def noise(a, b=None, u=x, v=y):
    b = b or a
    cell = rng.standard_normal((b, a), dtype=np.float32)
    xx, yy = (u % 1) * a, (v % 1) * b
    i, j = xx.astype(int) % a, yy.astype(int) % b
    f, g = xx % 1, yy % 1
    f, g = f*f*(3-2*f), g*g*(3-2*g)
    return ((1-g)*((1-f)*cell[j,i]+f*cell[j,(i+1)%a])
            + g*((1-f)*cell[(j+1)%b,i]+f*cell[(j+1)%b,(i+1)%a]))


def field(freq, octaves, gain=.63, u=x, v=y):
    return sum(noise(freq << i, u=u, v=v) * gain**i for i in range(octaves))


def packed(name, *channels):
    data = np.rint(np.clip(np.stack(channels,-1)*255,0,255)).astype(np.uint8)
    Image.fromarray(data).save(out / ("rhodo_"+name+".png"))


def terraces():
    # Superpose the slopes of flat rhombic islands. The long steps
    # almost coincide along the same two crystallographic directions.
    deep = field(4,7)
    rough = field(17,6)
    height = .6*deep + .17*rough + .14*noise(17,207)
    wear = np.clip(.25+.27*deep+.22*rough,0,1)
    ux = x + .0013*field(12,6)
    uy = y + .0013*field(12,6)
    for count, reach, weight in [(12, .17, .7), (185,.046,.53), (3400,.010,.24)]:
        for i in range(count):
            r = reach*rng.uniform(.25,1)
            t = rng.uniform(-.25,.25)
            k = rng.uniform(.32,.96)
            a,b = rng.integers(0,N,2)
            w = int(N*1.65*r)+7
            iy,ix = np.ix_((a+np.arange(-w,w))%N,(b+np.arange(-w,w))%N)
            u = (ux[iy,ix]-b/N+.5)%1-.5
            v = (uy[iy,ix]-a/N+.5)%1-.5
            d = np.maximum(abs(u+.24*v),abs(v+t*u)/k)
            level = np.clip(.5+(r-d)*N*.75,0,1)
            height[iy,ix] += level*weight*rng.choice([-1,1])*rng.uniform(.4,1.3)
            if count > 100:
                wear[iy,ix] += level * rng.uniform(.09,.56)
            if count < 1000:
                height[iy,ix] += np.clip(.5+(r*.93-d)*N*.6,0,1)*weight*.55
    # Axis slopes with a flat midpoint at 128/255.
    def slope(axis):
        return 128/255 + .62*(np.roll(height,-1,axis)-np.roll(height,1,axis))
    packed("skin",slope(1),slope(0),.7*wear)


def inclusions():
    low = field(4,7,.66)
    u = x + .038*field(4,7,.58)
    v = y + .023*field(5,7,.61)
    clouds = field(6,7,.72,u,v)
    ripples = field(13,6,.68,u,v)
    fibre = noise(21,190,u,v) + .47*noise(60,490,u,v)
    veil = .49+.22*clouds+.14*ripples+.13*fibre
    cleavage = np.zeros_like(y)
    for i in range(430):
        a,b = rng.integers(0,N,2)
        r = rng.integers(4,102)
        iy,ix = np.ix_((a+np.arange(-r,r))%N,(b+np.arange(-r,r))%N)
        line = rng.normal(0,.35)
        du = ((x[iy,ix]-x[a,b]+.5)%1-.5)*N
        dv = ((y[iy,ix]-y[a,b]+.5)%1-.5)*N - du*line
        side = np.clip(1 - abs(du)/r,0,1)
        trace = dv + .027*r*ripples[iy,ix]
        sharp = np.maximum(0,1-abs(trace)*.63)
        skirt = np.maximum(0,1-abs(trace-.04*r)*.107)
        chips = sharp + skirt*(.46+.33*fibre[iy,ix])
        cleavage[iy,ix] += np.maximum(0, chips*(side**.45)) * rng.uniform(.3,1)
    glints = np.clip(noise(505)-1.0,0,1)*np.clip(veil-.26,0,1)
    packed("mist",.5+.15*low+.114*clouds,veil,cleavage+glints)


if __name__ == "__main__":
    terraces()
    inclusions()
