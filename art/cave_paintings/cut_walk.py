# Cut the walk-cycle sheets (4 x 2 frames on magenta, art/cave_paintings/walk/<name>_*.png) into frames of one size,
# standing on one ground line: py art/cave_paintings/cut_walk.py <sheet> <name> <out dir>
import sys, json, os
import numpy as np
from PIL import Image
src, name, out = sys.argv[1], sys.argv[2], sys.argv[3]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
H, W = im.shape[:2]
M = np.median(np.concatenate([im[:12].reshape(-1, 3), im[-12:].reshape(-1, 3)]), axis=0)
PB = 22.0
a = np.clip((M[2] - im[..., 2]) / (M[2] - PB), 0.0, 1.0)
a = np.where(a < 0.08, 0.0, a)
P = (im - (1.0 - a[..., None]) * M) / np.maximum(a[..., None], 1e-3)
P = np.clip(P, 0, 255)
P[..., 1] = np.minimum(P[..., 1], P[..., 0] * 0.32 + 12.0)
P[..., 2] = np.minimum(P[..., 2], P[..., 1] * 0.9 + 10.0)
# (the walk sheets came out paler than the first, much of them a pink wash — thin over the magenta; their pigment is
# thickened so they stand on the wall as the first sheet's do)
rgba = np.dstack([P * 0.82, np.power(a, 0.6) * 255]).astype(np.uint8)
solid = a > 0.15

def runs(mask1d):
	out, start = [], None
	for i, v in enumerate(mask1d):
		if v and start is None: start = i
		if not v and start is not None: out.append((start, i)); start = None
	if start is not None: out.append((start, len(mask1d)))
	return out

# the grid: the emptiest row near the middle splits the two rows, in each row the emptiest column near each quarter
# splits its four frames (the gaps between frames are not always the widest — spears, tusks, tails run close)
def emptiest(prof, centre, reach):
	lo, hi = max(0, centre - reach), min(len(prof), centre + reach)
	seg = prof[lo:hi]
	return lo + int(np.argmin(seg + np.abs(np.arange(lo, hi) - centre) * 1e-3))
rowp = solid.sum(1)
ym = emptiest(rowp, H // 2, H // 6)
boxes = []
for (y0, y1) in [(0, ym), (ym, H)]:
	colp = solid[y0:y1].sum(0)
	xs = [0] + [emptiest(colp, W * k // 4, W // 10) for k in (1, 2, 3)] + [W]
	for k in range(4):
		x0, x1 = xs[k], xs[k + 1]
		cell = solid[y0:y1, x0:x1].copy()
		# (a neighbour's spear tip or tail cut off at the cell's edge: only the widest run of inked columns is kept —
		# gaps of a few pixels bridged)
		cols_ = cell.any(0)
		best, cur, gap, start = (0, 0), None, 0, 0
		for i, v in enumerate(list(cols_) + [False] * 8):
			if v:
				if cur is None: start = i
				cur = i; gap = 0
			elif cur is not None:
				gap += 1
				if gap > 6:
					if cur - start > best[1] - best[0]: best = (start, cur + 1)
					cur = None
		keep = np.zeros_like(cols_)
		keep[best[0]:best[1]] = True
		cell &= keep[None, :]
		rgba[y0:y1, x0:x1][:, ~keep, 3] = 0
		yy = np.where(cell.any(1))[0]
		xx = np.where(cell.any(0))[0]
		boxes.append((x0 + xx.min(), y0 + yy.min(), x0 + xx.max() + 1, y0 + yy.max() + 1))
fw = max(b[2] - b[0] for b in boxes) + 8
fh = max(b[3] - b[1] for b in boxes) + 8
os.makedirs(out, exist_ok=True)
for i, (x0, y0, x1, y1) in enumerate(boxes):
	fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
	piece = Image.fromarray(rgba[y0:y1, x0:x1])
	# feet on the frame's floor, the body's middle on the frame's middle
	fr.paste(piece, ((fw - (x1 - x0)) // 2, fh - 4 - (y1 - y0)))
	fr.save(f"{out}/{name}_{i}.png")
print(name, len(boxes), "frames", fw, "x", fh)
