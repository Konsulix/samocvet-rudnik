"""Rebuild the two periodic, linear data textures of siderite with NumPy."""
import struct
import sys
import zlib
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from fields import field, data_png

DEST = HERE.parents[2] / "godot" / "assets" / "astra"


def sat(x):
    return np.clip(x, 0, 1)


def rgba_data(path, channels):
    """Linear data channels. A encodes a signed quantity, never opacity."""
    def chunk(tag, body):
        return (struct.pack(">I", len(body)) + tag + body
                + struct.pack(">I", zlib.crc32(tag + body)))

    h, w, _ = channels.shape
    raw = np.round(255*sat(channels)).astype("uint8")
    rows = b"".join(b"\0" + row.tobytes() for row in raw)
    header = struct.pack(">2I5B", w, h, 8, 6, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                     + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def terraces(n, rng):
    """Tangential slopes and amount of corrosion on the two cleavage axes."""
    a, b = field(n, rng), field(n, rng)
    yy, xx = np.mgrid[:n, :n]
    wr = .73*a(10) + .21*b(47) + .12*a(152)
    dull = sat(.34 + .23*b(4) + .22*a(12) + .091*b(44) + .06*b(91))
    h = .46*a(3) + .23*b(8) + .076*b(25) + .023*a(96)
    pits = np.zeros_like(h)
    # A succession of narrow terraces on one side of a growth step,
    # broken off short at contacts with other domains.
    for x, y, grain in ((xx, yy, a), (yy, xx, b)):
        u = x + 1.15*wr + .25*a(5)
        strength = sat(.32 + .39*grain(5) + .16*b(27) + .09*grain(84))
        for bands, amp in ((29, .23), (77, .115), (172, .043)):
            slope = (u*bands/n + grain(4)*.26 + grain(13)*.11) % 1
            h += amp*strength*(sat(slope*16) - slope)
        h += .068*grain(19)*strength
    # Superpose independent shallow growth islands and etched recesses.
    # The coordinates are rhomb axes, so a square here becomes a rhomb.
    for count, low, high in ((95, 10, 76), (890, 3, 21), (7600, 1, 5)):
        for _ in range(count):
            cy, cx = rng.integers(n, size=2)
            half = rng.uniform(low, high)
            other = half*rng.uniform(.17, 1)
            if rng.random() < .5:
                half, other = other, half
            y0, x0 = int(other*1.17)+4, int(half*1.17)+4
            y, x = np.mgrid[-y0:y0+1, -x0:x0+1]
            ij = (y+cy) % n, (x+cx) % n
            skew = rng.uniform(-.135, .135)
            u = np.abs((x + wr[ij] + skew*y)/half)
            v = np.abs((y + .7*wr[ij] - .14*skew*x)/other)
            r = np.maximum(np.maximum(u, v), .61*(u+v))
            steps = rng.integers(1, 6)
            d = sat((1-r)*steps)
            e = sat(1-r)
            recess = (np.ceil(e*steps)+e*steps)/steps*.5
            gain = (.2 + .8*dull[ij])*rng.uniform(.24, 1.3)
            if rng.random() < .22:
                h[ij] += gain*(.22*d + .37*recess)
            else:
                h[ij] -= gain*(.11*d + .76*recess)
                pits[ij] = np.maximum(pits[ij], d*gain*(.25 + .75*e))
    h += rng.normal(size=h.shape)*(.0038 + .043*dull**2)
    dx, dy = [np.roll(h, -1, k) - np.roll(h, 1, k) for k in (1, 0)]
    return np.dstack((.5+.49*np.tanh(5.8*dx), .5+.49*np.tanh(5.8*dy),
                      .42*dull + .68*pits + .29*np.hypot(dx, dy)))


def partings(n, rng):
    """Thin parallel leaves of discoloured and re-healed cleavage."""
    layer = np.zeros((n, n))
    wobble = field(n, rng)
    seam = .73*wobble(13) + .32*wobble(46) + .17*wobble(133)
    ragged = .52*wobble(18) + .37*wobble(69) + .41*wobble(225)
    for _ in range(92):
        cy, cx = rng.integers(n, size=2)
        flip = rng.random() < .5
        slope = rng.choice([.016, -.026, .41, -.50]) + rng.uniform(-.031, .031)
        length = rng.uniform(27, 149)
        span = int(length*1.25) + 32
        width = int(length*.61) + 48
        v, u = np.mgrid[-width:width+1, -span:span+1]
        ij = ((cy+u) % n, (cx+v) % n) if flip else ((cy+v) % n, (cx+u) % n)
        uv = v + slope*u + seam[ij]
        abrasion = ragged[ij]
        gain = rng.uniform(.34, 1.03)
        taper = rng.uniform(-.104, .104)
        gap = rng.uniform(6, 16)
        for i in range(rng.integers(1, 5)):
            along = u - rng.uniform(-.28, .28)*length
            tip = length*rng.uniform(.36, 1.) - abs(along + uv*.89)
            across = uv - gap*(i-1) - 2*np.floor(along*rng.uniform(.008, .041))
            thick = rng.uniform(2.4, 9.) + taper*along + .63*abrasion
            edge = np.minimum(across, thick-across)
            cut = sat(.15*tip + abrasion*.21)*sat(.72 + .21*abrasion)
            band = sat(edge+.7)*(.13+.087*abrasion)
            lip = sat(1.71-abs(edge))*(.46+.33*sat(2.-across))
            shade = sat(1.62-abs(edge+2.17))*.58
            layer[ij] += (band+lip-shade)*cut*gain
    return 128/255 + .485*np.tanh(1.43*layer)


def clouds(n, rng):
    """Iron density, silky cleavage, debris and the healed parting."""
    y, x = np.mgrid[:n, :n]/n
    a, b = field(n, rng), field(n, rng)
    fog = .48 + sum(a(f)*amp for f, amp in
                     ((3,.143),(7,.094),(17,.063),(35,.042),(82,.029),(196,.024)))
    warp = b(5)*.0031 + a(25)*.0011 + b(94)*.00073
    silk = .35*b(6) + .17*a(27) + .13*b(130)
    # The fine whiskers fade in bundles along the direction of growth.
    needles = np.zeros_like(x)
    for count, ang, amp in ((96, -8, .26), (220, -17, .15), (53, 14, .22)):
        strip = np.sin(np.pi*(count*(x+.53*warp)+ang*y+.2*a(5)+.043*b(26)))
        needles += amp*np.exp(-4.3*strip*strip)*sat(.46+b(16)+.53*a(53))
    silt = sat(.32 + .65*b(9) + .23*a(47) - .12*b(163))
    motes = np.zeros_like(fog)
    for _ in range(6800):
        iy, ix = rng.integers(n, size=2)
        r = 1.26 + min(18, rng.exponential(1.63))
        size = int(r)+3
        v, u = np.mgrid[-size:size+1, -size:size+1]
        ij = (iy+v) % n, (ix+u) % n
        k = np.maximum(abs(u+.23*v), abs(v-.17*u)*rng.uniform(.97, 2.5))
        vein = sat((r-k)*1.6)*rng.uniform(.22, 1.0)*silt[ij]
        motes[ij] = np.maximum(motes[ij], vein)
    return np.dstack((fog, .28+.46*silk+needles, motes+.13*silt, partings(n, rng)))


if __name__ == "__main__":
    rng = np.random.default_rng(3124183)
    data_png(DEST / "siderite_steps.png", terraces(1024, rng))
    rgba_data(DEST / "siderite_silt.png", clouds(1024, rng))
