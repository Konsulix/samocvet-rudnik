"""Bake the find's fittings in points at the phone's 3x scale. No source images.

Run with Python, numpy and Pillow. The frame and buttons are KitBox nine-patches.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

DEST = Path(__file__).resolve().parents[2] / "godot/assets/ui/kit/find"
P = 3


def plane(w, h):
    y, x = np.indices((h * P, w * P), dtype=np.float32)
    return (x + .5) / P, (y + .5) / P


def bell(x, centre, spread):
    return np.exp(-np.square((x - centre) / spread))


def edge(x, t=0):
    return np.clip(.5 + P * (x - t), 0, 1)


def mix(a, b, t):
    return a + (np.asarray(b) - a) * t[..., None]


def write(name, rgb, a=None):
    if a is not None:
        rgb = np.dstack((rgb, a * 255))
    img = Image.fromarray(np.clip(rgb + .5, 0, 255).astype('uint8'))
    img.save(DEST / (name + ".png"), optimize=True)


def contour(x, y, w, h, r):
    # Inward distance and direction of the outward normal, including the turns.
    u, v = x - w / 2, y - h / 2
    a, b = np.abs(u) - w / 2 + r, np.abs(v) - h / 2 + r
    d = np.hypot(np.maximum(a, 0), np.maximum(b, 0))
    nx = np.sign(u) * np.where(d > 0, np.maximum(a, 0) / np.maximum(.001, d), a > b)
    ny = np.sign(v) * np.where(d > 0, np.maximum(b, 0) / np.maximum(.001, d), b >= a)
    return r - d - np.minimum(np.maximum(a, b), 0), nx, ny


# (23.12) the card's metal says how rare its find is (Stones.tier_of, GeneGlow.grade): five of them, darkest to
# brightest, sRGB; "calm" is the one metal of all the other windows.
METALS = {
    "bronze": [[12, 8, 8], [38, 24, 19], [74, 47, 34], [108, 72, 52], [150, 106, 80], [204, 168, 138]],
    "silver": [[16, 18, 22], [56, 62, 72], [112, 120, 132], [172, 180, 190], [226, 232, 238], [255, 255, 255]],
    # Champagne gold in the light, umber in the reflections.
    "gold": [[25, 16, 15], [79, 52, 33], [153, 111, 63], [213, 176, 113], [255, 233, 178], [255, 252, 235]],
    "rose": [[28, 14, 15], [88, 48, 44], [160, 98, 84], [214, 156, 134], [250, 212, 192], [255, 244, 236]],
    # (26.12) tempered steel, a legend's: this is its light, the film's colours run across it (FILM)
    "temper": [[14, 14, 18], [50, 50, 58], [104, 104, 116], [166, 166, 178], [226, 226, 234], [255, 255, 255]],
    "calm": [[22, 15, 14], [70, 48, 32], [132, 98, 58], [182, 148, 96], [222, 196, 146], [246, 232, 204]],
    # the same gold out of the light: a tab not chosen
    "calm_dim": [[14, 10, 9], [42, 29, 20], [76, 57, 35], [104, 84, 56], [134, 115, 84], [170, 154, 126]],
}
NOW = "gold"


# the film on hot steel, left to right: straw, copper, purple, violet, blue, sea blue
FILM = np.array([[226, 186, 110], [206, 120, 84], [168, 76, 130], [104, 78, 184], [62, 112, 206], [70, 170, 190]], float) / 190


def ramp(light, name):
    rgb = np.stack([np.interp(light, [0, .25, .48, .68, .92, 1.17], channel)
                    for channel in np.array(METALS[name], float).T], axis=-1)
    if name == "temper":
        across = np.broadcast_to(np.linspace(0, 1, light.shape[1])[None, :], light.shape)
        film = np.stack([np.interp(across, np.linspace(0, 1, 6), channel) for channel in FILM.T], axis=-1)
        white = np.clip((light - .75) / .4, 0, 1)[..., None]      # the brightest glints stay white
        rgb = rgb * (film * (1 - white) + white)
    return rgb


def metal(light):
    return ramp(light, NOW)


def frame_gold(x, y, w, d, nx, ny):
    rng = np.random.default_rng(42)
    key = -.58 * nx - .815 * ny
    across = (x + .68 * y) / w
    # Two tall soft boxes and their narrow, bright edges reflected in the gold.
    soft = (.31 * bell(across, .23, .18) + .29 * bell(across, 1.39, .17)
            + .12 * bell(across, .89, .14) - .17 * bell(across, .64, .095))
    glint = (.37 * bell(across, .244, .041) + .26 * bell(across, 1.37, .032)
             + .24 * bell(across, .9, .022) + .32 * bell(np.abs(key), .995, .067))
    profile = np.interp(d, [0, .38, .68, 1.04, 1.43, 2.4, 2.97, 3.28, 3.65, 4.1, 4.53, 5],
                        [.01, .19, .57, .47, .28, .34, .51, .12, .02, .44, .16, 0])
    face = np.interp(d, [0, .5, 1.42, 2.65, 3.28, 4.3, 5], [0, .32, .08, -.18, 0, -.2, 0])
    rough = rng.normal(0, .022, d.shape) + .02 * np.sin(28 * d + .1 * x + .2 * y)
    light = profile + face * key + (soft + glint + rough) * edge(d, .44) * edge(3.21 - d)
    light += (.09 + .24 * soft) * bell(d, 4.08, .27)
    return mix(metal(light), [7, 10, 14], edge(d, 4.54))


def frame():
    w, h = 350, 312
    x, y = plane(w, h)
    d, nx, ny = contour(x, y, w, h, 24)
    rgb = frame_gold(x, y, w, d, nx, ny)
    write("frame", rgb, edge(d, .14))


def noise(rng, x, y, scale):
    # Smooth changes of mineral tone, from broad bedding down to small pits.
    grid = rng.normal(size=(256, 256))
    u, v = x / scale, y / scale
    i, j = np.floor(u).astype(int) % 255, np.floor(v).astype(int) % 255
    a, b = u % 1, v % 1
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    return ((1-b) * ((1-a)*grid[j, i] + a*grid[j, i+1])
            + b * ((1-a)*grid[j+1, i] + a*grid[j+1, i+1]))


def plate(x, y, w, h):
    # Ease the eight edges of the cut plate where they meet.
    a, b = np.minimum(x, w - x) - 1, np.minimum(y - 1, h - 3 - y)
    flat, corner = np.minimum(a, b), (a + b - 8.5) / np.sqrt(2)
    return np.minimum(flat, corner) - np.maximum(1 - abs(flat - corner), 0)**2 / 4


def bookmark(x, y, w, h):
    # The awards' bookmark (24.12): the cut plate, its foot drawn to a point.
    a, b = np.minimum(x, w - x) - 1, y - 1
    k = 17 / (w / 2)                       # the foot's slope: 17 points down over half its width
    foot = (h - 3 - y - np.abs(x - w / 2) * k) / np.hypot(1, k)
    flat, corner = np.minimum(a, b), (a + b - 5.5) / np.sqrt(2)
    return np.minimum(np.minimum(flat, corner), foot)


def button(name, high, low, seed, w=148, h=48, out=None, plate=plate, down_too=True):
    out = out or name
    x, y = plane(w, h)
    d = plate(x, y, w, h)
    ny, nx = np.gradient(-d * P)
    key = -.58 * nx - .815 * ny
    ref = (x + .68*y) / w
    gold = name == "gold"
    rng = np.random.default_rng(seed)

    # Satin gold and three kinds of cleaved stone. Fine fractures
    # catch light on one side only. Keep the centre quiet behind the legend.
    u = x + .56*y
    v = y + .24*x + 1.4*noise(rng, x, y, 7) + .36*noise(rng, x, y, 1.5)
    bed = noise(rng, u, v*1.9, 17)
    grain = noise(rng, u, v*1.5, 4)
    chips = noise(rng, x, y, .83)
    vein = bed + .26*grain + .068*chips
    flake = 19*bell(vein, .4, .044) - 16*bell(vein, .32, .068)
    flecks = rng.normal(size=x.shape)
    relief = 5*bed + 4*grain + 4.2*chips + 4*flecks + flake
    wash = .36*bell(ref, .3, .23) + .15*bell(ref, .91, .12)
    face = mix(low, high, np.clip(.72 - .62*y/h + wash, 0, 1))
    if gold:
        # A brushed finish and light worn by the edge of the die.
        relief = relief*.69 + 3.2*noise(rng, x*.18, y, .78)
        relief += 12*bell(ref, .34, .12) - 9*bell(ref, .69, .14)
    else:
        # Short bright breaks in the layers of the stone.
        relief += 12*bell(vein, .59, .037) + 32*bell(vein, .74, .034)*np.clip(grain, 0, 1)
    face += (relief * (.57 + .43*bell(d, 5, 8)))[..., None]

    # Raised bevel with a polished arris, seated in the same gold as the case.
    shade = (12 + 39*key)*bell(d, 3.16, .78) - 28*bell(d, 2.13, .32)
    shade += (18 + 26*key)*bell(d, 4.32, .23) - 19*bell(d, 4.67, .21)
    rim = frame_gold(x, y, w, d*2.1, nx, ny)
    cap = mix(rim, face + shade[..., None], edge(d, 2.21))
    base = plate(x, y - 1.56, w, h)
    wall = metal(.12 + .22*wash + .15*bell(ref, .94, .08) + .019*flecks
                 + .09*bell(base, .24, .21))
    seat = [5, 5, 7]
    rgb = mix(mix(seat, wall, edge(base)), cap, edge(d))
    down = plate(x, y - 2, w, h)
    alpha = np.maximum(edge(d, -.52), .92*edge(down, -.52))
    write(out, rgb, alpha)

    if not down_too:
        return
    # At full travel the face meets its socket. Move the very same grain,
    # hide the upright wall and let the upper lip shade the inset face.
    dim = (.86 if gold else .74) - .38*bell(y, 3, 5) - .18*bell(down, 1, 2)
    pressed = np.roll(cap, 2*P, axis=0) * dim[..., None]
    write(out + "_down", mix(seat, pressed, edge(down)), alpha)


def divider():
    # The panel starts 5 pt below the top of the band. Its 22 pt inside radius
    # gives an outside radius of 27, tangent to the very edge of the case.
    w, h = 350, 48
    x, y = plane(w, h)
    d, nx, ny = contour(x, y, w, 2 * h, 27)
    side = np.minimum(x, w - x)

    # Round the fork facing the stone as a single recess. Blend the two
    # bevels along its normal, leaving the outside and panel edges continuous.
    k = 2.5
    t = np.clip(.5 + .5 * (side - 5 + d) / k, 0, 1)
    recess = (1 - t) * (side - 5) - t * d - k * t * (1 - t)
    rail = np.minimum(side, np.maximum(1.7, 5 + recess))
    lip = np.maximum(d, np.minimum(1.7, -recess))
    # Sample the lighting at the lower third of the frame's stretched sides.
    row = 207 + .48 * (y - 5)
    straight = frame_gold(x, row, w, rail, np.sign(x - w / 2), 0)
    curved = frame_gold(x, row, w, lip, nx, ny)
    rgb = mix(straight, curved, t)
    # Fade into the unmodified sides beyond the tangent, for any card height.
    alpha = edge(-recess) * edge(5.2 - d)
    alpha *= np.clip((d + k) / k, 0, 1) * np.clip((h - y) / (h - 27), 0, 1)
    write("divider", rgb, alpha)


def heart(x, y):
    """Signed distance to a heart made of two cubic curves, reflected in the middle."""
    dx = abs(x)
    d = np.full_like(dx, 1000)
    inside = np.zeros_like(dx, dtype=bool)
    t = np.linspace(0, 1, 25)[:, None]
    weights = np.hstack([(1-t)**3, 3*t*(1-t)**2, 3*t*t*(1-t), t**3])
    for curve in [[[0, -3.2], [2.4, -7.2], [6.7, -5.8], [6.7, -1.7]],
                  [[6.7, -1.7], [6.7, 1.5], [2, 4.5], [0, 6]]]:
        path = weights @ curve
        for (u, v), (a, b) in zip(path, np.diff(path, axis=0)):
            k = np.clip(((dx-u)*a + (y-v)*b) / (a*a + b*b), 0, 1)
            d = np.minimum(d, np.hypot(dx-u-k*a, y-v-k*b))
            if b:
                inside ^= ((v > y) != (v+b > y)) & (dx < u+(y-v)*a/b)
    return np.where(inside, d, -d)


def controls():
    # One strip, three 36 pt cells: close, favourite off, favourite on. Bare glyphs (23.12, the owner: no disc, no ring,
    # a little bigger); the stone shows through round them.
    k = 1.32
    x, y = plane(36, 36)
    x, y = (x - 18) / k, (y - 18) / k
    t = np.minimum(4.5, (abs(x) + abs(y)) * .5)
    cross = .7 - np.hypot(abs(x) - t, abs(y) - t)
    h = heart(x, y)
    top, foot = np.array([255, 244, 216.]), np.array([212, 196, 163.])
    if NOW != "gold":
        # the glyphs take a light tone of the card's metal (tempered steel: its bare light)
        p = np.array(METALS[NOW], float)
        if NOW == "bronze":
            p = np.array(METALS["rose"], float) * .5 + np.array(METALS["gold"], float) * .5
        top, foot = .6 * p[4] + .4 * p[5], .45 * p[3] + .55 * p[4]
    ivory = mix(top, foot, np.clip((y + 6) / 13, 0, 1))
    # a favourite's heart is gold on every card: it is a sign, not a fitting
    gold = lambda light: ramp(light, "gold")
    gold = gold(.78 + .13 * np.tanh(-y / 3) + .09 * bell(x + y * .65, -3, 1.9))
    write("controls", np.hstack([ivory, ivory, gold]),
          np.hstack([edge(cross * k), edge((.65 - abs(h)) * k), edge((h + .58) * k)]))


def underline():
    # the kit's bar under a gene, its light and dark in the card's metal
    kit = np.array(Image.open(DEST.parents[1] / "underline.png").convert("RGBA"), float)
    if NOW != "gold":
        light = np.clip(kit[..., :3] @ [.3, .59, .11] / 255 * 1.15, 0, 1.17)
        kit[..., :3] = ramp(light, {"bronze": "rose"}.get(NOW, NOW))
        if NOW == "bronze":
            kit[..., :3] *= [.86, .84, .8]
    write("underline", kit[..., :3], kit[..., 3] / 255)


def shade(deep):
    return np.where(deep < 0, 1, .5 * np.clip(1 - deep / 4, 0, 1) ** 2)


def window():
    # The other windows: the same case, hollow, over the kit's tiled slate (KitBox.fill, round as the frame is); only a
    # thin shade where the stone meets the metal (23.12, the owner: the deep one all round made every plate a pit).
    w, h = 350, 312
    x, y = plane(w, h)
    d, nx, ny = contour(x, y, w, h, 24)
    rgb = mix(frame_gold(x, y, w, d, nx, ny), [8, 8, 10], edge(d, 4.54))
    write("window_gold", rgb, edge(d, .14) * shade(d - 5))


def cut_contour(x, y, w, h, c):
    # The same for a plate whose corners are cut off at 45 degrees, c along each side: what can be pressed (23.12).
    u, v = x - w / 2, y - h / 2
    a, b = w / 2 - np.abs(u), h / 2 - np.abs(v)
    s = (a + b - c) / np.sqrt(2)
    d = np.minimum(np.minimum(a, b), s)
    slant, side = (s <= a) & (s <= b), a < b
    k = np.sqrt(.5)
    return d, np.sign(u) * np.where(slant, k, side), np.sign(v) * np.where(slant, k, ~side)


def fitting(name, w, h, px, r, rim, look, cut=0, flat=False):
    # The kit's smaller pieces (23.12), on the old pictures' sizes: w x h pixels at px per point, r — the corner, rim — the
    # metal's width, points. look: "hollow" over the screens' stone (KitBox.fill), "stone", "lit" (chosen: warm light
    # comes in from the rim), "ring" (hollow, no fill under it).
    # flat (24.12, the owner): no shade inside the metal - on a plate this low it was a third of the height, a dark pit.
    global P
    P = px
    y, x = np.indices((h, w), dtype=np.float32)
    x, y = (x + .5) / px, (y + .5) / px
    d, nx, ny = cut_contour(x, y, w / px, h / px, cut) if cut else contour(x, y, w / px, h / px, min(r, h / px / 2, w / px / 2))
    metal_rgb = frame_gold(x, y, w / px, d * 5 / rim, nx, ny)
    deep = d - rim
    if look in ("hollow", "ring"):
        rgb = mix(metal_rgb, [8, 8, 10], edge(deep, -.35))
        alpha = edge(d, .1) * (1 - edge(deep, .1) if flat else shade(deep))
        write(name, rgb, alpha)
    else:
        stone = np.array(Image.open(DEST / "stone_big.png").convert("RGB"), float)
        i, j = (x * 3).astype(int) % stone.shape[1], (y * 3).astype(int) % stone.shape[0]
        face = stone[j, i] * (1 - shade(np.maximum(deep, 0)))[..., None]
        if look == "lit":
            warm = .36 * np.exp(-np.maximum(deep, 0) / 5) + .13 * np.clip(1 - y / (h / px) * 1.5, 0, 1) + .03
            face = face * 1.08 + np.array([214, 148, 72]) * warm[..., None]
        write(name, mix(metal_rgb, face, edge(deep, -.35)), edge(d, .1))
    P = 3


def glyphs():
    # The signs on the square buttons, by the hand of the card's cross: its ivory, its stroke, its size.
    k = 1.32
    x, y = plane(36, 36)
    x, y = (x - 18) / k, (y - 18) / k

    def seg(ax, ay, bx, by):
        u, v = bx - ax, by - ay
        t = np.clip(((x - ax) * u + (y - ay) * v) / (u * u + v * v), 0, 1)
        return np.hypot(x - ax - t * u, y - ay - t * v)

    bar, post = seg(-4.7, 0, 4.7, 0), seg(0, -4.7, 0, 4.7)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    teeth = 5.15 + .85 * np.tanh(3.2 * np.cos(8 * a))
    line = lambda *p: np.minimum.reduce([seg(*p[i], *p[i + 1]) for i in range(len(p) - 1)])
    # a sparkle: a big four-rayed star drawn in the line, two small ones whole; all three sunk in at the waist like
    # rhombs pulled out to their tips
    def ray(cx, cy, size, waist):
        out = [(cx + s * np.sin(q), cy - s * np.cos(q)) for q, s in [(i * np.pi / 4, size if i % 2 == 0 else waist) for i in range(9)]]
        d, turn = line(*out), np.zeros_like(x)
        for (ax, ay), (bx, by) in zip(out, out[1:]):
            turn += np.where((ay > y) != (by > y), np.where(x < (bx - ax) * (y - ay) / np.where(by == ay, 1, by - ay) + ax, 1, 0), 0)
        return d, turn % 2 == 1
    big = ray(0, 0, 5.0, 1.95)[0]
    star = big
    for cx, cy in ((4.3, -4.3), (-4.3, 4.3)):
        d, inside = ray(cx, cy, 1.45, .50)
        star = np.minimum(star, np.where(inside, 0, d + .38))
    stack = np.minimum.reduce([line((0, -5.75), (5.5, -2.85), (0, .05), (-5.5, -2.85), (0, -5.75)),
        line((-5.5, .05), (0, 2.95), (5.5, .05)), line((-5.5, 2.85), (0, 5.75), (5.5, 2.85))])
    signs = {
        "close": np.minimum(seg(-4.5, -4.5, 4.5, 4.5), seg(-4.5, 4.5, 4.5, -4.5)),
        "back": np.minimum(seg(2, -4.7, -2.7, 0), seg(2, 4.7, -2.7, 0)),
        "plus": np.minimum(bar, post),
        "minus": bar,
        "gear": np.minimum(abs(r - teeth) + .05, abs(r - 2.1) + .05),
        # the Mines tab's two looks (24.12): the sky, the stack of banners
        "star": star, "stack": stack,
    }
    ivory = mix([255, 244, 216], [212, 196, 163], np.clip((y + 6) / 13, 0, 1))
    for name, d in signs.items():
        cut = slice(26, 82)
        rgba = np.dstack((ivory, edge((.72 - d) * k) * 255))[cut, cut]
        Image.fromarray(np.clip(rgba + .5, 0, 255).astype("uint8")).save(DEST / "icons" / (name + ".png"), optimize=True)


def gem_sockets():
    # The keeper's rubies in a row on a small plate (24.12, the owner: the medals' own sockets, shrunk, went thin and dull):
    # a round setting in the frames' metal, empty - a shallow well in the plate's stone - and with the ruby in it.
    global P
    P, size, rim = 3, 22, 3.1   # (about the size it is shown at on a phone: shrunk further, the ridge blurs away)
    n = size * P
    x, y = plane(size, size)
    d, nx, ny = contour(x, y, size, size, size / 2)
    # (the frames' metal and its facets, cut for this size: the window's own profile, narrowed to three points, closes up. An outer
    # bevel, a groove, an inner lip - each a whole pixel or two on a phone; the bevel is lit from the upper left, the lip from across)
    deep, key = d - rim, -.58 * nx - .815 * ny
    at = d / rim
    light = np.interp(at, [0, .08, .16, .40, .46, .60, .66, .84, .92, 1], [.16, .50, .88, .80, .34, .30, .84, .74, .16, .03])
    light += key * np.interp(at, [0, .12, .40, .48, .60, .68, .84, .94], [.1, .26, .22, 0, 0, -.20, -.16, 0])
    light += (.20 * bell(key, .97, .13) + .16 * bell(key, -.97, .10)) * edge(at, .1) * edge(.88 - at)
    light += np.random.default_rng(42).normal(0, .016, d.shape)
    gold = ramp(light, "calm")     # (said outright: by now NOW is the tabs' metal out of the light)
    stone = np.array(Image.open(DEST / "stone_big.png").convert("RGB"), float)[400:400 + n, 300:300 + n]
    well = stone * (.60 + .55 * np.clip(y / size, 0, 1) ** 1.5)[..., None]          # lit from above: its upper wall in shadow
    gem = Image.open(DEST.parents[1] / "atlas" / "board" / "ruby_1.png").convert("RGB")   # its stone alone, off its old rim
    r = 42.0
    k = r / (size / 2 - rim) / P   # (rubies' pixels to a baked one)
    gem = np.array(gem.transform((n, n), Image.AFFINE, (k, 0, 63.7 - k * n / 2, 0, k, 63.7 - k * n / 2), Image.BICUBIC), float)
    for name, face in (("gem_socket", well), ("gem_ruby", np.clip(gem * 1.08, 0, 255))):
        face = face * (1 - .5 * np.clip(1 - np.maximum(deep, 0) / 1.0, 0, 1) ** 2)[..., None]
        write(name, mix(gold, face, edge(deep, -.2)), edge(d, .1))
    P = 3


def health():
    # The boss's health: a glass tube in the interface's metal (hollow, "bar"), the ruby in it ("bar_fill"). 18 pt high.
    global P
    P = 4
    h, w = 72, 400
    y, x = np.indices((h, w), dtype=np.float32)
    x, y = (x + .5) / P, (y + .5) / P
    d, nx, ny = contour(x, y, w / P, h / P, h / P / 2)
    rim = 2.7
    gold = frame_gold(x, y, w / P, d * 5 / rim, nx, ny)
    deep = d - rim
    # the glass over the ruby: a shade under the rim, one long light along its upper side
    light = bell(y, 5.6, .75) * np.clip(deep / 1.6, 0, 1)
    glass = mix([6, 4, 5], [255, 232, 220], np.clip(light * 2.2, 0, 1))
    alpha = np.where(deep < 0, 1, np.maximum(.62 * np.clip(1 - deep / 3.4, 0, 1) ** 2, .30 * light))
    write("bar", mix(gold, glass, edge(deep)), edge(d, .1) * alpha)
    # the empty tube's ground
    write("bar_bed", np.broadcast_to(mix([10, 6, 8], [34, 16, 18], np.clip(y / (h / P), 0, 1)), (h, w, 3)), edge(deep, -.6))
    rng = np.random.default_rng(65)
    t = np.clip((y - rim) / (h / P - 2 * rim), 0, 1)
    ruby = np.stack([np.interp(t, [0, .22, .55, 1], c) for c in ([150, 214, 158, 82], [30, 52, 26, 12], [36, 56, 34, 22])], -1)
    veins = noise(rng, x * .5 + y * .7, y * 1.3 - x * .1, 5) + .5 * noise(rng, x, y, 1.6)
    ruby = ruby * (1 + .09 * veins)[..., None] + (26 * bell(veins, .9, .10))[..., None] * np.array([1, .45, .45])
    write("bar_fill", ruby, edge(deep, -.5))
    # the loading screen's (25.12): the same tube, the light of its amethyst in it
    write("load_bed", np.broadcast_to(mix([8, 6, 13], [27, 20, 38], np.clip(y / (h / P), 0, 1)), (h, w, 3)), edge(deep, -.6))
    lilac = np.stack([np.interp(t, [0, .22, .55, 1], c) for c in ([140, 196, 124, 62], [92, 148, 74, 34], [186, 244, 184, 104])], -1)
    lilac = lilac * (1 + .09 * veins)[..., None] + (22 * bell(veins, .9, .10))[..., None] * np.array([.8, .6, 1])
    write("load_fill", lilac, edge(deep, -.5))
    P = 3


def tabs(*which):
    # What is chosen among others (23.12): the dark button's own stone and cut corners; the chosen one's stone is warm, lit
    # from under. Four shapes, so the stone is never stretched far: tab (the foot bar), tile (a booster), small (a tab in a
    # window), row (a line of a list).
    cold, warm = ([63, 64, 66], [25, 24, 24]), ([134, 97, 56], [58, 39, 24])
    for name in which:
        for shape, w, h, seed in [("tab", 92, 68, 81), ("tile", 100, 92, 82), ("small", 106, 40, 83), ("row", 320, 36, 84)]:
            if name == "tab_on":
                button("dark", *warm, seed, w, h, shape + "_on")
            elif name == "tile" and shape == "tile":
                button("dark", *cold, seed, w, h, "tile")
            elif name == "tab" and shape != "tile":
                button("dark", *cold, seed, w, h, shape)


def speech():
    # The boss's plate with its tail, cast in one piece: the tail grows out of the rim (23.12). The plate starts 14 pt in.
    global P
    P = 3.4
    w, h, inset = 206, 74, 14
    x, y = np.meshgrid((np.arange(int(w * P)) + .5) / P, (np.arange(int(h * P)) + .5) / P)
    d1 = contour(x - inset, y, w - inset, h, 10)[0]
    pts = [(inset + 7, 12.5), (inset + 7, 27.5), (1.2, 31.5)]
    d2 = np.full(x.shape, 99.)
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        u, v = bx - ax, by - ay
        d2 = np.minimum(d2, (v * (x - ax) - u * (y - ay)) / np.hypot(u, v) * -1)
    if d2.max() < 0 or d2[np.hypot(x - inset - 3, y - 20) < 1].mean() < 0:
        d2 = np.full(x.shape, 99.)
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            u, v = bx - ax, by - ay
            d2 = np.minimum(d2, (v * (x - ax) - u * (y - ay)) / np.hypot(u, v))
    k = 5.0
    e = np.maximum(k - abs(d1 - d2), 0) / k
    d = np.maximum(d1, d2) + e * e * k / 4
    gy, gx = np.gradient(-d * P)
    n = np.maximum(np.hypot(gx, gy), .3)
    rim = 3.1
    gold = frame_gold(x, y, w, d * 5 / rim, gx / n, gy / n)
    stone = np.array(Image.open(DEST / "stone_big.png").convert("RGB"), float)
    face = stone[(y * 3).astype(int) % stone.shape[0], (x * 3).astype(int) % stone.shape[1]]
    face = face * (1 - shade(np.maximum(d - rim, 0)))[..., None]
    write("speech", mix(gold, face, edge(d - rim, -.35)), edge(d, .1))
    # the health tube's marks: its own rim swelling inward from above and below. 9 pt wide, the tube's height
    P = 4
    x, y = plane(9, 18)
    rim = 2.7 + 2.5 * np.exp(-((x - 4.5) / 1.35) ** 2)
    d = np.minimum(y, 18 - y)
    slope = -(rim - 2.7) * 2 * (x - 4.5) / 1.35 ** 2 * np.clip(d / rim, 0, 1)
    n = np.hypot(slope, 1)
    gold = frame_gold(x + 60, y, 100, d * 5 / rim, -slope / n, np.sign(y - 9) / n)
    seam = np.clip(1 - abs(d - rim) / .9, 0, 1) * (d > rim) * .5
    side = np.clip((4.5 - abs(x - 4.5)) / 1.2, 0, 1)
    body = np.clip((rim - d) * P + .5, 0, 1)
    write("bar_mark", gold * body[..., None], np.maximum(body, seam) * side)
    P = 3


def tab_glow():
    # The awards' bookmarks: the foot bar's stone and metal, theirs the shape. And the light round one
    # The light round an awards' bookmark with something to claim: its own outline, spread (24.12; it was a square one).
    global DEST, NOW, P
    from PIL import ImageFilter
    folder, pad = DEST.parents[2] / "awards", 56
    if not (folder / "tab.png").exists():
        folder = Path(__file__).resolve().parents[2] / "godot/assets/awards"
    was, DEST, P = (DEST, NOW), folder, 4
    NOW = "calm_dim"
    button("dark", [63, 64, 66], [25, 24, 24], 85, 58, 72, "tab", bookmark, False)
    NOW = "calm"
    button("dark", [134, 97, 56], [58, 39, 24], 85, 58, 72, "tab_on", bookmark, False)
    (DEST, NOW), P = was, 3
    a = Image.open(folder / "tab.png").getchannel("A")
    mask = Image.new("L", (a.width + pad * 2, a.height + pad * 2))
    mask.paste(a.point(lambda v: 255 if v > 90 else 0), (pad, pad))
    near = np.array(mask.filter(ImageFilter.GaussianBlur(9)), float) / 255
    far = np.array(mask.filter(ImageFilter.GaussianBlur(22)), float) / 255
    light = np.clip(1.15 * near, 0, 1) * .5 + np.clip(1.5 * far, 0, 1) * .5
    out = np.dstack([np.full(light.shape, v) for v in (255, 255, 255)] + [np.clip(light, 0, 1) * 255])
    Image.fromarray(out.astype("uint8")).save(folder / "tab_glow.png", optimize=True)


def gem():
    # A cut stone's sign on its tile, beside the heart and of its gold: a brilliant from the side, its facets set apart by
    # light and thin dark seams. The heart's cell and size.
    k = 1.32
    x, y = plane(36, 36)
    x, y = (x - 18) / k, (y - 18) / k
    girdle, table = -1.9, -5.0
    crown = [(-6.7, girdle), (-3.6, table), (3.6, table), (6.7, girdle)]
    faces = [([crown[0], crown[1], (-2.6, girdle)], .84), ([crown[1], (0, table), (-2.6, girdle)], 1.0),
             ([(0, table), (2.6, girdle), (-2.6, girdle)], .9), ([(0, table), crown[2], (2.6, girdle)], .8),
             ([crown[2], crown[3], (2.6, girdle)], .7), ([crown[0], (-2.6, girdle), (0, 6)], .92),
             ([(-2.6, girdle), (2.6, girdle), (0, 6)], .78), ([(2.6, girdle), crown[3], (0, 6)], .62)]
    rgb, cover, seam = np.zeros((*x.shape, 3)), np.full(x.shape, -99.), np.full(x.shape, 99.)
    for pts, light in faces:
        d = np.full(x.shape, 99.)
        for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
            u, v = bx - ax, by - ay
            d = np.minimum(d, (u * (y - ay) - v * (x - ax)) / np.hypot(u, v))
        if d.max() < 0 or d.max() > 98:
            continue
        rgb = np.where((d > cover)[..., None], ramp(np.clip(light + .05 * -y / 6, 0, 1.17), "gold"), rgb)
        seam = np.where(d > cover, d, seam)
        cover = np.maximum(cover, d)
    whole = np.full(x.shape, 99.)
    for (ax, ay), (bx, by) in zip(crown + [(0, 6)], crown[1:] + [(0, 6), crown[0]]):
        u, v = bx - ax, by - ay
        whole = np.minimum(whole, (u * (y - ay) - v * (x - ax)) / np.hypot(u, v))
    inner = np.where(whole > .5, np.clip((.24 - seam) * k * P + .5, 0, 1), 0)
    write("gem", mix(rgb, [104, 76, 40], .8 * inner), edge((whole + .1) * k))


def ground():
    # The screens' background (inventory, atlas, mines): the dark button's own stone, 2.6 times as coarse, low and even.
    p, k, con = 3, 2.6, .62
    yy, xx = np.mgrid[0:844 * p, 0:390 * p]
    x, y = (xx + .5) / p / k, (yy + .5) / p / k
    rng = np.random.default_rng(31)
    u = x + .56 * y
    v = y + .24 * x + 1.4 * noise(rng, x, y, 7) + .36 * noise(rng, x, y, 1.5)
    bed, grain, chips = noise(rng, u, v * 1.9, 17), noise(rng, u, v * 1.5, 4), noise(rng, x, y, .83)
    vein = bed + .26 * grain + .068 * chips
    relief = 5 * bed + 4 * grain + 4.2 * chips + 4 * rng.normal(size=x.shape)
    relief += 19 * bell(vein, .4, .044) - 16 * bell(vein, .32, .068) + 12 * bell(vein, .59, .037)
    relief += 32 * bell(vein, .74, .034) * np.clip(grain, 0, 1)
    broad = 1 + .16 * noise(rng, x * k, y * k, 120)
    im = np.array([31.7, 31.3, 31.7]) * broad[..., None] + (relief * con)[..., None]
    Image.fromarray(np.clip(im, 0, 255).astype("uint8")).save(DEST / "stone_big.png", optimize=True)


if __name__ == "__main__":
    KIT = DEST.parent
    for NOW in sys.argv[1:] or ["bronze", "silver", "rose", "gold", "temper"]:
        DEST = KIT / "find" / NOW
        DEST.mkdir(parents=True, exist_ok=True)
        frame()
        divider()
        controls()
        underline()
        fitting("note", 341, 97, 3.0, 9, 3.0, "hollow", flat=True)     # a note over the card, in its metal (RecordRibbon.tell)
        button("gold", [225, 190, 129], [165, 126, 70], 43)
        button("green", [35, 112, 78], [11, 48, 36], 47)
        button("dark", [63, 64, 66], [25, 24, 24], 54)
        button("ruby", [135, 47, 54], [65, 17, 26], 65)
    if sys.argv[1:]: sys.exit()      # only the metals named
    # every other window and button of the game: calm gold (Kit)
    NOW, DEST = "calm", KIT
    window()
    for name, high, low, seed in [("gold", [225, 190, 129], [165, 126, 70], 43), ("green", [35, 112, 78], [11, 48, 36], 47),
                                  ("dark", [63, 64, 66], [25, 24, 24], 54), ("ruby", [135, 47, 54], [65, 17, 26], 65)]:
        button(name, high, low, seed, 220, 52, "btn_" + name)
    button("dark", [63, 64, 66], [25, 24, 24], 31, 46, 46, "sq_dark")
    button("gold", [225, 190, 129], [165, 126, 70], 32, 46, 46, "sq_gold")
    fitting("card", 286, 277, 3.4, 10, 3.1, "hollow")
    tabs("tab_on", "tile")
    fitting("capsule", 456, 122, 3.2, 60, 3.0, "hollow", flat=True)
    fitting("title", 341, 97, 3.0, 9, 3.0, "hollow", flat=True)
    fitting("ring", 279, 280, 3.4, 99, 4.6, "stone")
    fitting("../../awards/niche", 274, 275, 3.4, 12, 3.2, "stone")     # what an award collects (Awards._niche)
    fitting("ring_hollow", 279, 280, 3.4, 99, 4.6, "ring")
    NOW = "calm_dim"
    tabs("tab")
    glyphs()
    gem_sockets()
    ground()
    NOW = "calm"
    health()
    speech()
    NOW = "gold"
    gem()
    tab_glow()
