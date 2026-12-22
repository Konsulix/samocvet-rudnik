"""Numerical fields for the beryl material. Run once with Python and NumPy.

RG are the slopes of stepped, hexagonal etch pits. B is their depth.
A is the lateral derivative of the long prism flutes. All channels wrap.
"""
from pathlib import Path
import numpy as np
from fields import field
from quartz_fields import data_png


def make(n=1024):
    rng = np.random.default_rng(763182)
    noise = field(n, rng)
    cloud = noise(4.5)
    pits = np.zeros((n, n))
    # Three generations of dissolution. A later etch front cuts a terrace
    # inside the previous one, with a different bite on alternating faces.
    for count, low, high in [(61, .016, .087), (340, .0057, .036), (2150, .0013, .011)]:
        for i in range(count):
            x0, y0 = rng.integers(0, n, 2)
            if cloud[y0, x0] < -.25 and rng.random() < .72:
                continue
            r = rng.uniform(low, high) * n
            span = int(1.38 * r) + 2
            y, x = np.mgrid[-span:span + 1, -span:span + 1] / r
            slope = rng.uniform(-.098, .098)
            u, v = x + slope*y, (y - slope*x) * rng.uniform(.86, 1.16)
            d = np.maximum(u, -.5*u + .8660254*np.abs(v))
            e = np.maximum(-u, .5*u + .8660254*np.abs(v))
            dist = np.maximum(d, e * rng.uniform(.68, 1.17))
            dist += rng.normal(0, .018, x.shape)
            levels = rng.integers(2, 6)
            amount = np.clip(1 - dist, 0, 1) * levels
            edge = np.floor(amount)
            depth = (edge + np.minimum((amount-edge)*4.7, 1)) / levels
            region = (np.arange(-span, span+1) + y0) % n
            col = (np.arange(-span, span+1) + x0) % n
            part = np.ix_(region, col)
            pits[part] = np.maximum(pits[part], depth * rng.uniform(.48, 1.31))
    texture = pits + .021*noise(87) + .008*noise(220)
    gx, gy = [np.roll(texture, 1, axis=i)-np.roll(texture, -1, axis=i) for i in (1, 0)]
    # Axial grooves have an abrupt lip on one side, a long sloping wall
    # on the other, and taper to a point as the prism heals.
    grooves = np.zeros_like(pits)
    for count, minimum, maximum, depth in [(35, 7, 31, 1.0), (110, 2, 9, .51), (190, 1, 4, .21)]:
        for _ in range(count):
            radius = rng.uniform(minimum, maximum)
            width = int(radius*1.52) + 3
            x0, y0 = rng.integers(0, n, 2)
            x = np.arange(-width, width+1)[None, :]
            t = ((np.arange(n) - y0 + n/2) % n - n/2)[:, None] / n
            extent = rng.uniform(.103, .834)
            y = np.clip(1-np.abs(t/extent)**rng.uniform(1, 5), 0, 1)
            v = x / radius + t*rng.uniform(-.30, .30) + .034*np.sin(21*t)
            profile = np.maximum(0, y-np.abs(v)) ** rng.uniform(.42, 1.42)
            direction = rng.choice([-1, 1])
            grooves[:, (x.ravel()+x0) % n] += direction*profile * depth * rng.uniform(.26, 1)
    g = np.roll(grooves, 1, axis=1)-np.roll(grooves, -1, axis=1)
    return np.dstack((.502+.49*np.tanh(5.4*gx), .502+.49*np.tanh(5.4*gy),
                      pits, .502+.49*np.tanh(3.13*g)))


if __name__ == "__main__":
    dest = Path(__file__).resolve().parents[2] / "godot/assets/astra"
    data_png(dest / "aquamarine_growth.png", make())
