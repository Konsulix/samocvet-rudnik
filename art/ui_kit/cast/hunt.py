"""The hunt's ribbon (HuntRibbon): the cast signs of cast/hunt on the atlas's own discs (art/astra/medals.py)  ->  godot/assets/ui/hunt"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "astra"))
import medals
OUT = HERE.parents[2] / "godot/assets/ui/hunt"
ICONS = HERE.parents[2] / "godot/assets/ui/kit/icons"


def dim(im, k):
    a = np.asarray(im.convert("RGBA"), float)
    grey = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (a[..., :3] * .6 + grey * .4) * k
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def disc(px, pt):
    n = px * 2
    x, y, gold, deep, alpha = medals.disc(n, pt, 2.0, 1.0)
    face = medals.slate(x, y) * (1 - medals.kit.shade(np.maximum(deep, 0)))[..., None]
    rgb = medals.mix(gold, face, medals.edge(deep, -.12))
    im = Image.fromarray(np.clip(np.dstack([rgb, np.asarray(alpha) * 255]), 0, 255).astype("uint8"))
    return im.resize((px, px), Image.LANCZOS)


def medal(sign, px, height, fill):
    im = Image.new("RGBA", (px, height))
    im.alpha_composite(disc(px, px / 3))
    s = Image.open(HERE / "hunt" / (sign + ".png")).convert("RGBA")
    k = px * fill / np.hypot(*s.size)
    s = s.resize((round(s.width * k), round(s.height * k)), Image.LANCZOS)
    at = ((px - s.width) // 2, (px - s.height) // 2)
    shade = Image.new("RGBA", im.size)
    shade.paste((0, 0, 0, 150), (at[0] + 2, at[1] + 4), s.getchannel("A").point(lambda v: v * 6 // 10))
    im.alpha_composite(shade)
    im.alpha_composite(s, at)
    return im


for sign, fill in (("glass", .76), ("ink", .8), ("tentacle", .78), ("wheel", .98), ("whirl", .98)):
    m = medal(sign, 158, 160, fill)
    m.save(OUT / f"lv_{sign}_next.png")
    dim(m, .5).save(OUT / f"lv_{sign}_dark.png")
    won = medal(sign, 158, 173, fill)
    tick = Image.open(ICONS / "check.png").convert("RGBA")
    tick.thumbnail((66, 66), Image.LANCZOS)
    won.alpha_composite(tick, (92, 173 - tick.height))
    won.save(OUT / f"lv_{sign}_won.png")
m = medal("skull", 218, 251, .84)
m.save(OUT / "boss_next.png")
dim(m, .5).save(OUT / "boss_dark.png")
f = Image.open(HERE / "hunt/flag.png").convert("RGBA")
f.thumbnail((200, 134), Image.LANCZOS)
f.save(OUT / "flag_gold.png")
dim(f, .55).save(OUT / "flag_dark.png")
b = Image.open(HERE / "hunt/badge.png").convert("RGBA")
b.thumbnail((120, 120), Image.LANCZOS)
b.save(OUT / "badge.png")
