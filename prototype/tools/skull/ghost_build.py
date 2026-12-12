"""Low-poly ghost heads of beasts with no Quaternius model (lion, bear), built plane by plane the way Quaternius'
animals are: the head is a loft of hand-set cross-sections from the back of the head to the nose (8 points a
section: top, brow/upper, side, jaw/lower, bottom — mirrored), so each facet is a meant plane (brow, bridge, cheek,
jaw), not a decimator's crumple. The lion's mane is a loft too, with a ragged rim — a few big uneven wedges.
Written as OBJ (y up, z forward) for ghost_prep.py.
usage: blender -b -P ghost_build.py -- <out_dir> [lion,bear,<ref ghost json>...]
Writes <out_dir>/<beast>.obj and previews <out_dir>/<beast>_view_<0..2>.png (side, three-quarter, front).
Blender space here: nose along +Y, up +Z; the head (back of the skull to the nose) about 0.9 long."""
import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
OUT = argv[0]
WHO = argv[1].split(",") if len(argv) > 1 else ["lion", "bear"]

# a section: (y, [top z, (upper x, z), (side x, z), (lower x, z), bottom z])
LION_HEAD = [
    (-0.30, [0.21, (0.18, 0.16), (0.24, 0.00), (0.20, -0.17), -0.23]),   # inside the mane
    (-0.08, [0.28, (0.22, 0.23), (0.29, 0.02), (0.24, -0.18), -0.25]),   # crown, wide cheeks
    (0.10, [0.28, (0.23, 0.23), (0.29, 0.00), (0.23, -0.17), -0.25]),    # the heavy brow over the eyes
    (0.21, [0.21, (0.13, 0.13), (0.22, -0.02), (0.20, -0.17), -0.25]),   # under the brow: the eyes sunk in
    (0.40, [0.17, (0.15, 0.15), (0.18, -0.04), (0.17, -0.16), -0.23]),   # the broad flat bridge, the muzzle
    (0.56, [0.14, (0.13, 0.12), (0.15, -0.06), (0.13, -0.16), -0.20]),   # whisker pads
    (0.64, [0.10, (0.09, 0.085), (0.10, -0.06), (0.07, -0.12), -0.14]),  # the nose
]
BEAR_HEAD = [
    (-0.45, [0.20, (0.21, 0.13), (0.27, -0.04), (0.22, -0.22), -0.28]),  # neck
    (-0.26, [0.25, (0.23, 0.20), (0.30, 0.00), (0.26, -0.19), -0.25]),   # back of the head
    (-0.06, [0.29, (0.24, 0.24), (0.33, 0.01), (0.29, -0.18), -0.23]),   # crown and the fluffy cheeks
    (0.11, [0.28, (0.19, 0.22), (0.26, 0.00), (0.22, -0.15), -0.21]),    # the domed forehead
    (0.19, [0.17, (0.12, 0.13), (0.17, -0.01), (0.16, -0.13), -0.18]),   # the stop: the snout steps down, eyes here
    (0.36, [0.13, (0.10, 0.105), (0.125, -0.03), (0.11, -0.12), -0.16]), # snout
    (0.52, [0.10, (0.075, 0.08), (0.09, -0.03), (0.075, -0.10), -0.12]),  # narrowing to the nose
    (0.60, [0.075, (0.055, 0.06), (0.06, -0.02), (0.05, -0.07), -0.085]),  # nose
]
# the mane: sections round the face (y, radius, how ragged), 12 spokes from the top round by the right
LION_MANE = [
    (0.05, 0.29, 0.0, 0.0),     # its front edge, hugging the face
    (0.0, 0.40, 0.4, 0.0),      # rounding out
    (-0.12, 0.50, 1.0, 0.07),   # its rim: the wedges, the long ones swept back
    (-0.30, 0.47, 0.7, 0.04),
    (-0.46, 0.40, 0.4, 0.0),
    (-0.64, 0.32, 0.15, 0.0),   # down the neck
]
SPOKES = 20
WEDGE = [1.10, 1.02, 0.84, 0.92, 1.18, 1.08, 0.86, 0.95, 1.14, 1.26, 1.06, 1.22, 0.9, 1.0, 1.16, 0.85, 0.9, 1.12, 1.04, 0.86]  # in clumps, longer below


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def ring(sec, bulge=0.06):
    """a section's 12 points: top, a bevel, upper, side, lower, a bevel, bottom (mirrored); the bevels pushed out
    a little from the middle of their neighbours, so the head is not a box"""
    y, (top, up, side, low, bot) = sec
    def mid(a, b):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        c = (0.0, (top + bot) / 2)
        return (m[0] + (m[0] - c[0]) * bulge, m[1] + (m[1] - c[1]) * bulge)
    right = [mid((0.0, top), up), up, side, low, mid(low, (0.0, bot))]
    return [(0.0, y, top)] + [(x, y, z) for x, z in right] + [(0.0, y, bot)] + [(-x, y, z) for x, z in reversed(right)]


def loft(bm, rings, cap_front=True, cap_back=True):
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap_front:
        c = bm.verts.new(sum((v.co for v in vs[-1]), Vector()) / n + Vector((0, 0.015, 0)))
        for i in range(n):
            bm.faces.new((vs[-1][i], vs[-1][(i + 1) % n], c))
    if cap_back:
        c = bm.verts.new(sum((v.co for v in vs[0]), Vector()) / n - Vector((0, 0.02, 0)))
        for i in range(n):
            bm.faces.new((vs[0][(i + 1) % n], vs[0][i], c))
    return vs


