# Cut the GPT sheet of cave paintings (4 x 3 on magenta) into figures with alpha: the pigment is unmixed from the
# magenta by the blue channel (ochre and charcoal hold almost no blue; the pink washes are pigment thinned over it).
# py art/cave_paintings/cut.py <sheet> <out dir>
import sys, json
import numpy as np
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
H, W = im.shape[:2]
M = np.median(np.concatenate([im[:12].reshape(-1, 3), im[-12:].reshape(-1, 3)]), axis=0)
PB = 22.0
a = np.clip((M[2] - im[..., 2]) / (M[2] - PB), 0.0, 1.0)
a = np.where(a < 0.06, 0.0, a)
P = (im - (1.0 - a[..., None]) * M) / np.maximum(a[..., None], 1e-3)
P = np.clip(P, 0, 255)
# (thin pink wash came out yellow-green — magenta holds almost no green, the division blew it up: pigment is ochre or
# charcoal, its green never above its red's share)
P[..., 1] = np.minimum(P[..., 1], P[..., 0] * 0.32 + 12.0)
P[..., 2] = np.minimum(P[..., 2], P[..., 1] * 0.9 + 10.0)
rgba = np.dstack([P, a * 255]).astype(np.uint8)
names = ["bear_walk", "bear_walk2", "bear_stand", "lion_head", "bison", "horse", "lions", "reindeer",
		 "hunters", "dots", "claws", "mammoth"]
meta = {}
cw, ch = W / 4, H / 3
for i, n in enumerate(names):
	x0, y0 = int((i % 4) * cw), int((i // 4) * ch)
	x1, y1 = int(x0 + cw), int(y0 + ch)
	cell = a[y0:y1, x0:x1]
	ys, xs = np.where(cell > 0.15)
	bx0, bx1 = max(0, xs.min() - 6), min(x1 - x0, xs.max() + 7)
	by0, by1 = max(0, ys.min() - 6), min(y1 - y0, ys.max() + 7)
	img = Image.fromarray(rgba[y0 + by0:y0 + by1, x0 + bx0:x0 + bx1])
	img.save(f"{out}/paint_{n}.png")
	meta[n] = [img.width, img.height]
json.dump(meta, open(f"{out}/paintings.json", "w"), indent=1)
# preview over a rock colour
pv = Image.new("RGB", (W, H), (120, 85, 55))
pv.paste(Image.fromarray(rgba), (0, 0), Image.fromarray(rgba))
pv.save(src.rsplit(".", 1)[0] + "_preview.png")
print(meta)
