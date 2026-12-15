# From a scan's top view (plant_top.py) to the print the game lays on its own split rock (SpecFern): one RGB picture,
#   R where the plant is (the film, soft at its edge), G its relief (0.5 flat), B its own fine lines (veins, ribs, scars).
# The plant is told from its slab by being darker than the stone round it; paper labels, tape and paint are left out.
#   py plant_mask.py <top folder> <out folder> [names] [px]  -> <name>.png + prints.json (each one's aspect), and _sheet.png
import sys, os, json
import numpy as np
from PIL import Image, ImageFilter

TOP, OUT = sys.argv[1], sys.argv[2]
NAMES = sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] != "-" else ["fern", "eremopteris", "ginkgo", "redwood", "lepido", "calamites"]
PX = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
os.makedirs(OUT, exist_ok=True)

# per scan: how dark against its stone counts as plant (lo..hi of the darkening), and whether the whole object is the plant
# (a cast of a stem: Calamites)
# crop: the part of the scan to take [x0, y0, x1, y1] (0..1); out: polygons (0..1) left out — a shard of coal, a stain;
# bg: how wide the stone's own shading is taken (a fraction of the scan); warm: leave out yellow-brown stains
CFG = {
	"fern": {"lo": 0.12, "hi": 0.35},
	"eremopteris": {"lo": 0.06, "hi": 0.16, "bg": 0.03, "rim": 0.035, "crop": [0.0, 0.0, 0.7, 1.0]},
	"ginkgo": {"lo": 0.1, "hi": 0.3, "crop": [0.42, 0.12, 0.96, 0.86], "warm": True},
	"redwood": {"lo": 0.12, "hi": 0.34, "crop": [0.02, 0.33, 0.74, 0.86], "out": [[[0.44, 1.0], [0.725, 0.38], [0.85, 1.0]], [[0.0, 0.7], [0.12, 0.72], [0.15, 1.0], [0.0, 1.0]]]},
	"lepido": {"lo": 0.08, "hi": 0.26},
	"calamites": {"whole": True},
	# (16.12) drawn by GPT as photographs of real prints on plain grey stone (art/fossil_plants_gpt): the whole frame is stone
	"ginkgo_g": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.08},
	"annularia": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.06},
	"lepido_g": {"flat": True, "close": True, "lo": 0.14, "hi": 0.38, "bg": 0.12},
	"calamites_g": {"flat": True, "close": True, "lo": 0.14, "hi": 0.38, "bg": 0.12},
	"neuro": {"flat": True, "erode": 0.005, "lo": 0.14, "hi": 0.38, "bg": 0.1},
	"pecop": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.1},
	"meta": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.1},
	"annul2": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.1},
	"equi": {"flat": True, "lo": 0.14, "hi": 0.36, "bg": 0.1},
	"dfly": {"flat": True, "fine": True, "lo": 0.1, "hi": 0.3, "bg": 0.1},
	"fish": {"flat": True, "close": True, "lo": 0.12, "hi": 0.36, "bg": 0.1},
	"palm": {"flat": True, "lo": 0.14, "hi": 0.38, "bg": 0.1},
}


def _box(a, r, ax):
	# a box blur of radius r along one axis (edges held), by running sums
	r = int(r)
	if r < 1: return a
	n = a.shape[ax]
	p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in range(a.ndim)], mode="edge")
	c = np.cumsum(p, axis=ax, dtype=np.float64)
	hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=ax)
	lo = np.take(c, np.arange(0, n), axis=ax)
	return ((hi - lo) / (2 * r + 1)).astype(np.float32)


def blur(a, r):
	# three box blurs ~ a gaussian of sigma r
	a = a.astype(np.float32)
	b = max(1, int(round(r * 1.0)))
	for _ in range(3):
		a = _box(_box(a, b, 0), b, 1)
	return a


def mblur(a, m, r):
	# a blurred where m is, ignoring the rest
	return blur(a * m, r) / np.maximum(blur(m, r), 1e-4)


def dilate(m, r):
	return blur(m.astype(np.float32), r) > 0.02


