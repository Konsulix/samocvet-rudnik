"""Bake scalar fields for quartz. No colour data.
R = transverse steps, G = hillocks, B = healed fractures, A = iron deposits.
Run once with NumPy. Godot mipmaps filter fine steps at card scale.
"""
from pathlib import Path
import struct
import zlib
from math import sin, cos, pi
import numpy as np
from fields import field


def data_png(path, data):
    def chunk(tag, b):
        return struct.pack('>I', len(b)) + tag + b + struct.pack('>I', zlib.crc32(tag+b))

    h, w, channels = data.shape
    assert channels == 4
    raw = np.clip(np.round(data * 255), 0, 255).astype('uint8')
    path.write_bytes(b'\x89PNG\r\n\x1a\n' +
                     chunk(b'IHDR', struct.pack('>2I5B', w, h, 8, 6, 0, 0, 0)) +
                     chunk(b'IDAT', zlib.compress(b''.join(b'\x00' + row.tobytes() for row in raw), 9)) +
                     chunk(b'IEND', b''))


def dendrites(n, rng, skew):
    # A numerical concentration field. Branches fork preferentially along
    # a handful of growth directions, with a different drift at each tier.
    samples = []

    def deposit(x, y, angle, reach, order, radius):
        count = max(4, int(reach*n*.69))
        stride = reach/count
        turn = rng.uniform(-.31, .31)
        spacing = (12, 8, 5, 0)[order]
        side = 1 if rng.random() < .5 else -1
        next_fork = rng.uniform(.03, .14)
        bias = angle
        for step in range(count):
            u = step/count
            angle += rng.normal(0, .058) + .11*(bias+u*turn-angle)
            x += stride*sin(angle)
            y += stride*cos(angle)
            r = radius*(1-.79*u)*rng.uniform(.73, 1.24)
            samples.append((x, y, r))
            if order == 3 or u<next_fork:
                continue
            next_fork += rng.uniform(.29, 1.25)/spacing
            side *= -1 if rng.random()<.77 else 1
            arc = rng.choice((.64, .80, 1.06, 1.26)) * side
            extent = reach*rng.uniform(.22, .58)*(1-.69*u)
            if order == 0:
                extent *= .64+.39*sin(pi*u)
            deposit(x, y, angle+arc, extent, order+1, r*.58)

    deposit(.51-.32*skew, .035, skew, .87, 0, .018)
    deposit(.45, .061, skew-.46, .38, 0, .010)
    deposit(.58, .036, skew+.39, .51, 0, .011)
    xy = np.array(samples)
    data = np.zeros((n, n))
    for scale, strength in ((.22, 1.0), (.81, .73), (1.36, .28)):
        noise = rng.normal(size=(len(xy), 2))*(.0011+xy[:, 2:]*scale)
        x, y = ((xy[:, :2]+noise)*n).astype(int).T
        keep = (x>8) & (x<n-9) & (y>7) & (y<n-9)
        np.add.at(data, (y[keep], x[keep]), strength*(1.+60*xy[keep, 2]))
    f = np.fft.fftfreq(n)
    radii = f[:, None]**2+f**2
    kernel = 2.4*np.exp(-14*radii)+1.2*np.exp(-118*radii)+.9*np.exp(-480*radii)
    mass = np.fft.ifft2(kernel*np.fft.fft2(data)).real
    edge = np.sin(np.linspace(0, pi, n))
    falloff = np.clip(np.minimum(edge[:, None], edge)*5.8, 0, 1)
    return (1-np.exp(-mass*1.72))*falloff


def make(n):
    rng = np.random.default_rng(430901)
    y, x = np.mgrid[:n, :n] / n
    a, b = field(n, rng), field(n, rng)
    coarse, middle, small, dust = a(4), a(16), a(57), a(166)
    flow = b(5)
    torn = b(24)
    grain = b(110)
    # Finely grouped terraces interrupted at different positions across a face.
    v = y + .0021 * coarse + .00082 * middle + .00022 * small
    steps = np.zeros_like(y)
    for count, scale, warp in ((29, .41, .0011), (76, .27, .0005), (153, .19, .00029)):
        h = (np.arange(count) + rng.uniform(-.48, .48, count)) / count
        onset = rng.random(count)
        width = rng.uniform(.0028, .011, count) / np.sqrt(count / 29)
        amp = rng.uniform(.16, 1, count)
        vv = (v + flow * warp) % 1
        for offset in (-1, 0, 1):
            idx = (np.floor(vv * count).astype(int) + offset) % count
            along = np.abs((x - onset[idx] + .5) % 1 - .5)
            strength = np.clip(1.13 - 2.92 * along + .19 * flow + .075 * torn, 0, 1)
            t = ((vv - h[idx] + .5) % 1 - .5) / width[idx]
            edge = np.exp(-6 * (t + .13)**2) - .55 * np.exp(-3 * (t - .5)**2)
            steps += (scale * amp[idx]) * strength * edge
    steps += .009 * grain + .013 * small
    # Rings of triangular pits, with terraces that fade before the next pit.
    triangles = np.zeros_like(y)
    u = x + .0013 * torn + .00042 * grain
    for tiles, level in ((8, .32), (19, .21), (48, .13)):
        params = rng.random((tiles, tiles, 3))
        ix, iy = np.floor(u * tiles).astype(int), np.floor(v * tiles).astype(int)
        x0, y0, size = params[ix % tiles, iy % tiles].transpose(2, 0, 1)
        dx = u * tiles - ix - .35 - .30 * x0
        dy = v * tiles - iy - .35 - .30 * y0
        d = np.maximum(-dy, .5 * dy + .866 * np.abs(dx))
        dist = d / (.08 + .156 * size)
        shelf = np.clip(5 * (1 - dist), 0, 1)
        ring = .38 * np.sin(20 * dist) + .62 * np.sin(6.28 * dist)
        triangles += level * shelf * (size - .22) * ring
    triangles += .037 * coarse + .036 * middle + .024 * grain + .011 * dust
    # Feathered healing front. Fine secondary streaks split from broad fronts.
    q = .63 * flow + .22 * coarse + .12 * middle + .061 * torn + .021 * grain
    filaments = np.exp(-12 * np.sin(10 * q)**2)
    fringe = np.exp(-5 * np.sin(39 * q + .33 * small)**2)
    broken = np.clip(.47 + .38 * middle - .22 * torn + .32 * small, 0, 1)
    trails = (.43 * filaments + .16 * fringe) * broken
    flecks = np.clip((grain + .72 * dust - 1.65) * 1.3, 0, 1)
    feather = trails + flecks * (.23 + .66 * broken) + .13 * np.maximum(q, 0)
    deposits = [dendrites(n//2, rng, drift) for drift in (-.26, .07, .19, -.04)]
    iron = np.block([deposits[:2], deposits[2:]])
    return np.dstack((.502 + steps * 1.32, .502 + triangles * 1.5, feather, iron))


if __name__ == '__main__':
    dest = Path(__file__).resolve().parents[2] / 'godot' / 'assets' / 'astra'
    data_png(dest / 'quartz_growth.png', make(1024))
