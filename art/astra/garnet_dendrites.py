"""Generate three uncoloured dendrite density fields for rare garnets.
Run python -B art/astra/garnet_dendrites.py from the repository root.
NumPy is only used offline. RGB stores one growth plane per channel.
"""
from math import cos, sin, pi
import numpy as np

from garnet_fields import OUT, SIDE, save

rng = np.random.default_rng(74631)
y, x = np.mgrid[:SIDE, :SIDE] - SIDE / 2


def deposit(field, a, b, r, strength):
    """Deposit an irregular taper with a fine halo of finer grains."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    pad = 3.5 * r + 1
    bounds = tuple(slice(max(0, int(min(i, j) - pad + SIDE / 2)),
                         max(0, int(max(i, j) + pad + SIDE / 2) + 1))
                   for i, j in zip(a[::-1], b[::-1]))
    px = x[bounds] - a[0]
    py = y[bounds] - a[1]
    along = np.clip((px * dx + py * dy) / (dx * dx + dy * dy), 0.0, 1.0)
    d2 = ((px - dx * along)**2 + (py - dy * along)**2) / r**2
    field[bounds] += strength * (0.24 * np.exp(-0.19 * d2) + 0.87 * np.exp(-1.07 * d2))


def grow(field, origin, angle, reach, width, order):
    """Successive generations split along preferred crystallographic angles."""
    steps = max(3, int(reach / (3.3 + order)))
    step = reach / steps
    direction = angle
    twist = rng.uniform(-0.064, 0.064)
    fork = rng.uniform(0.13, 0.36)
    hand = (-1, 1)[rng.integers(2)]
    a = origin
    for j in range(steps):
        if a[0]**2 + a[1]**2 > (SIDE * 0.48)**2:
            break
        t = (j + 0.5) / steps
        direction += rng.normal(0.0, 0.21) + twist + 0.11 * (angle - direction)
        dist = rng.uniform(0.71, 1.35) * step
        b = a[0] + cos(direction) * dist, a[1] + sin(direction) * dist
        r = (0.76 + width * (1.0 - t)**0.61) * rng.uniform(0.65, 1.23)
        deposit(field, a, b, r, rng.uniform(0.28, 1.27))
        if rng.random() < 0.27:
            tip = a[0] + rng.normal(0, 3 * r), a[1] + rng.normal(0, 3 * r)
            deposit(field, tip, (tip[0] + 1, tip[1]), r * rng.uniform(0.19, 0.98), rng.uniform(0.36, 1.68))
        if order and t > fork:
            spread = rng.choice([pi / 4, pi / 3, pi / 2]) + rng.normal(0.0, 0.11)
            child = direction + hand * spread
            length = reach * (1.0 - 0.54 * t) * rng.uniform(0.23, 0.65)
            if length > 6:
                grow(field, b, child, length, width * rng.uniform(0.39, 0.72), order - 1)
            hand *= -1 if rng.random() < 0.72 else 1
            fork = t + rng.uniform(0.06, 0.19)
        a = b

def dendrites(theta):
    raw = np.zeros_like(x)
    for angle, extent, width, order in [(theta, 350, 8.7, 3), (theta + 2.67, 216, 6.7, 3),
                                        (theta - 1.16, 179, 4.3, 2)]:
        grow(raw, (0.0, 0.0), angle, extent, width, order)
    # A thin population of grains also extends just outside the deposit.
    density = 1.0 - np.exp(-raw * rng.exponential(0.65, x.shape) - 0.54 * raw)
    cutoff = np.clip(11.0 * (0.484 - np.sqrt(x*x+y*y) / SIDE), 0.0, 1.0)
    return density * cutoff


if __name__ == "__main__":
    save([dendrites(theta) for theta in (-1.09, -2.04, 0.44)], OUT.with_name("garnet_dendrites.png"))
