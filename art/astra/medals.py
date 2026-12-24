"""Bake the mine and atlas medallions. Run with py art/astra/medals.py."""
from functools import lru_cache
from io import BytesIO
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import find_frame as kit
from find_frame import bell, edge, mix, noise


ATLAS = kit.DEST.parents[2] / "atlas"
STONE = kit.DEST.parent / "stone_big.png"     # (24.12: the slate is gone from the interface)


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
    stone = np.array(Image.open(STONE).convert("RGB"), float)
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


def question(x, y, stone):
    """A mine reached whose boss is still unknown (24.12, the owner: the bare slate looked like something missing): the
    interface's own "?" cast in the lock's metal, as tall as the lock."""
    font = ImageFont.truetype(str(ROOT / "godot/assets/fonts/NunitoSans.ttf"), 1000)
    axes = [a["default"] for a in font.get_variation_axes()]
    for i, a in enumerate(font.get_variation_axes()):
        if a["name"] in (b"Weight", "Weight"): axes[i] = 900
    font.set_variation_by_axes(axes)
    box = font.getbbox("?")
    pic = Image.new("L", (box[2] - box[0] + 40, box[3] - box[1] + 40))
    ImageDraw.Draw(pic).text((20 - box[0], 20 - box[1]), "?", 255, font)
    ink = np.asarray(pic) > 127
    k = 36 / (box[3] - box[1])                     # points per glyph pixel
    rim = ink & ~(np.roll(ink, 1, 0) & np.roll(ink, -1, 0) & np.roll(ink, 1, 1) & np.roll(ink, -1, 1))
    ry, rx = np.nonzero(rim)
    rx, ry = (rx + .5 - ink.shape[1] / 2) * k, (ry + .5 - ink.shape[0] / 2) * k
    d = np.full(x.shape, 1e9)
    for part in np.array_split(np.arange(len(rx)), max(1, len(rx) // 200)):
        d = np.minimum(d, np.min((x[..., None] - rx[part])**2 + (y[..., None] - ry[part])**2, -1))
    d = np.sqrt(d)
    i = np.clip((x / k + ink.shape[1] / 2).astype(int), 0, ink.shape[1] - 1)
    j = np.clip((y / k + ink.shape[0] / 2).astype(int), 0, ink.shape[0] - 1)
    inside = ink[j, i] & (abs(x) < ink.shape[1] * k / 2) & (abs(y) < ink.shape[0] * k / 2)
    d = np.where(inside, d, -d)
    rng = np.random.default_rng(17)
    grain = (.013 * rng.normal(size=x.shape) + .014 * noise(rng, x, y, 1.1) + .012 * noise(rng, x*.15, y, .46))
    gy, gx = np.gradient(d * kit.P)
    key = .58*gx + .815*gy                         # towards the light where the edge falls to the upper left
    ref = x + .47*y
    light = .46 - .0045*y - .0025*x + .17*bell(ref, -6, 8) + .085*bell(ref, 16, 5) + grain
    light += (.065 + .35*key)*bell(d, .8, .83) + .13*bell(d, .38, .32)
    shade = .64 * np.clip(1 + (d - .9*gy - .4*gx) / 2, 0, 1)
    stone = stone * (1 - shade)[..., None]
    return mix(stone, kit.metal(light), edge(d))


# Read the reliefs from the artwork before the refit, never from a previous bake.
# The same unmodified originals work for both the banner and the atlas.
BASE = "077316256d7d2d3084a6e7b89276d0e97ef8168c"
ROOT = Path(__file__).resolve().parents[2]
# Scale and vertical offset (pixels) on the banner and under the atlas rubies.
BOSSES = {
    "poloz": ((1.17, 0), (1.065, 13)),
    "mistress": ((1.15, 0), (1.035, 14)),
    "kraken": ((1.135, 0), (1.0, 18)),
    "brontes": ((1.15, 0), (1.055, 13)),
    "apprentice": ((1.14, 1), (1.055, 13)),
    "shubin": ((1.09, 8),),
}


@lru_cache(None)
def original(name):
    path = (ATLAS / (name + ".png")).relative_to(ROOT).as_posix()
    data = subprocess.check_output(["git", "cat-file", "blob", f"{BASE}:{path}"], cwd=ROOT)
    return Image.open(BytesIO(data)).convert("RGB")


def smooth(t):
    t = np.clip(t, 0, 1)
    return t*t*(3 - 2*t)


def relief(name, board, x, y, stone):
    scale, offset = BOSSES[name][board]
    k = 1 / scale
    affine = (k, 0, 152 - 152*k, 0, k, 152 - (152 + offset)*k)
    # Only the atlas die has the entire tentacle below the trident.
    prefix = "board/" if name == "kraken" else ""
    src = original(prefix + "emblem_" + name).transform(
        (304, 304), Image.Transform.AFFINE, affine, Image.Resampling.BICUBIC)
    rgb = np.asarray(src, float)
    r, g, b = rgb.transpose(2, 0, 1)
    u, v = x * kit.P * k, (y * kit.P - offset) * k
    # Transfer the die's grain and highlights to the frame's gold. Keep the
    # stone in the gaps cool and let the kit's slate show through the field.
    value = .58*r + .39*g + .03*b
    light = np.interp(value, [0, 16, 34, 60, 90, 120, 165, 200, 234, 255],
                       [0, .015, .105, .26, .41, .56, .76, .94, 1.14, 1.22])
    gilt = kit.metal(light) * (.54 + .46*smooth(value/44))[..., None]
    metal = np.maximum(smooth((.50*r - b + .55*(.76*r - g)) / (.23*r + 5)),
                       smooth((value-140)/42))
    base = stone*.79 + .21*value[..., None]
    base *= (.31 + .69*smooth(value/32))[..., None]
    art = mix(base, gilt, metal)
    # The small olive glint in the serpent's eye.
    if name == "poloz":
        eye = bell(u, -32, 6.5) * bell(v, -85, 4)
        art = mix(art, rgb * [1.06, 1.32, 1.18], eye)
    elif name == "mistress":
        # Malachite, emerald inlays and the lizard's eye.
        green = smooth((g-r+1)/10) * smooth((g-b+2)/14)
        art = mix(art, rgb * [.92, 1.18, 1.26] + [1, 4, 6], green)
    elif name == "kraken":
        # Cool reflections on the slate behind the three points. Soften the
        # distant spray at the left, especially at the size of an atlas tab.
        spray = smooth((-u - 56)/17) * smooth((-v - 23)/21)
        water = (1 - smooth((value - 42)/48)) * (1 - metal)
        art = mix(art, stone, .88 * spray)
        art += (water * bell(v, -25, 92))[..., None] * [-5, 5, 11]
    elif name == "brontes":
        # Violet enamel and a warm reflection of the forge in the eye.
        bolt = smooth((b - g - 3)/16) * smooth((b - .52*r)/15)
        art = mix(art, rgb * [1.32, 1.24, 1.5] + [15, 7, 28], bolt)
        iris = smooth((17.5 - np.hypot(u + 2.5, v + 56.5))/3)
        art = mix(art, rgb * [1.37, 1.09, .86], iris * .83)
    elif name == "apprentice":
        # Pick out the four independently cut lozenges in the broken heart.
        a = abs(u + .7)
        dx, dy = a - 42.8, v + 7.5
        upper = abs(dx-dy)/27.7 + abs(dx+dy)/12.1
        dx, dy = a - 29.5, v - 50.5
        lower = abs(dx+dy)/26.9 + abs(dx-dy)/11.2
        inlay = smooth((1.12 - np.minimum(upper, lower))/.22)
        art = mix(art, rgb * [1.13, 1.24, 1.24], inlay)
        glass = smooth((19 - abs(u + .8))/4) * smooth((15 - abs(v + 63))/3)
        art = mix(art, rgb * [1.2, 1.08, .78], glass)
        art += bell(np.hypot(u + .8, v + 60), 0, 17)[..., None] * [44, 21, 4]
    elif name == "shubin":
        # The canary and the wisps of mine gas behind the bars.
        head = np.hypot((u-25)/17, (v+19)/16)
        body = np.hypot((u-8)/35, (v + .69*u - 1)/23)
        tail = np.maximum(abs(v + .81*u - 2)/7, abs(u+31)/30)
        bird = smooth((1.13 - np.minimum(np.minimum(head, body), tail))/.21)
        bars = smooth((abs(u)-1.9)/1.2) * smooth((abs(u+25)-1.8)/1.6)
        bars *= smooth((abs(u+51.5)-1.9)/1.2)
        art = mix(art, rgb * [1.08, 1.07, .88] + [3, 1, 18],
                  .86 * bird * bars * smooth((r-28)/50))
        gas = smooth((g - .8*r)/(.13*r+2)) * smooth((r-28)/39) * smooth((.87*g-b)/15)
        left = smooth(-u/9) * smooth((v+43)/8) * smooth((34-v)/10)
        right = smooth(u/10) * smooth((-v-40)/8)
        gas *= (left + right) * smooth((225-r)/46)
        art = mix(art, rgb * [.84, 1.15, 1.28] + [5, 6, 9], gas)
    # Stop inside the old ring. Fade out the old contact shadow, masking the
    # four stud heads independently so a relief can reach into the diagonals.
    radius = np.hypot(u, v)
    if name == "kraken":
        mask = smooth((120 - radius)/3)
    else:
        stud = np.hypot(np.maximum(abs(u), abs(v)) - 130, np.minimum(abs(u), abs(v)))
        mask = smooth((115 - radius)/4) * smooth((stud - 20)/3)
    if name == "shubin":
        hook = smooth((18-abs(u))/3) * smooth((-v-87)/5)
        mask = np.maximum(mask, hook * smooth((v+116)/2))
    if name == "apprentice":
        # The lamp's handle passed through the old stud. Keep just the handle.
        handle = smooth((14-abs(u+1))/2) * smooth((-v-90)/5)
        mask = np.maximum(mask, handle * smooth((v + (114 if board else 118))/1.5))
    mask *= 1 - smooth((radius - 99)/16) * (1 - smooth((value-24)/38))
    return mix(stone, art, mask)


def emblem(name):
    x, y, gold, deep, alpha = disc(304, 78, 3.6, 1.35)
    stone = slate(x, y)
    # Shubin has a single original shared by AtlasBoard and the mine banner.
    folders = (ATLAS,) if name == "shubin" else (ATLAS, ATLAS / "board")
    for folder in folders:
        face = stone
        if name == "lock":
            face = lock(x, y, stone)
        elif name == "empty":
            face = question(x, y, stone)
        elif name in BOSSES:
            face = relief(name, folder != ATLAS, x, y, stone)
        face = face * (1 - kit.shade(np.maximum(deep, 0)))[..., None]
        kit.DEST = folder
        kit.write("emblem_" + name, mix(gold, face, edge(deep, -.16)), alpha)


def setting():
    # AtlasBoard draws this at a quarter of the medal's width. The empty
    # seat and all three rose cuts have exactly the same footprint and lip.
    x, y, gold, deep, alpha = disc(128, 19.5, 1.65, 1.65)
    kit.DEST = ATLAS / "board"
    seat = slate(x * 3, y * 3) * .79
    reflection = bell(deep, .94, 1.27) * smooth((y + .7*x)/6)
    seat += reflection[..., None] * [29, 25, 19]
    shade = kit.shade(np.maximum(deep, 0) * 2.6)
    seat *= (1 - shade)[..., None]
    kit.write("socket", mix(gold, seat, edge(deep, -.08)), alpha)

    for cut, count in enumerate([8, 6, 12], 1):
        name = f"ruby_{cut}"
        # Retain the facets and flash at the centre, where ruby_glint expects
        # them. The outer facets replace the old setting below the four studs.
        src = original("board/" + name).transform(
            (128, 128), Image.Transform.AFFINE, (.98, 0, 1.28, 0, .98, 1.28),
            Image.Resampling.BICUBIC)
        face = np.asarray(src, float) * [1.035, .96, 1.12] + [4, 1, 8]
        # Light coming back up through the pavilion on the side opposite the key.
        t = np.arctan2(x, -y) * count / (2*np.pi)
        slope = abs(t % 1 - .5) * 2
        bounce = smooth((.75*x + y + 1)/6) * bell(deep, 1.2, 1.86)
        face += (bounce * (.44 + .56*slope))[..., None] * [114, 7, 29]
        # A second set of cuts around the girdle. Their tips alternate with
        # the ridges on the crown, catching short reflections of the light.
        bevel = 1.34 - .69*slope - deep
        side = (np.floor(2*t) + .5) * np.pi / count
        ref = .56 + .30*np.cos(2*side + .83) + .27*np.sin(3*side - .7)
        facets = mix([66, 0, 10], [248, 20, 46], ref + .18*bounce - .09*slope)
        facets += (bell(bevel, .05, .11) * ref)[..., None] * [89, 84, 79]
        face = mix(face, facets, smooth((bevel+.17)/.39))
        gleam = bell(x, -3.1, .34) * bell(y, -3.7, 1.06) + bell(x, -3.1, 1.05) * bell(y, -3.7, .33)
        face += gleam[..., None] * [83, 146, 115]
        face *= (1 - .72*shade)[..., None]
        kit.write(name, mix(gold, face, edge(deep, -.08)), alpha)


if __name__ == "__main__":
    for name in ("empty", "lock", *BOSSES):
        emblem(name)
    setting()