def mane(bm):
    rings = []
    for y, rad, jag, sweep in LION_MANE:
        pts = []
        for i in range(SPOKES):
            a = math.pi / 2 - 2 * math.pi * i / SPOKES   # from the top, round by the right
            k = 1.0 + (WEDGE[i] - 1.0) * jag
            back = sweep * (WEDGE[i] - 0.95) / 0.3      # a long lock's tip lies further back
            pts.append((math.cos(a) * rad * k * 1.05, y - back, math.sin(a) * rad * k - 0.03))
        rings.append(pts)
    loft(bm, rings, cap_front=False, cap_back=True)


def ear(bm, at, size, tilt):
    """the lion's: a low pyramid pricked out of the mane"""
    x, y, z = at
    base = [Vector((x + math.cos(t) * size, y + math.sin(t) * size * 0.45, z)) for t in
            [2 * math.pi * k / 5 for k in range(5)]]
    tip = Vector((x + tilt * size, y - size * 0.2, z + size * 1.3))
    vb = [bm.verts.new(p) for p in base]
    vt = bm.verts.new(tip)
    for k in range(5):
        bm.faces.new((vb[k], vb[(k + 1) % 5], vt))
    bm.faces.new(list(reversed(vb)))


def round_ear(bm, at, r):
    """the bear's: a flattened low-poly ball half sunk in the head"""
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r,
                               matrix=Matrix.Translation(at) @ Matrix.Diagonal((1.0, 0.5, 1.0, 1.0)))


def build(who):
    clear()
    me = bpy.data.meshes.new(who)
    bm = bmesh.new()
    if who == "lion":
        loft(bm, [ring(s) for s in LION_HEAD])
        mane(bm)
        for sx in (1, -1):
            ear(bm, (0.18 * sx, 0.0, 0.26), 0.09, 0.5 * sx)
    else:
        loft(bm, [ring(s) for s in BEAR_HEAD])
        for sx in (1, -1):
            round_ear(bm, (0.21 * sx, -0.08, 0.27), 0.11)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    head = bpy.data.objects.new(who, me)
    bpy.context.scene.collection.objects.link(head)
    for p in me.polygons:
        p.use_smooth = False
    print(who, "tris", len(me.polygons), "verts", len(me.vertices))
    return head


REF_K = None


def reference(path):
    """a Quaternius ghost head (assets/specimen/ghosts/*.json), set in this space nose forward, for comparison"""
    import json
    d = json.load(open(path))
    v = d["v"]; f = d["f"]
    pts = [Vector((-v[i], v[i + 2], v[i + 1])) for i in range(0, len(v), 3)]
    ymax = max(p.y for p in pts); ymin = min(p.y for p in pts)
    global REF_K
    if REF_K is None: REF_K = 1.25 / (ymax - ymin)   # (the first one's scale for them all: morphs compare true)
    k = REF_K
    c = sum(pts, Vector()) / len(pts)
    pts = [(p - Vector((c.x, ymax, c.z))) * k + Vector((0, 0.62, 0)) for p in pts]
    me = bpy.data.meshes.new("ref")
    me.from_pydata([tuple(p) for p in pts], [], [tuple(f[i:i + 3]) for i in range(0, len(f), 3)])
    o = bpy.data.objects.new("ref", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def write_obj(head, path):
    me = head.data
    with open(path, "w") as f:
        f.write("# %s ghost head, built by ghost_build.py (Gemcore)\n" % head.name)
        for v in me.vertices:
            x, y, z = v.co
            # Blender (x, y fwd, z up) -> OBJ (y up, z fwd): (-x, z, y), a proper rotation
            f.write("v %.5f %.5f %.5f\n" % (-x, z, y))
        for p in me.polygons:
            f.write("f " + " ".join(str(i + 1) for i in p.vertices) + "\n")


def preview(head, path):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 400
    w = bpy.data.worlds.new("w"); sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.35, 0.4, 1)
    m = bpy.data.materials.new("m"); m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.42, 0.26, 0.17, 1)
    bsdf.inputs["Roughness"].default_value = 0.8
    head.data.materials.clear(); head.data.materials.append(m)
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (Vector((0, 0, 0)) - Vector((1.5, 3.0, 2.0))).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    for k, yaw in enumerate((math.radians(90), math.radians(35), 0.0)):
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.3
        d = 4.0
        cam.location = (d * math.sin(yaw), d * math.cos(yaw), 0.1)
        cam.rotation_euler = (Vector((0, 0, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(cam)
        sc.camera = cam
        sc.render.filepath = path.replace(".png", "_%d.png" % k)
        bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(cam, do_unlink=True)


os.makedirs(OUT, exist_ok=True)
for who in WHO:
    if who.endswith(".json"):
        clear()
        preview(reference(who), os.path.join(OUT, os.path.basename(who)[:-5] + "_ref_view.png"))
        continue
    h = build(who)
    write_obj(h, os.path.join(OUT, who + ".obj"))
    preview(h, os.path.join(OUT, who + "_view.png"))
