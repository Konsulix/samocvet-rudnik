"""Bake periodic relief data for {111} faces. No reference images or game runtime work."""
from pathlib import Path
import struct
import zlib

import numpy as np


def field(period, y, x, rng):
    tile = rng.standard_normal((period, period))
    ry, rx = y * period, x * period
    i, j = np.floor(ry).astype(int), np.floor(rx).astype(int)
    a, b = ry - i, rx - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    return sum(tile[(i + di) % period, (j + dj) % period] * wy * wx
               for di, wy in enumerate([1 - a, a]) for dj, wx in enumerate([1 - b, b]))


def data(side=1024):
    rng = np.random.default_rng(814031)
    y, x = np.indices((side, side), dtype=float) / side
    cloud = sum(field(3 << k, y, x, rng) * .70 ** k for k in range(8))
    # Three preferred sets of steps. Repeated triangular pits reveal
    # their own flat floors and a narrow, steep return on each lip.
    height = .68 * cloud + .82 * field(6, y, x, rng)
    micro = field(256, y, x, rng)
    for u in [x * 19 + y * 11, x * 19 - y * 11, y * 22]:
        shift = field(4, y, x, rng)
        phase = 2 * np.pi * (u + .018 * cloud + .07 * shift)
        height += np.maximum(.05, shift + .4) * (
            .11 * np.sin(phase) + .25 * np.tanh(5 * np.sin(phase * 2)) + .07 * np.sin(5 * phase))
    stain = np.zeros_like(x)
    for scale, count in [(92, 45), (34, 180), (9, 570)]:
        for _ in range(count):
            r = rng.uniform(.25, 1) * scale
            k = int(r * 2.4 + 3)
            row, col = rng.integers(0, side, size=2)
            v, u = np.mgrid[-k:k+1, -k:k+1]
            sel = np.ix_((row + v[:, 0]) % side, (col + u[0]) % side)
            u = u / r
            v = v / r * rng.choice([-1, 1])
            d = np.maximum(v, .866 * abs(u) - .5 * v) + .017 * cloud[sel]
            t = np.clip((.87 - d) / (.05 + 2.6 / r), 0, 1)
            depth = rng.uniform(.18, .98)
            height[sel] -= depth * (1.85 * t + .6 * np.clip(1 - d, 0, 1))
            stain[sel] += depth * t
    dust = rng.normal(0, .38, x.shape)
    height += .11 * micro + dust * .097
    slope = [(np.roll(height, -1, k) - np.roll(height, 1, k)) for k in [1, 0]]
    return np.stack([.5 + .47 * np.tanh(v * 1.65) for v in slope] +
                    [.49 + .132 * cloud + .07 * micro + .11 * dust,
                     .72 - .39 * stain + .068 * height + .075 * micro], axis=-1)


def pack(tag, payload):
    return struct.pack('>I', len(payload)) + tag + payload + struct.pack('>I', zlib.crc32(tag + payload))


if __name__ == '__main__':
    channels = np.rint(np.clip(data(), .005, 1) * 255).astype('uint8')
    height, width = channels.shape[:2]
    path = Path(__file__).resolve().parents[2] / "godot/assets/astra/cuprite_etch.png"
    path.write_bytes(b'\x89PNG\r\n\x1a\n' +
                     pack(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)) +
                     pack(b'IDAT', zlib.compress(b''.join(b'\0' + row.tobytes() for row in channels))) +
                     pack(b'IEND', b''))
