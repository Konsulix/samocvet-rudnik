"""Generate the hematite shader's two numerical lookup tables (NumPy, Pillow).

Run from any directory after changing the lighting rig or the microfacet model.
Values are data; import as linear, uncompressed textures with mipmaps.
"""
from pathlib import Path
import numpy as np
from PIL import Image

ASSETS = Path(__file__).resolve().parents[2] / "godot/assets/astra"
N = 1024
rng = np.random.default_rng(550135)


def write(name, field):
    pixels = np.rint(255.0 * np.clip(field, 0.0, 1.0)).astype(np.uint8)
    Image.fromarray(pixels).save(ASSETS / ("hematite_" + name + ".png"))


def smooth(x):
    y = np.clip(x, 0, 1)
    return y * y * (3 - 2 * y)


def window(x, lo, hi, soft):
    return smooth(0.5 + (x - lo) / soft) * smooth(0.5 + (hi - x) / soft)


def light_field():
    # Directional radiance, square-root encoded. A window, two flags, a
    # long graduated softbox and a pair of white bounce cards in a dark room.
    u = (np.arange(N) + 0.5) * (2 * np.pi / N) - np.pi
    v = (0.25 - (np.arange(N // 2)[:, None] + 0.5) / N) * (2 * np.pi)
    x, y, z = np.sin(u) * np.cos(v), np.sin(v) + 0 * u, np.cos(u) * np.cos(v)
    L = np.zeros((*x.shape, 3))

    def lamp(intensity, rgb):
        L[:] += np.maximum(intensity, 0)[:, :, None] * np.array(rgb)

    lamp(0.023 + 0.075 * (x * 0.5 + 0.5), (0.84, 0.89, 1.0))
    lamp(0.39 * smooth((y + 0.18) * 1.15), (0.75, 0.86, 1.0))
    lamp(0.14 * smooth((-y - 0.24) * 2.0), (1.0, 0.72, 0.58))
    lamp(window(y + 0.19 * x, -0.75, -0.42, 0.49), (0.20, 0.18, 0.19))

    def plane(direction, roll):
        normal = np.array(direction, dtype=np.float64)
        normal /= np.linalg.norm(normal)
        right = np.cross((0, 1, 0), normal)
        right /= np.linalg.norm(right)
        up = np.cross(normal, right)
        def proj(a):
            return a[0]*x + a[1]*y + a[2]*z
        f = np.maximum(0.0001, proj(normal))
        i = proj(np.cos(roll) * right + np.sin(roll) * up) / f
        j = proj(np.cos(roll) * up - np.sin(roll) * right) / f
        return i, j

    # Cool north window, tall and wide. The gradient survives on very
    # nearly plane reflective surfaces. Dark mullions split the sky.
    a, b = plane((-0.81, 0.33, 0.76), 0.23)
    key = window(a, -0.49, 0.58, 0.043) * window(b, -0.76, 1.35, 0.074)
    key *= (0.15 + 3.65 * smooth((a + 0.55) * 1.09)) * (0.46 + 0.54 * smooth(b + 0.69))
    key *= 1 - 0.96 * window(a, 0.391, 0.44, 0.018) - 0.72 * window(a, -0.21, -0.174, 0.028)
    key *= 1 - 0.84 * window(b, -0.28, -0.246, 0.013)
    lamp(key, (0.99, 0.99, 1.0))
    lamp(window(a, -0.74, -0.61, 0.05) * window(b, -0.34, 1.53, 0.07), (1.7, 1.9, 2.2))
    a, b = plane((0.21, 0.77, 0.5), -0.34)
    over = window(a, -1.52, 1.96, 0.22) * window(b, -0.6, 0.19, 0.065)
    lamp(over * (0.35 + 2.7 * smooth((-b + 0.17) * 1.24)), (1, 0.94, 0.81))
    lamp(window(b, 0.24, 0.295, 0.028) * window(a, -0.96, 1.34, 0.16), (2.3, 2.24, 2.13))
    # Behind the specimen, two cards illuminate the silhouette.
    a, b = plane((0.97, 0.12, -0.5), -0.38)
    edge = window(a, -0.7, 0.78, 0.088) * window(b, -1.74, 2.76, 0.23)
    lamp(edge * (0.34 + 1.51 * smooth(0.4 - a)) * (0.22 + 0.83 * smooth(b + 0.84)),
         (0.9, 1.14, 1.47))
    lamp(window(a, -0.85, -0.74, 0.04) * window(b, -1.14, 1.25, 0.14), (3.9, 4.77, 5.94))
    a, b = plane((-0.45, 0.5, -0.91), 0.49)
    lamp(window(b, -0.51, 0.07, 0.14) * window(a, -1.73, 1.62, 0.19), (1.88, 1.88, 1.92))
    lamp(window(a, 0.68, 0.79, 0.025) * window(b, -1.74, 0.0, 0.16), (3.7, 3.07, 2.68))
    a, b = plane((-0.26, -0.46, -0.71), -0.31)
    lamp(window(a, -1.65, 1.19, 0.48) * window(b, -0.25, 0.16, 0.08), (0.91, 0.78, 0.69))
    # Front flags, camera slit and diffused floor return.
    a, b = plane((0.29, -0.18, 0.89), 0.28)
    lamp(window(a, -1.64, 1.42, 0.27) * window(b, -0.45, -0.28, 0.047), (0.97, 0.81, 0.73))
    lamp(window(a, 0.175, 0.4, 0.047) * window(b, -0.83, 1.27, 0.15) *
         (0.22 + smooth(0.23+b)), (3.18, 3.45, 3.71))
    lamp(window(a, 0.45, 0.48, 0.022) * window(b, -0.74, 1.0, 0.28), (1.96, 2.51, 2.96))
    lamp(window(b, -0.19, -0.144, 0.027) * window(a, -0.63, 0.24, 0.15), (1.45, 1.51, 1.58))
    L *= (1 - 0.79 * window(a, -0.35, -0.14, 0.06) * window(b, -0.71, 0.91, 0.05))[:, :, None]
    write("light", np.sqrt(L / 8.0))


def octave(n, m=None):
    m = m or n
    k = rng.standard_normal((m, n)).astype(np.float32)
    def interp(arr, count, axis):
        d = np.arange(N) * (count / N)
        i = d.astype(int)
        f = smooth(d-i).astype(np.float32)
        if axis == 0:
            f = f[:, None]
        return arr.take(i, axis) * (1-f) + arr.take((i+1) % count, axis) * f
    return interp(interp(k, n, 1), m, 0)


def relief():
    y, x = np.indices((N, N), dtype=np.float32)
    grain = octave(1024)
    fines = 0.62*octave(256) + 0.55*octave(512) + 0.37*grain
    water = octave(5) + 0.54*octave(11) + 0.31*octave(26) + 0.23*octave(68) + 0.16*fines
    oxide = 0.65*water + 0.39*octave(22) + 0.21*octave(81) + 0.14*fines
    # Broad polish, discontinuous parallel steps, opposing twin laminae.
    relief = 0.8*octave(21, 6) + 0.22*octave(47, 21) + 0.1*octave(110) + 0.02*fines
    ribs = 0.17*octave(10, 168) + 0.08*octave(27, 482)
    relief += ribs * smooth(water + 0.56)
    pits = np.zeros_like(water)
    # Interpenetrating truncated triangles. Long axes follow a common
    # lattice even where two generations of growth terraces overlap.
    for count, size, gain in [(62, 115, 0.29), (480, 28, 0.26), (3200, 6, 0.21)]:
        for i in range(count):
            cx, cy = rng.integers(0, N, 2)
            r = rng.uniform(size*0.13, size)
            ang = rng.normal(0.0, 0.012) + (np.pi if rng.random() < 0.2 else 0)
            h = int(2.2*r+4)
            sl = np.arange(-h, h+1)
            ij = np.ix_((sl + cy) % N, (sl + cx) % N)
            u = np.cos(ang)*sl - np.sin(ang)*sl[:, None]
            v = np.cos(ang)*sl[:, None] + np.sin(ang)*sl
            end = rng.uniform(1.05, 2.02)
            d = np.maximum.reduce([v, 0.8660254*np.abs(u)-0.5*v,
                                  -v/end, (0.8660254*np.abs(u)+0.5*v)/end])
            d += 0.23*fines[ij] + water[ij]*r*0.014
            sign = 1 if rng.random() < 0.46 else -1
            shape = smooth(0.5 + (r-d)*0.82)
            if r>15:
                spacing = rng.uniform(2, 7)
                for k in range(rng.integers(1, 6)):
                    shape += rng.uniform(0.14, 0.7)*smooth(0.5 + (r-d-(k+1)*spacing)*0.67)
            relief[ij] += sign * shape*gain*rng.uniform(0.32, 1.22)
            if sign < 0:
                pits[ij] += shape*gain
    # Fine striae. Neighbouring growth domains favour different axes,
    # so the crossing sets never make a continuous grating on a mirror.
    domains = np.stack([octave(8) + 0.48*octave(23) for _ in range(3)])
    cutoff = domains.max(axis=0)
    for i in range(3):
        q = y if i == 0 else (7*x + (4 if i == 1 else -4)*y)
        period = N / (rng.integers(91, 188) if i == 0 else rng.integers(15, 26))
        coverage = smooth(0.94 + (domains[i]-cutoff)*1.47) * smooth(0.57+oxide-0.32*water)
        phase = q*(2*np.pi/period) + 0.26*water + 2.4*octave(9) + 0.72*octave(35)
        relief += coverage*(0.047*np.sin(phase) + 0.012*np.sin(2*phase+0.9*water))
        relief += coverage*0.061*octave(29+3*i, 288)*smooth(0.8-oxide)
    grad_x = np.roll(relief, 1, 1) - np.roll(relief, -1, 1)
    grad_y = np.roll(relief, 1, 0) - np.roll(relief, -1, 0)
    write("steps", np.stack([
        0.5+grad_x*0.91, 0.5+grad_y*0.91,
        0.53+0.12*fines+0.20*ribs-0.42*pits+0.067*relief,
        np.maximum(0.004, 0.5 + 0.205*oxide)], axis=-1))


if __name__ == "__main__":
    light_field()
    relief()
