"""Cuts the cast icons' sheets (gen.sh) into the game:  py art/ui_kit/cast/cut.py <signs|nav|nav_colour|ores> <sheet.png> <out folder>
The magenta is unmixed from the edges; the brass takes the frames' own metal (find_frame.METALS calm) with a livelier light."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "astra"))
import find_frame as kit

SETS = {"signs": (4, 2, ["play", "check", "alert", "pencil", "lock", "heart", "pick", "hand"]),
        "nav": (3, 2, ["map", "mine", "collection", "equipment", "build"]),
        "ores": (4, 3, ["coin", "iron", "gold", "copper", "ammonite", "sulphur", "coal", "silver", "bone", "flint"])}
SETS["hunt"] = (4, 2, ["glass", "ink", "tentacle", "wheel", "whirl", "skull", "flag", "badge"])
SETS["nav_colour"] = SETS["nav"]
SIZE = 240
cols, rows, names = SETS[sys.argv[1]]
im = np.asarray(Image.open(sys.argv[2]).convert("RGB"), float) / 255
out = Path(sys.argv[3])
r, g, b = im.transpose(2, 0, 1)
a = 1 - np.clip((np.minimum(r, b) - g - .12) / .62, 0, 1)
fg = np.clip((im - (1 - a[..., None]) * [1, 0, 1]) / np.maximum(a, .05)[..., None], 0, 1)
# what the magenta still lends to the edge
spill = np.clip(np.minimum(fg[..., 0], fg[..., 2]) - fg[..., 1], 0, 1) * (a < .98)
fg[..., 0] -= spill * .7
fg[..., 2] -= spill
h, w = a.shape


def cuts(fill, n):
    """Where the sheet parts: the emptiest line near each even share (GPT's rows wander)"""
    size, out = len(fill), [0]
    for k in range(1, n):
        near = np.arange(size * k // n - size // n // 5, size * k // n + size // n // 5)
        low = near[fill[near] <= fill[near].min() + 1e-6]
        out.append(int(low[np.argmin(abs(low - size * k / n))]))
    return out + [size]


Y, X = cuts((a > .3).sum(1), rows), cuts((a > .3).sum(0), cols)
for i, name in enumerate(names):
    y0, y1, x0, x1 = Y[i // cols], Y[i // cols + 1], X[i % cols], X[i % cols + 1]
    c, m = fg[y0:y1, x0:x1], a[y0:y1, x0:x1]
    ys, xs = np.nonzero(m > .3)
    s = slice(max(ys.min() - 3, 0), ys.max() + 4), slice(max(xs.min() - 3, 0), xs.max() + 4)
    c, m = c[s], m[s]
    # brass: a warm hue of middling saturation (the ores keep their own colours, but for the coin)
    if sys.argv[1] != "ores" or name == "coin":
        hi, lo = c.max(-1), c.min(-1)
        sat = (hi - lo) / np.maximum(hi, .01)
        hue = (c[..., 1] - lo) / np.maximum(hi - lo, .01)          # 0 red .. 1 yellow, where red leads
        brass = np.clip((sat - .2) / .1, 0, 1) * np.clip((.78 - sat) / .1, 0, 1) * np.clip((hue - .42) / .1, 0, 1) * (c[..., 0] >= c[..., 1] - .01) * (c[..., 2] < c[..., 1])
        lum = c @ [.3, .59, .11]
        brass = brass * np.clip((lum - .06) / .06, 0, 1)            # the dark of a mine's mouth is not metal
        # GPT's own light, only stretched to the reach of the padlock's metal and put into the frames' colour
        part = brass * (m > .9)
        lo, mid, hi = (np.interp(q, np.cumsum(np.histogram(lum, 256, (0, 1), weights=part)[0]) / max(part.sum(), 1), np.arange(256) / 255) for q in (.03, .5, .985))
        light = np.interp(lum, [0, lo, mid, hi, 1], [0, .22, .67, 1.12, 1.2])
        c = c + (kit.ramp(light, "calm") / 255 - c) * (brass * .85)[..., None]
    if name == "lock":             # the keyhole is a dark hole, not a window
        n, k = m.shape
        hole = np.zeros_like(m); hole[int(n * .5):int(n * .9), int(k * .3):int(k * .7)] = 1
        c = c * np.where(hole > 0, m, 1)[..., None] + np.where(hole > 0, 1 - m, 0)[..., None] * [.05, .045, .04]
        m = np.maximum(m, hole)
    if name == "coal":             # black on a dark capsule
        c = np.clip(c, 0, 1) ** .78
    pic = Image.fromarray((np.dstack([np.clip(c, 0, 1), m]) * 255 + .5).astype("uint8"))
    pic.thumbnail((SIZE, SIZE), Image.LANCZOS)
    pic.save(out / (name + ".png"), optimize=True)
    print(name, pic.size)
