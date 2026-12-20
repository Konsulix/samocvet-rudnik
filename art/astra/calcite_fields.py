"""Rebuild two linear lookup tables for calcite with NumPy and fields.py.
One stores slopes of dissolution terraces and pit density. The other
stores three separate populations of branching oxide in the RGB planes.
"""
from pathlib import Path
import numpy as np
from fields import field, data_png


def terraces(n, rng):
    a, b = field(n, rng), field(n, rng)
    yy, xx = np.mgrid[:n, :n]
    warp = 1.16 * a(10) + .57 * b(44) + .34 * b(133)
    dust = np.clip(.44 + .24 * a(6) + .14 * a(29) + .09 * b(92), .01, 1)
    relief = .32 * a(4) + .21 * b(9) + .10 * a(34) + .037 * b(98)
    holes = np.zeros_like(relief)
    # Rhombic etch pits share cleavage directions. Cut their terraces
    # periodically across the tile edges at several different scales.
    for count, low, high in ((63, 22, 107), (614, 5, 28), (4400, 1, 6)):
        for _ in range(count):
            x0, y0 = rng.integers(n, size=2)
            width = rng.uniform(low, high)
            length = width * rng.uniform(.26, .93)
            size = int(1.54 * width) + 2
            y, x = np.mgrid[-size:size+1, -size:size+1]
            ind = ((y+y0) % n, (x+x0) % n)
            shift = rng.choice((-.236, .236, .52)) + .017 * rng.normal()
            u = (x + shift * y + warp[ind]) / width
            v = (y + .48 * warp[ind]) / length
            r = np.maximum(abs(u), abs(v - .13*u))
            fill = np.clip(1.0 - r, 0, 1)
            rings = rng.integers(2, 8)
            stair = (np.floor(fill*rings) + .15) / rings
            height = np.where(r < 1, .57*stair + .43*fill, 0)
            relief[ind] -= height * rng.uniform(.23, 1.37) * dust[ind]
            holes[ind] = np.maximum(holes[ind], height * dust[ind])
    # Thin, discontinuous parallel growth scars.
    mark = np.abs(np.sin((yy + .24*xx + 1.8*warp) * (np.pi*75/n)))
    relief += np.maximum(0, .48-mark)*np.clip(b(14)-.54, 0, 1)*.33
    relief += rng.normal(size=relief.shape) * (.005+.044*dust*dust)
    dx, dy = [np.roll(relief, 1, axis=i)-np.roll(relief, -1, axis=i) for i in (1, 0)]
    return np.dstack((.5+.49*np.tanh(5.3*dx), .5+.49*np.tanh(5.3*dy),
                      .71*holes+.21*dust+.32*np.hypot(dx, dy)))


def plume(n, rng, family):
    out = np.zeros((n, n))
    tilt = [-.07, .19, -.26][family]

    def twig(start, angle, reach, width, level):
        steps = rng.integers(8, 15) if level else rng.integers(3, 7)
        phase = rng.uniform(-.09, .09)
        side = rng.choice((-1, 1))
        for i in range(steps):
            t = i / steps
            d = reach * rng.uniform(.64, 1.3) / steps
            angle += phase + rng.normal(0, .138)
            end = start + d*np.array([np.sin(angle), -np.cos(angle)])
            r = max(.54, (1-.76*t)*width*rng.uniform(.78, 1.27))
            left, top = np.maximum(0, np.minimum(start, end)-r*2-2).astype(int)
            right, bottom = np.minimum(n, np.maximum(start, end)+r*2+2).astype(int)
            if right <= left or bottom <= top:
                return
            y, x = np.mgrid[top:bottom, left:right]
            u, v = end-start
            x, y = x-start[0], y-start[1]
            k = np.clip((x*u + y*v)/(d*d), 0, 1)
            distance = np.hypot(x-k*u, y-k*v)
            density = np.clip(.94+.59*r-distance*.85, 0, 1)
            density += .19*np.maximum(0.0, 1-distance/(r*2.7+.3))
            patch = out[top:bottom, left:right]
            np.maximum(patch, density*rng.uniform(.75, 1.0), out=patch)
            if level and i>0 and rng.random() < (.84 if level>=2 else .64):
                side *= -1 if rng.random()<.84 else 1
                branch = angle + side * rng.uniform(.41, 1.16)
                ratio = rng.uniform(.16, .51) * (1.21-.89*t)
                twig(end, branch, reach*ratio, width*rng.uniform(.41, .67), level-1)
            start = end

    for j in range(4+family):
        origin = np.array([n*(.5-tilt*.46+rng.uniform(-.08,.08)), n*.93])
        theta = tilt + (j-1.6-.5*family)*.25
        twig(origin, theta, n*(.76-.25*abs(theta)+rng.uniform(-.12,.11)), 5.3, 3)
    y, x = np.mgrid[:n, :n]/n
    edge = np.clip(np.minimum(np.minimum(x,1-x), np.minimum(y,1-y))*17.0,0,1)
    return out*edge


if __name__ == "__main__":
    folder = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    data_png(folder / "calcite_etch.png", terraces(1024, np.random.default_rng(433577)))
    data_png(folder / "calcite_oxide.png", np.dstack(
        [plume(512, np.random.default_rng(21937+i), i) for i in range(3)]))
