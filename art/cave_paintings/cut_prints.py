# Cut the sheet of hand and paw prints (3 x 3 on magenta) into prints with alpha, the pigment unmixed from the magenta
# by its blue (the stencils' empty hands, drawn white, come out empty too): py art/cave_paintings/cut_prints.py <sheet> <out>
import sys, os
import numpy as np
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
H, W = im.shape[:2]
M = np.median(np.concatenate([im[:10].reshape(-1, 3), im[-10:].reshape(-1, 3)]), axis=0)
PB = 22.0
a = np.clip((M[2] - im[..., 2]) / (M[2] - PB), 0.0, 1.0)
a = np.where(a < 0.08, 0.0, a)
P = (im - (1.0 - a[..., None]) * M) / np.maximum(a[..., None], 1e-3)
P = np.clip(P, 0, 255)
P[..., 1] = np.minimum(P[..., 1], P[..., 0] * 0.32 + 12.0)
P[..., 2] = np.minimum(P[..., 2], P[..., 1] * 0.9 + 10.0)
rgba = np.dstack([P * 0.85, np.power(a, 0.75) * 255]).astype(np.uint8)
names = ["stencil_0", "stencil_1", "stencil_2", "print_0", "print_1", "stencil_soot", "paw_0", "paw_1", "paw_2"]
os.makedirs(out, exist_ok=True)
for i, n in enumerate(names):
	x0, y0 = (i % 3) * W // 3, (i // 3) * H // 3
	x1, y1 = x0 + W // 3, y0 + H // 3
	cell = a[y0:y1, x0:x1].copy()
	# (claw tips of the row below cut into the cell's foot: only the tallest run of inked rows is kept)
	rows_ = (cell > 0.12).any(1)
	best, cur, gap, start = (0, 0), None, 0, 0
	for k, v in enumerate(list(rows_) + [False] * 12):
		if v:
			if cur is None: start = k
			cur = k; gap = 0
		elif cur is not None:
			gap += 1
			if gap > 10:
				if cur - start > best[1] - best[0]: best = (start, cur + 1)
				cur = None
	keep = np.zeros_like(rows_); keep[best[0]:best[1]] = True
	cell[~keep] = 0.0
	rgba[y0:y1, x0:x1][~keep, :, 3] = 0
	ys, xs = np.where(cell > 0.12)
	bx0, bx1 = max(0, xs.min() - 6), min(x1 - x0, xs.max() + 7)
	by0, by1 = max(0, ys.min() - 6), min(y1 - y0, ys.max() + 7)
	# (square, the print in its middle: it is turned on the wall)
	side = max(bx1 - bx0, by1 - by0)
	img = Image.new("RGBA", (side, side), (0, 0, 0, 0))
	piece = Image.fromarray(rgba[y0 + by0:y0 + by1, x0 + bx0:x0 + bx1])
	img.paste(piece, ((side - piece.width) // 2, (side - piece.height) // 2))
	img.save(f"{out}/{n}.png")
print("ok", W, H)
