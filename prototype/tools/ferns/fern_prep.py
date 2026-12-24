# Fern scans for the spring's card (CardSpring): ffish.asia / floraZia CC0 (godot/assets/specimen/fern3d/CREDITS.md).
# The flower tool's machinery (../flowers/flower_prep.py: load, the pieces of a file, lighten, bake), then a frond is
# laid out for the card's shader to roll up: its rachis straight up +Z from its foot at the origin, one unit long, its
# pinnae spread along X, its upper face to -Y.
#   blender -b -P fern_prep.py -- <folder with the downloads> <godot/assets/specimen/fern3d> [list|name,...] [preview dir]
# `list`: every piece of every file rendered into the preview dir (piece_<file>_<k>.png) and its size printed.
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "flowers", "flower_prep.py"), encoding="utf-8").read()
_src = _src.split("\nos.makedirs(OUT, exist_ok=True)")[0]
_argv = sys.argv[sys.argv.index("--") + 1:]
sys.argv = sys.argv[:sys.argv.index("--") + 1] + [_argv[0], _argv[1], "-"] + (_argv[3:4] if len(_argv) > 3 else [])
exec(_src)
LIST = len(_argv) > 2 and _argv[2] == "list"
ONLY = [s for s in _argv[2].split(",") if s] if len(_argv) > 2 and _argv[2] not in ("list", "-") else []
TEX = 1024

FILES = {"open": "cc0__asian_royal_fern_osmunda_japonica.glb", "coil2": "cc0__asian_royal_fern_osmunda_japonica (1).glb",
	"coil3": "cc0__asian_royal_fern_osmunda_japonica (2).glb", "bracken": "cc0__western_bracken_fern.glb"}
# name: file, the piece (its index among the file's pieces, biggest first), triangles; flip: its foot at the other end
FRONDS = [
	dict(name="frond_a", file="open", piece=0, tris=9000, flip=True, face=1.0),
	dict(name="frond_b", file="open", piece=1, tris=9000, flip=True, face=1.0),
]

# (24.12) young shoots for the ferns on a stone (godot/scripts/astra/fern_shoots.gd): the royal fern's croziers and the
# young bracken, each its own scan with its own texture; `top`: the share of its height kept (the long stalk goes); on its
# foot at the origin, one unit tall, its roll turned flat to the front:
#   blender -b -P fern_prep.py -- <downloads> <godot/assets/astra/life/shoots> curl_a,curl_b,... [preview dir]
SHOOTS = [
	dict(name="curl_a", file="coil2", piece=0, gap=0.004, tris=2600, top=0.80),
	dict(name="curl_b", file="coil2", piece=1, gap=0.004, tris=2600, top=0.80),
	dict(name="bracken_a", file="bracken", piece=0, gap=-1.0, tris=3400, top=0.66),
	dict(name="bracken_b", file="bracken", piece=1, gap=-1.0, tris=2200, top=0.58),
	dict(name="bracken_c", file="bracken", piece=2, gap=-1.0, tris=2200, top=0.50),
]

def face_front(o):
	# the thinnest way through its upper half, seen from above, goes front to back
	co = coords(o)
	h = co[co[:, 2] > 0.5][:, :2]
	w, v = np.linalg.eigh(np.cov((h - h.mean(axis=0)).T))
	a = math.atan2(v[1, 0], v[0, 0])
	o.data.transform(Matrix.Rotation(math.pi / 2 - a, 4, "Z"))
	o.data.update()

def lay_frond(o, flip, face):
	co = coords(o)
	c = co.mean(axis=0)
	w, v = np.linalg.eigh(np.cov((co - c).T))
	ax, spread, nrm = v[:, 2], v[:, 1], v[:, 0]
	t = (co - c) @ ax
	if flip: ax = -ax
	nrm = nrm * face
	spread = np.cross(nrm, ax)   # (a right-handed frame: X spread, Y the face's normal, Z the rachis)
	m = Matrix(((spread[0], spread[1], spread[2], 0), (nrm[0], nrm[1], nrm[2], 0), (ax[0], ax[1], ax[2], 0), (0, 0, 0, 1)))
	o.data.transform(m @ Matrix.Translation(Vector(-c)))
	co = coords(o)
	z0, z1 = co[:, 2].min(), co[:, 2].max()
	foot = co[co[:, 2] < z0 + (z1 - z0) * 0.03].mean(axis=0)
	s = 1.0 / (z1 - z0)
	o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-foot[0], -foot[1], -z0))))
	o.data.update()

os.makedirs(OUT, exist_ok=True)
if PREVIEW: os.makedirs(PREVIEW, exist_ok=True)
if LIST:
	for key, f in FILES.items():
		if key != "open": continue
		hi = load(os.path.join(SRC, f))
		for k, part in enumerate(parts(hi, 12, -1.0 if key == "open" else 0.004)):
			sz = part.dimensions
			print("PIECE", key, k, [round(x, 3) for x in sz], len(tri_idx(part)), flush=True)
			lo = part
			only(lo)
			picture(lo, "piece_%s_%d" % (key, k))
	print("FERN done")
else:
	for M in FRONDS:
		if ONLY and M["name"] not in ONLY: continue
		hi = load(os.path.join(SRC, FILES[M["file"]]))
		ps = parts(hi, 12, -1.0 if M["file"] == "open" else 0.004)
		part = ps[M["piece"]]
		for o in ps:
			if o != part: bpy.data.objects.remove(o, do_unlink=True)
		lay_frond(part, M.get("flip", False), M.get("face", 1.0))
		full = len(tri_idx(part))
		lo = light(part, M["name"], M["tris"])
		print("FERN %s: %d -> %d tris, size %s" % (M["name"], full, len(tri_idx(lo)), [round(v, 2) for v in lo.dimensions]), flush=True)
		if PREVIEW: picture(lo, M["name"])
	for M in SHOOTS:
		if M["name"] not in ONLY: continue
		ps = parts(load(os.path.join(SRC, FILES[M["file"]])), 12, M["gap"])
		part = ps[M["piece"]]
		for o in ps:
			if o != part: bpy.data.objects.remove(o, do_unlink=True)
		stand(part, False, M["top"], None)
		face_front(part)
		full = len(tri_idx(part))
		lo = light_uv(part, M["name"], M["tris"], 512)
		print("FERN %s: %d -> %d tris, size %s" % (M["name"], full, len(tri_idx(lo)), [round(v, 2) for v in lo.dimensions]), flush=True)
		if PREVIEW: picture(lo, M["name"])
	print("FERN done")
