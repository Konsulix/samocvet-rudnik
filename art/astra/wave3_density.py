"""Two independent 512² deposits per habit, packed in a linear RGB atlas.
Rows are variants, columns are groups of three habits (Dendrite.Habit).
Rebuild with python -B art/astra/wave3_density.py, then import in Godot.
"""
import math
from pathlib import Path
import numpy as np
from fields import data_png, field


def deposit(kind, variant):
    n = 512
    rng = np.random.default_rng(74611 + 351*kind + 8407*variant)
    plate = np.zeros((n, n))
    noise = field(n, rng)
    # Patches of nutrient-rich and depleted rock on the same fracture.
    supply = np.clip(.81 + .17*noise(4) + .11*noise(17), .26, 1.15)

    def lay(a, b, r, value):
        x0, y0 = np.maximum(0, np.minimum(a, b)-r-2).astype(int)
        x1, y1 = np.minimum(n, np.maximum(a, b)+r+3).astype(int)
        if x1 <= x0 or y1 <= y0:
            return
        y, x = np.ogrid[y0:y1, x0:x1]
        u, v = b-a
        t = np.clip(((x-a[0])*u+(y-a[1])*v) / max(.05, u*u+v*v), 0, 1)
        dist = np.hypot(x-a[0]-t*u, y-a[1]-t*v)
        ore = np.clip(r+.68-dist, 0, 1) + .13*np.maximum(0, 1-dist/(r+1.9))
        old = plate[y0:y1, x0:x1]
        np.maximum(old, ore*value, out=old)

    def twig(start, axis, length, radius, order, vigor=1.):
        # Correlated bends: branch tips inherit their parent's last heading.
        count = (4, 7, 11, 16)[order]
        heading = axis
        curl = rng.uniform(-.48, .48)/count
        side = rng.choice([-1, 1])
        for i in range(count):
            if np.min(start)<6 or np.max(start)>n-7:
                return
            t = (i+.5)/count
            feed = supply[int(start[1]), int(start[0])]
            heading += curl + .16*(axis-heading) + rng.normal(0, .09 if order>1 else .185)
            step = length/count*rng.uniform(.68, 1.32)
            end = start + step*np.array([math.sin(heading), -math.cos(heading)])
            r = max(.26, radius*(1-.89*t)*rng.uniform(.73, 1.23))
            if r>.84 or rng.random()<feed+.26-.32*t:
                lay(start, end, r, vigor*rng.uniform(.72, 1.2))
            if rng.random()<.42:
                # Clusters of isolated grains, most visible past a broken tip.
                for _ in range(rng.integers(1, 5)):
                    grain = end + rng.normal(0, 1.5+r*.57, 2)
                    lay(grain, grain, rng.uniform(.26, .92)+r*.26, vigor)
            start = end
            if not order or i==0 or i==count-1 or rng.random()>feed*.87:
                continue
            if rng.random()<.8:
                side = -side
            reach = length*rng.uniform(.19, .49)*(1.12-.91*t)
            if reach>3:
                twig(start, heading+side*rng.uniform(.45, 1.17), reach,
                     radius*rng.uniform(.41, .68), order-1, vigor*rng.uniform(.77, 1.09))

    def vein(points, width):
        for i, (a, b) in enumerate(zip(points, points[1:])):
            lay(a, b, width*(1-.87*i/len(points))*rng.uniform(.68, 1.15), 1.05)

    root = np.array([256., 458.])
    if kind == 0:  # Lace: alternating pinnae along a bowed midrib
        for angle, size in [(.02, 414), (-.92, 175)]:
            p = root.copy()
            points = [p]
            for i in range(25):
                t = (i+1)/25
                a = angle + .25*math.sin(5*t+variant*2) + rng.normal(0, .04)
                p = p + size/25*np.array([math.sin(a), -math.cos(a)])
                points.append(p)
                if i<2 or i==24:
                    continue
                sign = (-1)**i
                reach = size*.39*(math.sin(t*math.pi)**.75)*rng.uniform(.77, 1.05)
                rib = [p]
                for j in range(9):
                    theta = a+sign*(1.47-.43*t-.044*j)+rng.normal(0,.068)
                    tip = rib[-1] + reach/9*np.array([math.sin(theta), -math.cos(theta)])
                    rib.append(tip)
                    if rng.random()<.79:
                        twig(tip, theta+(-1)**j*.9, reach*.15*rng.uniform(.44, 1.2), 1.3, 1)
                vein(rib, 2.7*(1-.51*t))
            vein(points, 4.8)
    elif kind == 1:  # Coral: several centres in a dense thicket
        for i in range(6):
            a = (i-2.6)*.28
            twig(root+rng.normal(0, 15, 2), a, rng.uniform(340, 449)-147*abs(a), 4.9, 3)
    elif kind == 2:  # Plume: a single trunk left bare below the crown
        points = [root]
        for i in range(18):
            p = points[-1] + np.array([rng.normal(-1.5, 6), rng.uniform(-24, -18)])
            points.append(p)
            if i>=4 and i%3!=1:
                twig(p, (-1)**i*rng.uniform(.49, 1.24), (20-i)*14, (21-i)*.31, 3 if i<10 else 2)
        vein(points, 5.7)
        for a in (2.12, 2.77, -2.54, -1.84):
            twig(points[1], a, rng.uniform(46, 80), 2.4, 1)
    elif kind == 3:  # Wire: separated, weakly colonised whiskers
        for angle, length in [(-.56, 277), (.06, 405), (.68, 208)]:
            twig(root, angle, length, 5.1, 2)
        twig(root, -1.08, 112, 3.2, 1)
    elif kind == 4:  # Moss: interlocking cushions with outlying smaller islands
        for x, y, scale in [(242, 419, 151), (106, 344, 93), (365, 308, 108),
                            (218, 228, 129), (305, 138, 72), (98, 209, 49)]:
            center = np.array([x, y])+rng.normal(0, 17, 2)
            for a in np.linspace(-1.91, 1.83, 11):
                twig(center+rng.normal(0, 11, 2), a, scale*rng.uniform(.51, 1.23), 3.5, 2)
    else:  # Fracture: opposing fans fed by one diagonal fissure
        points = []
        for i in range(34):
            t = i/33
            p = np.array([46+414*t, 398-291*t+23*math.sin(t*7)]) + rng.normal(0, 3, 2)
            points.append(p)
            if i%4==0:
                continue
            angle = -.37 if i%2 else 2.77
            reach = (1-abs(t-.49))*rng.uniform(91, 254)
            twig(p, angle+rng.normal(0, .18), reach, 3.3, 2)
        vein(points, 3.9)

    # Keep the coarser skeleton continuous but erode marginal precipitates.
    y, x = np.mgrid[:n, :n]/n
    edge = np.maximum(abs(x-.5), abs(y-.5))
    grain = rng.normal(0, .115, plate.shape) + .09*noise(87)
    return plate*np.clip(.34+.75*supply+grain, .12, 1.14)*np.clip((.477-edge)/.060, 0, 1)


if __name__ == "__main__":
    target = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    atlas = np.vstack([np.hstack([np.dstack([deposit(i+j, v) for j in range(3)])
                                  for i in (0, 3)]) for v in range(2)])
    data_png(target / "dendrite.png", atlas)
