"""Ghost heads of beasts with no Quaternius model, made out of Quaternius' own wolf head (CC0): the same mesh
(its eyes, mouth, nostrils, tufts of fur), its proportions reshaped region by region — the ears, the brow, the
snout, the cheeks, the ruff. Writes the ghost head JSON itself (in the wolf's axes, as ghost_prep.py would).
usage: py ghost_morph.py <wolf ghost json> <out ghost json> lion|bear
The wolf here is set nose along +y (-0.5 back of the neck .. 0.5 the nose), up +z (-0.5..0.5), x across.
Its landmarks (side and front grids of the wolf): ears z > 0.25 at |x| 0.2-0.42, y 0..0.2; eyes y ~0.1, z ~0.1,
|x| ~0.28; the snout y > 0.15, z -0.27..0.05; the nose y 0.48; the ruff behind y -0.1."""
import sys, json, math

src, out, who = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.load(open(src))
v = d["v"]; f = d["f"]
P = [(-v[i], v[i + 2], v[i + 1]) for i in range(0, len(v), 3)]
xs = [p[0] for p in P]; ys = [p[1] for p in P]; zs = [p[2] for p in P]
k = 1.0 / (max(ys) - min(ys))
cx = (max(xs) + min(xs)) / 2; cz = (max(zs) + min(zs)) / 2
Q = [((x - cx) * k, (y - max(ys)) * k + 0.5, (z - cz) * k) for x, y, z in P]


def ss(a, b, t):
    """smoothstep from a to b (a > b runs it backwards)"""
    t = (t - a) / (b - a)
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


SNOUT_Y = 0.12      # where the snout leaves the face
SNOUT_ZC = -0.11    # the snout's middle, up and down
EAR = (0.27, 0.33)  # the root of an ear: |x|, z (the middle of where it meets the head)


def morph(p, T):
    x, y, z = p
    ax = abs(x)
    sx = 1.0 if x >= 0 else -1.0
    # the ears: shrink each toward its root, lower and rounder
    e = ss(0.2, 0.3, z) * ss(0.14, 0.22, ax) * ss(0.32, 0.22, y) * ss(-0.12, -0.02, y)
    if e > 0:
        # the whole ear shrunk toward its root (its cup and rim kept, as the wolf's), tipped upright
        ex, ez = EAR
        ey = 0.06
        sc = T["ear_s"]
        h = min(1.0, max(0.0, (z - ez) / 0.24))
        nx = ex + (ax - ex) * sc * (1.0 - T["ear_in"] * h)
        ny = ey + (y - ey) * sc
        nz = ez + (z - ez) * sc * T["ear_h"] + T["ear_dz"]
        ax = lerp(ax, nx + T["ear_out"], e)
        y = lerp(y, ny, e)
        z = lerp(z, nz, e)
    # the snout: shorter or longer, thicker, blunter
    s = ss(SNOUT_Y - 0.06, SNOUT_Y + 0.08, y)
    if s > 0:
        ny = SNOUT_Y + (y - SNOUT_Y) * T["snout_len"]
        nax = ax * lerp(1.0, T["snout_w"], ss(SNOUT_Y, 0.45, y) * 0.6 + 0.4)
        nz = SNOUT_ZC + (z - SNOUT_ZC) * T["snout_h"] + T["snout_dz"]
        # the tip: blunter (its last stretch pulled back toward the snout's own width)
        tip = ss(0.3, 0.5, y)
        ny -= tip * (y - 0.3) * T["blunt"]
        y = lerp(y, ny, s); ax = lerp(ax, nax, s); z = lerp(z, nz, s)
    # the skull: broader, the brow domed
    face = ss(SNOUT_Y + 0.05, SNOUT_Y - 0.05, y)
    wide = ax * lerp(1.0, T["skull_w"], face)
    ax = lerp(wide, ax + EAR[0] * (T["skull_w"] - 1.0), e)
    if z > 0 and e < 0.5:
        z += T["dome"] * face * ss(0.0, 0.3, z) * ss(0.25, 0.0, ax)
    # the ruff: a collar just behind the face blown out into a mane — fullest a little behind the cheeks, going
    # back to the neck's own size further back; locks of it longer here and shorter there; less of it on top
    if T["ruff"] > 0:
        rz = z - T["ruff_zc"]
        r = math.hypot(ax, rz)
        band = math.exp(-((y - T["ruff_y"]) / T["ruff_len"]) ** 2)
        m = band * ss(0.12, 0.3, r) * (1.0 - e) * (0.6 if rz > 0.2 else 1.0)
        a = math.atan2(rz, ax * sx)
        lock = 1.0 + 0.25 * math.sin(5 * a + 0.7) * math.sin(3 * a + 1.9)
        grow = 1.0 + T["ruff"] * m * lock
        ax *= grow
        z = T["ruff_zc"] + rz * grow
        y -= T["ruff_back"] * (grow - 1.0)
    ax *= lerp(1.0, T["neck_w"], ss(-0.1, -0.35, y))
    return (ax * sx, y, z)