def keep_big(m, frac):
	# only the pieces of mask m bigger than frac of the biggest (stone specks go, the plant stays): flood fill at 1/4 size
	from collections import deque
	sm = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((m.shape[1] // 4, m.shape[0] // 4), Image.BOX)) > 100
	H, W = sm.shape
	lab = np.zeros((H, W), np.int32)
	sizes = [0]
	for y0 in range(H):
		for x0 in range(W):
			if sm[y0, x0] and not lab[y0, x0]:
				n = len(sizes); sizes.append(0)
				q = deque([(y0, x0)]); lab[y0, x0] = n
				while q:
					y, x = q.popleft(); sizes[n] += 1
					for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
						if 0 <= yy < H and 0 <= xx < W and sm[yy, xx] and not lab[yy, xx]:
							lab[yy, xx] = n; q.append((yy, xx))
	big = max(sizes)
	ok = np.array([sz >= big * frac for sz in sizes]); ok[0] = False
	keep = Image.fromarray((ok[lab] * 255).astype(np.uint8)).resize((m.shape[1], m.shape[0]), Image.NEAREST)
	return np.asarray(keep, dtype=np.float32) / 255.0


def fill_holes(m):
	# what the mask encloses (a wing inside its veins) is part of it: the background is only what reaches the border
	from collections import deque
	sm = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((m.shape[1] // 2, m.shape[0] // 2), Image.BOX)) > 100
	H, W = sm.shape
	out = np.zeros((H, W), bool)
	q = deque([(y, x) for y in range(H) for x in (0, W - 1)] + [(y, x) for x in range(W) for y in (0, H - 1)])
	for y, x in q: out[y, x] = not sm[y, x]
	q = deque([(y, x) for y, x in q if out[y, x]])
	while q:
		y, x = q.popleft()
		for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
			if 0 <= yy < H and 0 <= xx < W and not out[yy, xx] and not sm[yy, xx]:
				out[yy, xx] = True; q.append((yy, xx))
	f = Image.fromarray(((~out) * 255).astype(np.uint8)).resize((m.shape[1], m.shape[0]), Image.BILINEAR)
	return np.maximum(m, np.asarray(f, dtype=np.float32) / 255.0)


def sstep(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


meta = {}
sheet = []
for name in NAMES:
	cfg = CFG.get(name, {"lo": 0.1, "hi": 0.3})
	col = np.asarray(Image.open(os.path.join(TOP, name + "_col.png")).convert("RGBA"), dtype=np.float32) / 255.0
	hg = np.asarray(Image.open(os.path.join(TOP, name + "_hgt.png")), dtype=np.float32)
	hg = hg[..., 0] if hg.ndim == 3 else hg
	hg = hg / max(1.0, hg.max())
	H, W = col.shape[:2]
	S = max(H, W)
	alpha = (col[..., 3] > 0.5).astype(np.float32)
	# the object without its rim (the slab's sides seen from above)
	inside = blur(alpha, S * float(cfg.get("rim", 0.006))) > 0.98
	if "crop" in cfg:
		cx0, cy0, cx1, cy1 = cfg.crop if False else cfg["crop"]
		box = np.zeros_like(alpha, dtype=bool)
		box[int(cy0 * H):int(cy1 * H), int(cx0 * W):int(cx1 * W)] = True
		inside &= box
	for poly in cfg.get("out", []):
		from PIL import ImageDraw
		pm = Image.new("L", (W, H), 0)
		ImageDraw.Draw(pm).polygon([(x * W, y * H) for x, y in poly], fill=255)
		inside &= np.asarray(pm) < 128
	rgb = col[..., :3]
	lum = rgb @ np.array([0.3, 0.55, 0.15], dtype=np.float32)
	mx, mn = rgb.max(axis=2), rgb.min(axis=2)
	sat = (mx - mn) / np.maximum(mx, 1e-3)
	if cfg.get("whole"):
		cover = blur(inside.astype(np.float32), S * 0.004)
		bad = np.zeros_like(cover, dtype=bool)
	else:
		# the stone round it: the object's brightness spread wide, the plant and the labels kept out of it
		base = inside.astype(np.float32)
		bgr = float(cfg.get("bg", 0.05))
		bg = mblur(lum, base, S * bgr)
		dark0 = (bg - lum) / np.maximum(bg, 0.05)
		keep = base * (dark0 < cfg["lo"])
		bg = mblur(lum, keep, S * bgr * 0.8)
		# (a picture that is all plain stone round the plant: the stone's own brightness, read where it is brightest,
		# so a big dark patch of bark is not taken for stone)
		if cfg.get("flat"): bg = np.full_like(lum, np.percentile(lum[inside], 75))
		dark = (bg - lum) / np.maximum(bg, 0.05)
		# paper labels (much brighter than the stone), coloured tape and paint, and all round them
		bad = (lum > bg * 1.3) | ((sat > 0.42) & (mx > 0.25))
		if cfg.get("warm"): bad |= (rgb[..., 0] - rgb[..., 2]) > 0.09
		bad = dilate(bad.astype(np.float32), S * 0.012)
		cover = sstep(cfg["lo"], cfg["hi"], dark) * inside * (~bad)
		# specks of nothing: soften and drop what is too small
		cover = blur(cover, S * 0.0012)
		cover = sstep(0.18, 0.7, cover)
		if cfg.get("flat"):
			# hairline cracks in the stone: an opening (erode, then grow back) takes them away, the plant stays
			er = blur(cover, S * 0.0012) > 0.7
			cover = np.minimum(cover, blur(er.astype(np.float32), S * 0.0018) * 1.8)
		if cfg.get("close"):
			# a solid patch (bark): the light tops of its cushions are still bark
			cover = np.maximum(cover, sstep(0.45, 0.6, blur(cover, S * 0.012)))
		if cfg.get("holes"):
			# faint outlines count here (a wing's edge vein), and everything they enclose
			edge0 = sstep(0.04, 0.09, dark) * inside * (~bad)
			edge0 = sstep(0.3, 0.6, blur(edge0, S * 0.002))
			cover = np.maximum(cover, fill_holes(keep_big(edge0, 0.2)) * keep_big(edge0, 0.2).max())
			cover = np.maximum(cover, fill_holes(np.clip(edge0 * keep_big(edge0, 0.2), 0, 1)))
		if cfg.get("flat"):
			cover = cover * blur(keep_big(cover, 0.02), S * 0.004)
		if cfg.get("erode"):
			# leaflets set close: thinned a little, so the gaps between them live through the shrinking on a card
			cover = sstep(0.55, 0.95, blur(cover, S * float(cfg["erode"])))
	# the bounding box of the plant, a little margin
	ys, xs = np.nonzero(cover > 0.35)
	pad = int(S * 0.02)
	y0, y1 = max(0, ys.min() - pad), min(H, ys.max() + pad)
	x0, x1 = max(0, xs.min() - pad), min(W, xs.max() + pad)
	# relief: the scan's own heights, their broad shape taken away, plus the film's thickness
	core = blur(inside.astype(np.float32), S * 0.01) > 0.98
	hp = (hg - mblur(hg, inside.astype(np.float32), S * 0.01)) * core
	hp = hp / max(1e-5, np.percentile(np.abs(hp[core]), 98)) if core.any() else hp
	dome = blur(cover, S * 0.003)
	near = blur(cover, S * 0.004)
	near = np.clip(near * 3.0, 0.0, 1.0)
	f0 = lum - blur(lum, S * 0.004)
	f0 = np.clip(f0 / max(1e-5, np.percentile(np.abs(f0[cover > 0.5]) if (cover > 0.5).any() else np.abs(f0), 97)), -1.0, 1.0)
	# (the scan's own heights come through only 8 bits and band into rings: the relief is the film's thickness, domed,
	# and its own fine lines — lighter ribs stand up)
	rel = np.clip(0.5 + (0.3 * dome + 0.12 * f0) * near, 0.0, 1.0)
	# its own lines: the fine light-and-dark inside the plant (veins, ribs, scars), darker = more
	fine = lum - blur(lum, S * 0.004)
	fine = fine / max(1e-5, np.percentile(np.abs(fine[cover > 0.5]) if (cover > 0.5).any() else np.abs(fine), 97))
	marks = np.clip(0.5 - 0.5 * fine * near, 0.0, 1.0)
	if cfg.get("close") and not cfg.get("fine"):
		# a solid patch is read by its pattern (bark's cushions, a stem's ribs): its light and dark at their own scale,
		# coarse enough to live through the shrinking on a card
		mid = lum - blur(lum, S * 0.02)
		mid = blur(mid, S * 0.0015)
		mid = mid / max(1e-5, np.percentile(np.abs(mid[cover > 0.5]), 95))
		# (not at its rim: there the stone's light round it would draw a dark ring)
		mid *= sstep(0.75, 0.98, blur(cover, S * 0.008))
		marks = np.clip(0.5 - 0.5 * mid * near, 0.0, 1.0)
		rel = np.clip(0.5 + 0.06 * dome + 0.22 * mid * near, 0.0, 1.0)
	out = np.stack([cover, rel, marks], axis=2)[y0:y1, x0:x1]
	# turned so the plant's long axis lies along the picture (a frond lying across its photo would sit small on the face)
	yy, xx = np.nonzero(out[..., 0] > 0.5)
	if len(xx) > 50:
		cxy = np.cov(np.stack([xx - xx.mean(), yy - yy.mean()]))
		ev, evec = np.linalg.eigh(cxy)
		ang = np.degrees(np.arctan2(evec[1, 1], evec[0, 1]))
		if abs(ang) > 4.0:
			chans = []
			for i, fill in enumerate([0, 128, 128]):
				ch = Image.fromarray((np.clip(out[..., i], 0, 1) * 255).astype(np.uint8), "L")
				chans.append(np.asarray(ch.rotate(ang, Image.BILINEAR, expand=True, fillcolor=fill), dtype=np.float32) / 255.0)
			out = np.stack(chans, axis=2)
			yy, xx = np.nonzero(out[..., 0] > 0.35)
			out = out[max(0, yy.min() - pad):yy.max() + pad, max(0, xx.min() - pad):xx.max() + pad]
	# its edges fade to nothing: no hard cut where the box ends
	h, w = out.shape[:2]
	fy = np.minimum(np.arange(h), np.arange(h)[::-1]) / max(1, pad)
	fx = np.minimum(np.arange(w), np.arange(w)[::-1]) / max(1, pad)
	fade = np.clip(np.minimum(fy[:, None], fx[None, :]), 0.0, 1.0)
	out[..., 0] *= fade
	out[..., 1] = 0.5 + (out[..., 1] - 0.5) * fade
	k = PX / max(h, w)
	im = Image.fromarray((np.clip(out, 0, 1) * 255.0 + 0.5).astype(np.uint8), "RGB").resize((max(4, int(w * k)), max(4, int(h * k))), Image.LANCZOS)
	im.save(os.path.join(OUT, name + ".png"))
	# points on the plant itself, spread over it (for the callouts): the farthest from those already taken
	cy, cx = np.nonzero(out[..., 0] > 0.8)
	pick = []
	if len(cx):
		rs = np.random.RandomState(7)
		sel = rs.choice(len(cx), min(4000, len(cx)), replace=False)
		px, py = cx[sel].astype(np.float32), cy[sel].astype(np.float32)
		d = np.full(len(px), 1e9, dtype=np.float32)
		i = int(np.argmin((px - w * 0.5) ** 2 + (py - h * 0.5) ** 2))
		for _ in range(8):
			pick.append([round(float(px[i] / w), 4), round(float(py[i] / h), 4)])
			d = np.minimum(d, (px - px[i]) ** 2 + (py - py[i]) ** 2)
			i = int(np.argmax(d))
	# where the plant is, coarsely (32 × 32, 0..9): what grows over the leaf (crystals) keeps to it
	gr = np.asarray(Image.fromarray((out[..., 0] * 255).astype(np.uint8)).resize((32, 32), Image.BOX), dtype=np.float32) / 255.0
	grid = "".join(str(int(min(9, v * 10))) for v in gr.flatten())
	meta[name] = {"aspect": round(w / h, 4), "cover": round(float((out[..., 0] > 0.5).mean()), 3), "pts": pick, "grid": grid}
	cut = Image.fromarray((rgb[y0:y1, x0:x1] * 255.0).astype(np.uint8)).resize(im.size, Image.LANCZOS)
	sheet.append((name, cut, im))
	print("MASK", name, meta[name], im.size)
json.dump(meta, open(os.path.join(OUT, "prints.json"), "w"), indent=1)
# a sheet to check: the scan, the plant found in it, its relief, its lines
T = 300
rows = []
for name, cut, im in sheet:
	a = np.asarray(im)
	parts = [cut] + [Image.fromarray(a[..., i]) for i in range(3)]
	for p in parts: p.thumbnail((T, T))
	rows.append(parts)
sh = Image.new("RGB", (T * 4, T * len(rows)), (30, 30, 30))
for r, parts in enumerate(rows):
	for c, p in enumerate(parts): sh.paste(p.convert("RGB"), (c * T, r * T))
sh.save(os.path.join(OUT, "_sheet.png"))
