"""The grave app icons (gen2.sh grave) are too dark on a phone: more light on the brass and the garnet, the shell nearer, the ground kept.
py app_grade.py <in.png> <out.png> [light 1.0]"""
import sys
import numpy as np
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB").resize((1024, 1024), Image.LANCZOS)
k = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
a = np.asarray(im, float) / 255
top = a.max(-1)
ys, xs = np.nonzero(top > .16)
x0, x1, y0, y1 = (np.percentile(v, q) for v, q in ((xs, .5), (xs, 99.5), (ys, .5), (ys, 99.5)))
side = max(x1 - x0, y1 - y0) / .77
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
box = [cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2]
if box[0] < 0 or box[1] < 0 or box[2] > 1024 or box[3] > 1024:          # never past the picture
    side = 2 * min(cx, cy, 1024 - cx, 1024 - cy); box = [cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2]
a = np.asarray(im.resize((1024, 1024), Image.LANCZOS, box=box), float) / 255
r, g, b = a.transpose(2, 0, 1)
red = np.clip((r - 2.1 * np.maximum(g, b)) / .08, 0, 1)
top = np.maximum(a.max(-1), 1e-4)
obj = np.clip((top - .05) / .07, 0, 1)
new = 1 - (1 - top) ** (1.75 * k)                                          # brass
rub = 1 - (1 - top) ** (2.7 * k)                                           # garnet, which was nearly black
goal = new * (1 - red) + np.minimum(rub, .86) * red
gain = 1 + (goal / top - 1) * obj
out = a * gain[..., None]
yy, xx = np.indices(top.shape) / 1023
ground = np.exp(-((xx - .42) ** 2 + (yy - .4) ** 2) / .16)[..., None] * np.array([.075, .072, .078]) * (1 - obj)[..., None]
Image.fromarray((np.clip(out + ground, 0, 1) * 255 + .5).astype("uint8")).save(sys.argv[2], optimize=True)