TUNE = {
    # a bear: broad round skull, a domed brow, a short thick snout, low round ears, a heavy neck
    "bear": dict(ear_s=0.62, ear_in=0.4, ear_round=0.0, ear_w=1.0, ear_h=0.85, ear_dz=-0.02, ear_out=0.0, snout_len=0.88, snout_w=1.4, snout_h=1.2,
                 snout_dz=-0.01, blunt=0.18, skull_w=1.18, dome=0.08, ruff=0.0, ruff_zc=-0.1, ruff_back=0.0, ruff_y=0.0, ruff_len=1.0,
                 neck_w=1.2),
    # a lion: a broad blunt muzzle, a big nose, small round ears, a mane out of the wolf's ruff
    "lion": dict(ear_s=0.55, ear_in=0.45, ear_round=0.0, ear_w=1.0, ear_h=0.8, ear_dz=-0.03, ear_out=0.0, snout_len=0.85, snout_w=1.5, snout_h=1.3,
                 snout_dz=0.01, blunt=0.4, skull_w=1.1, dome=0.03, ruff=0.75, ruff_zc=-0.08, ruff_back=0.1,
                 ruff_y=-0.2, ruff_len=0.16, neck_w=1.0),
}

T = TUNE[who]
R = [morph(p, T) for p in Q]
F = [tuple(f[t:t + 3]) for t in range(0, len(f), 3)]


def lobes(R, F, n, y0, ln, w0, out_k, seed, phase=0.0):
    """the mane in Quaternius' way: broad flat lobes laid back over each other, not spikes — each a low-poly petal
    (a wide root across the collar, a ridge bulging out, a tip swept back), short and flat on top, long and heavy
    below, every one its own size"""
    import random
    rnd = random.Random(seed)
    zc = T["ruff_zc"]
    for i in range(n):
        a = 2 * math.pi * (i + phase + rnd.uniform(-0.15, 0.15)) / n
        dx, dz = math.cos(a), math.sin(a)
        best = None
        for (x, y, z) in R[:NHEAD]:
            if abs(y - y0) > 0.1: continue
            r = x * dx + (z - zc) * dz
            if best is None or r > best[0]: best = (r, x, y, z)
        if best is None: continue
        _, bx, by, bz = best
        below = max(0.0, -dz)            # 1 at the bottom
        above = max(0.0, dz)             # 1 on top
        L = ln * rnd.uniform(0.8, 1.15) * (1.0 + 0.45 * below - 0.3 * above)
        w = w0 * rnd.uniform(0.85, 1.15) * (1.0 + 0.2 * below)
        o = out_k * (1.0 - 0.6 * above)  # how far out it leans: the top ones lie flat back
        tx, tz = -dz, dx
        sink = 0.05
        rx, rz = bx - dx * sink, bz - dz * sink          # its root, in the collar
        A = (rx + tx * w, by + 0.03, rz + tz * w)
        B = (rx - tx * w, by + 0.03, rz - tz * w)
        C = (rx, by - 0.02, rz)                            # the root's middle, under it
        M = (rx + dx * (0.08 + L * o * 0.5), by - L * 0.45, rz + dz * (0.08 + L * o * 0.5))   # the ridge, out
        D = (rx + dx * L * o + tx * w * 0.15 * rnd.uniform(-1, 1), by - L, rz + dz * L * o)   # the tip, back
        base = len(R)
        R.extend([A, B, C, M, D])
        A, B, C, M, D = range(base, base + 5)
        F += [(A, M, B), (A, D, M), (M, D, B), (A, C, D), (C, B, D), (A, B, C)]


NHEAD = len(R)
if who == "lion":
    # three layers, each offset half a lobe: the front ring round the face, then two behind, longer
    lobes(R, F, 9, -0.1, 0.24, 0.2, 0.55, 3, 0.0)
    lobes(R, F, 8, -0.24, 0.3, 0.23, 0.5, 5, 0.5)
    lobes(R, F, 7, -0.38, 0.28, 0.24, 0.35, 7, 0.0)
# written as a ghost head (as ghost_prep.py writes them) in the wolf's own axes and units, not turned again: its
# "u" (0 at the neck .. 1 at the nose) the wolf's, a lock its root's
U = d.get("u", [])
uu = []
for i, p in enumerate(R):
    if i < NHEAD:
        uu.append(float(U[i]) if i < len(U) else 1.0)
    else:
        uu.append(uu[NHEAD - 1] if False else 0.3)
vv = []
for x, y, z in R:
    X, Y, Z = x / k + cx, (y - 0.5) / k + max(ys), z / k + cz     # back into the wolf's units
    vv += [round(-X, 4), round(Z, 4), round(Y, 4)]                # and its axes: y up, z forward
json.dump({"v": vv, "f": [i for t in F for i in t], "u": [round(u, 3) for u in uu],
           "source": "%s: Wolf by Quaternius (Ultimate Animated Animals), CC0 1.0, reshaped by ghost_morph.py" % who.capitalize()},
          open(out, "w"))
print(who, len(R), "verts", len(F), "tris")
