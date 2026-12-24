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
for i, name in enumerate(names):
    y0, y1, x0, x1 = i // cols * h // rows, (i // cols + 1) * h // rows, i % cols * w // cols, (i % cols + 1) * w // cols
    c, m = fg[y0:y1, x0:x1], a[y0:y1, x0:x1]
    ys, xs = np.nonzero(m > .3)
    s = slice(ys.min() - 3, ys.max() + 4), slice(xs.min() - 3, xs.max() + 4)
    c, m = c[s], m[s]
    # brass: a warm hue of middling saturation (the ores keep their own colours, but for the coin)
    if sys.argv[1] != "ores" or name == "coin":
        hi, lo = c.max(-1), c.min(-1)
        sat = (hi - lo) / np.maximum(hi, .01)
        hue = (c[..., 1] - lo) / np.maximum(hi - lo, .01)          # 0 red .. 1 yellow, where red leads
        brass = np.clip((sat - .2) / .1, 0, 1) * np.clip((.78 - sat) / .1, 0, 1) * np.clip((hue - .42) / .1, 0, 1) * (c[..., 0] >= c[..., 1] - .01) * (c[..., 2] < c[..., 1])
        lum = c @ [.3, .59, .11]
        yy, xx = np.indices(lum.shape) / max(lum.shape)
        light = .60 + 1.42 * (lum - .57) + .13 * (.5 - yy) + .06 * (.5 - xx) + .10 * np.exp(-((xx + .47 * yy - .42) / .13)**2)
        c = c + (kit.ramp(np.clip(light, 0, 1.12), "calm") / 255 - c) * (brass * .92)[..., None]
    if name == "check":            # its green stone is read at 15 points: as light as a green button's face
        green = np.clip((c[..., 1] - c[..., 0]) / .08, 0, 1)[..., None]
        c = c + (np.clip(c * [1.5, 1.75, 1.6] + [.02, .07, .03], 0, 1) - c) * green
    if name == "coal":             # black on a dark capsule
        c = np.clip(c, 0, 1) ** .78
    pic = Image.fromarray((np.dstack([np.clip(c, 0, 1), m]) * 255 + .5).astype("uint8"))
    pic.thumbnail((SIZE, SIZE), Image.LANCZOS)
    pic.save(out / (name + ".png"), optimize=True)
    print(name, pic.size)
