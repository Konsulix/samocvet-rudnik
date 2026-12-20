"""Numerical lookup texture for the mineral shaders. Run with NumPy (e.g. Blender's Python).
RGB are independent periodic fields: cloud density, cleavage planes, and sparse inclusions.
No photograph inputs. The PNG stores raw linear data, not a colour image.
"""
import struct
import zlib
from pathlib import Path
import numpy as np


def data_png(path, data):
    def chunk(tag, d):
        return struct.pack('>I', len(d)) + tag + d + struct.pack('>I', zlib.crc32(tag + d))

    h, w, channels = data.shape
    assert channels == 3
    raw = np.clip(np.round(data * 255), 0, 255).astype('uint8')
    path.write_bytes(b'\x89PNG\r\n\x1a\n' +
                     chunk(b'IHDR', struct.pack('>2I5B', w, h, 8, 2, 0, 0, 0)) +
                     chunk(b'IDAT', zlib.compress(b''.join(b'\x00' + row.tobytes() for row in raw), 9)) +
                     chunk(b'IEND', b''))


def field(n, rng):
    noise = rng.normal(size=(n, n))
    # Limit spatial bandwidth. The periodic inverse transform tiles exactly.
    x = np.fft.fftfreq(n) * n
    f = x * x + x[:, None] ** 2

    def octave(freq):
        spectrum = np.fft.fft2(noise) * np.exp(-0.54 * f / freq**2) * (1 - np.exp(-2 * f / freq**2))
        a = np.fft.ifft2(spectrum).real
        return a / a.std()

    return octave


def cells(u, v, count, rng):
    # Warped contacts between grains, with an independent orientation per grain.
    x, y = u * count, v * count
    ix, iy = np.floor(x).astype('int32'), np.floor(y).astype('int32')
    seeds = rng.random((count, count, 3))
    first = np.full_like(x, 1000)
    second = first.copy()
    stain = np.zeros_like(x)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            sx, sy, h = seeds[(ix + dx) % count, (iy + dy) % count].transpose(2, 0, 1)
            dist = (ix + dx + sx - x)**2 + (iy + dy + sy - y)**2
            stain = np.where(dist < first, h, stain)
            second = np.minimum(second, np.maximum(first, dist))
            first = np.minimum(dist, first)
    return stain, np.sqrt(second) - np.sqrt(first), np.sqrt(first)


def make(n):
    rng = np.random.default_rng(69225)
    y, x = np.mgrid[:n, :n] / n
    a, b = field(n, rng), field(n, rng)
    cloud = sum(a(f) * w for f, w in zip((3, 7, 15, 32, 57, 110, 211), (.11, .073, .051, .033, .021, .015, .01)))
    u = x + a(6) * .007 + a(37) * .00087 + a(140) * .00037
    v = y + b(5) * .007 + b(36) * .00095 + b(150) * .00025
    large, gap1, _ = cells(u, v, 11, rng)
    mid, gap2, _ = cells(u, v, 28, rng)
    small, _, dots = cells(x, y, 65, rng)
    plates = (.57 * large + .27 * mid + .16 * small) + .04 * b(74)
    fractures = np.exp(-40 * gap1) * np.clip(.51 + b(12) * .44, 0, 1)
    fractures += .56 * np.exp(-20 * gap2) * np.clip(.25 - a(9) * .53, 0, 1)
    fractures += np.exp(-130 * dots**2) * np.clip((small - .5) * 2.8, 0, 1)
    return np.dstack((.5 + cloud, plates, fractures))


if __name__ == '__main__':
    dest = Path(__file__).resolve().parents[2] / 'godot' / 'assets' / 'astra'
    data_png(dest / 'inclusions.png', make(512))
