"""Gilding for the blue roof boards. One greyscale mask for seven bays.
Distances in the plane of the wood are in metres. Only the gold lives in
this texture: grain, worn edges, gaps and changing highlights remain 3D.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[3] / "godot/assets/cabinet3d"
W = 4.4*math.sin(math.pi/8)
H = math.hypot((4.4-.42)*math.cos(math.pi/8),2.15)*.5
SIDE = 1536
S = 5

# Individual star paths, from eaves to collar. Each coordinate gives
# distance across a half-bay and distance up the slope in tenths.
PATHS = [
    [(3,1),(3.8,2.4),(7,3.8),(5.4,6.1),(2.2,6.8),(4.5,8.4)],
    [(6,1.5),(7.7,3.2),(4.1,4.7),(1.6,4.1),(4.1,4.7),(3.6,7.6),(6.1,8.7)],
    [(6.6,1.3),(2.4,2.2),(3.5,4.4),(7.1,4.7),(6.6,1.3),(7.1,4.7),(5.8,6.2),(2.7,7.6)],
    [(4,1.2),(2.8,3.2),(6.8,4.2),(3.5,5.9),(5.7,8.3)],
    [(7.3,1.2),(5.8,3.1),(1.8,3.8),(3.4,5.4),(7.4,6.7),(5.1,8.7)],
    [(2,1.8),(6.7,2.8),(5.2,5.7),(2.4,5.1),(2,1.8),(2.4,5.1),(4.4,6.8),(2.8,8.3)],
    [(3,1.1),(5.8,2.1),(5.6,4.4),(2.8,6.2),(5.6,4.4),(7.7,6.1),(4.3,8.6)],
    [(2.6,2.5),(6,3.2),(4.2,5.7),(3.3,8.4),(7.5,7.1),(4.2,5.7)],
    [(3.1,1.1),(6.2,2.5),(7.4,4.1),(3.2,5.3),(4.7,7.4),(6.8,8.5)],
    [(6.4,1.4),(2.3,2.4),(4.1,4.8),(7.3,5.8),(3.2,7.2),(4.1,4.8)],
    [(3.1,1.8),(6.9,3.6),(5.2,4.9),(3.3,6.1),(5.8,8.7),(7.8,6.4),(5.2,4.9)],
    [(7.2,1.6),(4.8,2.6),(3.3,5.6),(7.2,5.2),(3.3,5.6),(2.5,7.1),(5.7,8.4)],
    [(5.9,1.1),(3.2,3.5),(6.5,4.7),(3.8,7.0),(6.7,8.03)],
    [(2.2,1.4),(5.9,2.5),(4.3,4.2),(7.6,5.7),(4.3,4.2),(2.8,6.5),(4.1,8.1)],
]


def bay(number):
    rng = random.Random(1741+number)
    w, h = S*SIDE//2, S*SIDE//4
    mask = Image.new("L",(w,h))
    pen = ImageDraw.Draw(mask)

    def xy(x,y):
        return round((.5+.5*x/W)*w),round((1-y/H)*h)

    def stroke(points, value, width=.004):
        pen.line([xy(x,y) for x,y in points],value,width=max(1,round(width*.5*w/W)))

    def polar(x,y,r,a):
        return x+r*math.cos(a),y+r*math.sin(a)

    def disk(x,y,r,value):
        pen.ellipse([xy(x-r,y+r),xy(x+r,y-r)],fill=value)

    def star(x,y,r,ink,primary=False):
        if r < .009:
            disk(x,y,r*.54,ink)
            return
        rays = 8 if primary else 4
        for i in range(rays):
            a = math.tau*i/rays
            d = r*(1. if i%2 == 0 else .645)
            p = xy(*polar(x,y,d,a))
            c = xy(x,y)
            for s in (-1,1):
                q = xy(*polar(x,y,r*.142,a+s*math.pi/2))
                pen.polygon([c,p,q],ink if s > 0 else round(ink*.62))
        disk(x,y,r*.11,ink)
        if primary:
            # Fine compass marks continue the four long spokes.
            for i in range(4):
                a = math.pi*.5*i
                disk(*polar(x,y,r*1.14,a),r*.035,ink)
                a += math.pi*.25
                pts = [polar(x,y,r*.722,a+t*.023) for t in range(-23,24)]
                stroke(pts,round(ink*.54),.0032)
            disk(x,y,r*.069,26)
            disk(x,y,r*.039,236)

    # A quiet dusting of gold, with a denser belt half-hidden in the timber.
    for i in range(216):
        t = rng.uniform(.048,.962)
        x = rng.uniform(-1,1)*(W*(1-.452*t)-.137)
        if abs(x) < .092:
            continue
        r = .0032+.0099*rng.random()**3
        star(x,H*t,r,rng.randint(63,185))
    for j,s in enumerate((-1,1)):
        pts = PATHS[2*number+j]
        def point(u,v):
            y = H*v*.1
            half = W*(1.-.452*y/H)
            return s*(.118+.1*u*(half-.24)),y
        path = [point(*p) for p in pts]
        centre = 3 if number in (2,4,6) and j == 0 else 2
        prime = path[centre]
        # Interrupted setting-out circles around the principal star.
        if (number+j)%2 == 0:
            radius = .199+.019*(number%3)
            for n in range(24):
                a = math.tau*n/24
                inner = radius-(.024 if n%3 == 0 else .009)
                stroke([polar(*prime,inner,a),polar(*prime,radius,a)],113,.0037)
                if n%6 not in (0,5):
                    stroke([polar(*prime,radius,a+.01*k) for k in range(26)],67,.0029)
        for a,b in dict.fromkeys(zip(path,path[1:])):
            dx,dy = b[0]-a[0], b[1]-a[1]
            d = math.hypot(dx,dy)
            def along(t):
                return a[0]+t*dx/d, a[1]+t*dy/d
            start = .046 if a == prime else .023
            stop = d-(.046 if b == prime else .023)
            stroke([along(start),along(stop)],rng.randint(91,138),.0047)
            if d > .43:
                for t in (-.014,.014):
                    disk(*along(d*.5+t),.0047,181)
        for i,p in enumerate(dict.fromkeys(path)):
            main = p == prime
            size = (.091 if (number+j)%2 == 0 else .071) if main else rng.uniform(.021,.044)
            star(*p,size,241 if main else rng.randint(157,212),main)
    return mask.resize((SIDE//2,SIDE//4), Image.Resampling.LANCZOS)


def chart():
    out = Image.new("L",(SIDE,SIDE))
    for n in range(7):
        out.paste(bay(n),((n%2)*SIDE//2,(n//2)*SIDE//4))
    return out


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    chart().save(OUT / "charts.png")
