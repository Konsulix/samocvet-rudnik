"""Bake the mine and atlas medallions. Run with py art/astra/medals.py."""
import numpy as np
from PIL import Image

import find_frame as kit
from find_frame import bell, edge, mix, noise


ATLAS = kit.DEST.parents[2] / "atlas"
SLATE = kit.DEST.parent / "slate.png"


def disc(pixels, width, rim, margin):
    """Same profile and light as the kit, with a little room for contact shade."""
    kit.NOW, kit.P = "calm", pixels / width
    j, i = np.indices((pixels, pixels), dtype=np.float32)
    x, y = (i + .5) / kit.P, (j + .5) / kit.P
    d, nx, ny = kit.contour(x, y, width, width, width / 2)
    gold = kit.frame_gold(x, y, width, (d - margin) * 5 / rim, nx, ny)
    x, y = x - width / 2, y - width / 2
    shadow = width / 2 - margin - np.hypot(x - .18 * margin, y - .42 * margin)
    alpha = np.maximum(edge(d, margin), .66 * np.clip(1 + shadow / (.58 * margin), 0, 1))
    return x, y, gold, d - margin - rim, alpha


def slate(x, y):
    # A quiet pool of reflected light on cleaved slate, even when the sign is absent.
    stone = np.array(Image.open(SLATE).convert("RGB"), float)
    i = (stone.shape[1] / 2 + x * 3.6).astype(int)
    j = (stone.shape[0] / 2 + y * 3.6).astype(int)
    wash = bell(x + .65*y, -11, 24) * bell(y, -6, 32)
    return stone[j, i] + wash[..., None] * [18, 19, 20]


def lock(x, y, stone):
    # A bent, polished shackle set into a satin casting. All distances in points.
    rng = np.random.default_rng(16)
    grain = (.013 * rng.normal(size=x.shape) + .014 * noise(rng, x, y, 1.1)
             + .012 * noise(rng, x*.15, y, .46))
    v = np.minimum(y + 10, 0)
    radius = np.hypot(x, v)
    tube = (radius - 8.6) / 2.15
    normal = (-.58*x - .815*v) / np.maximum(.001, radius)
    d = (1 - abs(tube)) * 2.15
    light = (.29 + .23 * (1 - tube**2) + .31 * tube * normal
             + .38 * bell(tube, .65 * normal, .24) + grain)
    light *= 1 - .62 * bell(y, -3.1, 2.1)
    stone = stone * (1 - .59 * edge(d + .8) * edge(-y))[..., None]
    stone = mix(stone, kit.metal(light), edge(d) * edge(-y))

    # Rounded shoulders and a gentle bow on the lower edge. The keyhole cuts
    # right through the face, so it remains clear even on a 28 pt atlas tab.
    w, h = 31, 24
    d, nx, ny = kit.contour(x + w/2, y + 3.85 + .006*x*x, w, h, 4)
    key = -.58*nx - .815*ny
    drop = np.hypot(x, y-5.3) - 3.65
    slot = np.maximum(abs(x) - 1.28 - .14*(y-7), np.maximum(6-y, y-14.4))
    cut = np.minimum(drop, slot)
    gy, gx = np.gradient(cut * kit.P)
    ref = x + .47*y
    light = (.46 - .0045*y - .0025*x + .17*bell(ref, -6, 8)
             + .085*bell(ref, 16, 5) + grain)
    light += (.065 + .35*key)*bell(d, .8, .83) + .13*bell(d, .38, .32)
    light += (.12 + .31*(.58*gx + .815*gy))*bell(cut, .55, .52)
    light -= .25*bell(cut, 0, .28)
    shade = .64 * np.clip(1 + (d + .9*ny + .4*nx) / 2, 0, 1)
    stone = stone * (1 - shade)[..., None]
    stone = mix(stone, kit.metal(.11 - .035*key), edge(d, -.55) * edge(cut, -.24))
    return mix(stone, kit.metal(light), edge(d) * edge(cut))


def emblem(name):
    x, y, gold, deep, alpha = disc(304, 78, 3.6, 1.35)
    face = slate(x, y)
    if name == "lock":
        face = lock(x, y, face)
    face *= (1 - kit.shade(np.maximum(deep, 0)))[..., None]
    rgb = mix(gold, face, edge(deep, -.16))
    for folder in (ATLAS, ATLAS / "board"):
        kit.DEST = folder
        kit.write("emblem_" + name, rgb, alpha)


if __name__ == "__main__":
    for name in ("empty", "lock"):
        emblem(name)
