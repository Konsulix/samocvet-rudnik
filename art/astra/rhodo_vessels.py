"""Parametric extinction masks at the *interior* cleavage of a lamella.
R: curling venation. G: split barbs. B: manganese oxide plume.
All coordinates are relative to the crystal, root at v = 0.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image

N = 768
data = np.zeros((N, N, 3), dtype=np.float32)
rng = np.random.default_rng(180131)
unit = rng.uniform


def stroke(layer, a, b, radius, value):
    """Signed distance to a short segment with a one-texel soft fringe."""
    x0, y0 = a[0]*N, a[1]*N
    x1, y1 = b[0]*N, b[1]*N
    r = radius+1
    x = max(0, int(min(x0,x1)-r))
    y = max(0, int(min(y0,y1)-r))
    hi = min(N, int(max(x0,x1)+r+1))
    top = min(N, int(max(y0,y1)+r+1))
    if hi <= x or top <= y:
        return
    dx, dy = x1-x0, y1-y0
    v, u = np.ogrid[y:top, x:hi]
    t = np.clip(((u-x0)*dx + (v-y0)*dy)/max(1e-8, dx*dx+dy*dy),0.,1.)
    distance = np.hypot(u-x0-t*dx, v-y0-t*dy)
    dst = data[y:top, x:hi, layer]
    np.maximum(dst, np.clip(r-distance,0,1)*value, out=dst)


def course(layer, start, end, size, value, bend=0., noise=.007, steps=17):
    path = [np.array(start)]
    slope = np.array(end)-start
    orth = np.array([-slope[1],slope[0]])
    phase = unit(0,7)
    for i in range(1, steps+1):
        t = i/steps
        kink = math.sin(phase+t*10)*.018 + rng.normal(0,noise)
        at = start + t*slope + orth*math.sin(math.pi*t)*(bend+kink)
        stroke(layer, path[-1], at, max(0.,size*(1-t*.81)), value*unit(.82,1.08))
        path.append(at)
    return path


def petal():
    stem = course(0,[.48,.01],[.52,.958],2.65,.91,-.037,.003,32)
    for side in (-1,1):
        for j in range(3,29,3):
            start = stem[j+rng.integers(-1,2)]
            dx = .46*(1-start[1]**3.8)*unit(.73,1.01)
            dest = [.5+dx*side,min(.986,start[1]+unit(.16,.42))]
            branch = course(0,start,dest,1.67,.9,.16*side)
            for k in range(2,16,2):
                direct = branch[k]-branch[k-1]
                end = branch[k]+direct*unit(1.7,4.7)
                end[1] += unit(.03,.127)
                twigs = course(0,branch[k],end,.76,unit(.53,.87),unit(-.12,.12),.016,8)
                for m in (2,4,6):
                    end = twigs[m]+np.array([side*unit(.02,.076),unit(.01,.05)])
                    course(0,twigs[m],end,.41,unit(.31,.69),steps=4)


def plumage():
    for side in (-1,1):
        for i in range(87):
            h = i/93+unit(.004,.009)
            x = .5+side*(.014+.007*math.cos(10*h))
            dz = unit(.12,.22)*(1-.55*h)
            course(1,[x,h],[.51+side*unit(.38,.51),h+dz],unit(.6,1.8),
                   unit(.30,.87),.041*side,.003,16)
    course(1,[.5,0],[.5,.992],6.,.94,0.,.0009,29)


def tree(at, angle, reach, size, depth):
    count = 19 if depth >= 3 else 10
    for i in range(count):
        turn = angle+rng.normal(0,.27)
        advance = np.array([math.cos(turn),math.sin(turn)])*reach/count
        here = at+advance
        width = size*unit(.48,1.12)*(1-.63*i/count)
        stroke(2,at,here,width,unit(.84,1.18))
        if depth and (i%2==1 or (depth>1 and unit()<.47)):
            side = -1 if rng.integers(2) else 1
            if depth==4:
                side = -1 if i%2 else 1
            length = reach*unit(.23,.52)*(1-.54*i/count)
            direction = angle+side*unit(.54,1.39)
            tree(here,direction,length,size*.53,depth-1)
        at = here


if __name__ == "__main__":
    petal()
    plumage()
    tree(np.array([.50,.053]),math.pi/2+.11,.81,6.6,4)
    tree(np.array([.51,.036]),math.pi/2-.65,.58,5.3,3)
    tree(np.array([.50,.045]),math.pi/2+.83,.44,4.,3)
    path = Path(__file__).resolve().parents[2]/"godot/assets/astra/rhodo_vessels.png"
    Image.fromarray(np.minimum(255,data*255).astype(np.uint8)).save(path)
