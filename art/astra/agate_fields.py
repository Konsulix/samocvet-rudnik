"""Generate four periodic scalar fields for the agate volume (NumPy, Pillow)."""
from pathlib import Path
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(907123)
y, x = np.indices((N, N), dtype=np.float32)


def std(a):
    return (a - a.mean()) / a.std()


def sample(a, u, v):
    n = len(a)
    i = np.floor(u).astype("i")
    j = np.floor(v).astype("i")
    fu = u - i
    fv = v - j
    fu *= fu * (3 - 2 * fu)
    fv *= fv * (3 - 2 * fv)
    return ((1 - fv) * ((1 - fu) * a[j % n, i % n] + fu * a[j % n, (i + 1) % n])
            + fv * ((1 - fu) * a[(j + 1) % n, i % n] + fu * a[(j + 1) % n, (i + 1) % n]))


def field(f, count, gain=0.56, u=x, v=y):
    values = np.zeros_like(x)
    for k in range(count):
        size = f << k
        values += gain ** k * sample(rng.normal(size=(size, size)), size * u / N, size * v / N)
    return std(values)


def talc():
    a, b = field(4, 6), field(6, 6)
    u, v = x + a * 38, y + b * 38
    clouds = field(5, 6, 0.68, u, v)
    fibres = field(12, 6, 0.71, x + 17 * a, y + 17 * b)
    w = field(34, 5, 0.8, x + 3 * fibres, y + 4 * clouds)
    dust = std(w + 0.86 * rng.normal(size=w.shape))
    # Hairline healed joints and a broken edge of finer, powdery pores.
    crack = field(6, 6, 0.30, x + 2.4 * w, y + 1.7 * fibres)
    quartz = np.exp(-np.abs(crack) * 44.0) * np.clip(0.52 + 0.51 * b, 0, 1)
    grains = np.clip(1.11 * (dust - 1.57) + 0.52 * fibres, 0, 1)
    return np.dstack((0.5 + 0.205 * clouds, 0.5 + 0.192 * fibres,
                      0.5 + 0.172 * dust, 0.006 + np.maximum(quartz, grains)))


if __name__ == "__main__":
    dest = Path(__file__).resolve().parents[2] / "godot/assets/astra/agate_mist.png"
    Image.fromarray(np.rint(talc().clip(0, 1) * 255).astype("uint8")).save(dest)
