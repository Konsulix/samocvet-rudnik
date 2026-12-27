"""Blender construction kit for joinery.py. Dimensions in metres, Z up.

Give each cut a grain direction and an edge finish here, while it still has
local axes. The exported scene contains just the joined draws, two UV sets
and the user-facing sockets. The light atlas and the baker share the exact
same faces. No DCC importer or scene generation is needed on the phone.
"""
import bpy
import bmesh
import math
import random
from collections import defaultdict
from contextlib import contextmanager
import numpy as np
from mathutils import Matrix, Vector as V

X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
ORIGIN = V((0, 0, 0))
SIZE = 2048
# Base colours are painter's swatches, in display space. The shader does
# the conversion at the very end. Keep headroom for the worn bevels.
OAK = ("Oak", (.424, .316, .243))
HEART = ("Oak", (.347, .245, .189))
BROWN = ("Oak", (.229, .161, .132))
RUSSET = ("Oak", (.397, .276, .207))
LIGHT = ("Oak", (.520, .391, .279))
# The same sawn strips for rubbed oak and the silvery, air-dried frame.
TIMBER = ("Oak", (.548, .540, .506))
FLOOR = ("Floor", (.341, .293, .238))
NIGHT = ("Blue", (.125, .211, .324))
LIME = ("Lime", (.235, .410, .347))
STONE = ("Slate", (.331, .338, .343))
MORTAR = ("Slate", (.166, .138, .122))
IRON = ("Iron", (.149, .151, .158))
BLACK = ("Iron", (.075, .069, .067))
BRONZE = ("Iron", (.237, .202, .164))
BLUED = ("Iron", (.181, .183, .194))
COPPER = ("Brass", (.326, .248, .187))
GLASS = ("Lamp", (1.0, .66, .32))
PANE = ("Pane", (1.0, 1.0, 1.0))
COAL = ("Coal", (.099, .069, .067))
WOOD = {"Oak", "Floor", "Blue", "Coal"}
UNLIT = {"Lamp", "Pane", "Glass"}
# Opaque surfaces on any one movable thing form a single draw. The high
# nibble of alpha describes the finish, the low nibble runs across a cut.
FINISH = {"Oak": 0, "Brass": 1, "Iron": 2, "Hide": 3, "Velvet": 4,
          "Paper": 5, "Print": 6, "Leaf": 7, "Slate": 8, "Lamp": 9,
          "Glass": 10, "Jewel": 11, "Enamel": 12, "Wool": 13, "Bone": 14,
          "Reed": 15}
rng = random.Random(10237)


def tint(m, k):
    return m[0], tuple(c * k for c in m[1])


class Frame:
    def __init__(self, base=ORIGIN, x=X, y=Y, z=Z):
        self.base = V(base)
        self.x, self.y, self.z = x, y, z

    def axis(self, a):
        return self.x*a[0] + self.y*a[1] + self.z*a[2]

    def __call__(self, p):
        return self.base + self.axis(p)

    def at(self, point, turn=0):
        c, s = math.cos(turn), math.sin(turn)
        return Frame(self(point), c*self.x+s*self.y, c*self.y-s*self.x, self.z)

    def matrix(self):
        a = Matrix((self.x, self.y, self.z)).transposed().to_4x4()
        a.translation = self.base
        return a


WORLD = Frame()
meshes = defaultdict(list)
charts = []
detail = []
curved = defaultdict(list)
triangles = []
sources = []
sector = ""
mounts = {}
active = ""


def section(label):
    """Keep the big runs of framing and hardware cullable by wall.
    Tiny finishes can share one batch for the whole room."""
    global sector
    sector = "_" + str(label) if label else ""


@contextmanager
def thing(name, frame, parent=""):
    """Make an individually addressable object with a useful local pivot.

    Modelling, contact shadows and lamp placement are all in world metres.
    Convert to the hierarchy only once, at export. A nested thing inherits
    its parent, so lifting the lantern would lift its wick and light too.
    """
    global active
    outer = active
    assert name not in mounts and name not in meshes, name
    parent = parent or outer
    assert not parent or parent in mounts, parent
    mounts[name] = (parent, frame)
    active = name
    try:
        yield frame
    finally:
        active = outer


def socket(name, point, face_in=False):
    # Blender +Y becomes Godot -Z.
    turn = math.atan2(point.x, -point.y) if face_in and point.xy.length > .001 else 0
    with thing(name, WORLD.at(point, turn)):
        pass


def source(name, p, rgb, radius, falloff=.0, down=0, reach=0):
    # The emitter centre is also used for the corresponding halo in Godot.
    sources.append([*p, *rgb, radius, falloff, down, reach])
    socket(name, p)


def uv_basis(n, grain):
    t = grain - n * grain.dot(n)
    if t.length < .15:
        t = (X if abs(n.x) < .75 else Y).cross(n)
    t.normalize()
    return t, n.cross(t)


def face(points, normal, m, grain, shade, lane, offset, density, cast, uv=None, zone="",
         normals=None):
    """Register one flat surface. A near-zero-width strip just needs a
    single row of samples along its length (a pin head gets one texel)."""
    name = m[0]
    t, b = uv_basis(normal, grain)
    s = [(p.dot(t), p.dot(b)) for p in points]
    u0, v0 = min(p[0] for p in s), min(p[1] for p in s)
    du, dv = max(p[0] for p in s)-u0, max(p[1] for p in s)-v0
    if du < .000001 or dv < .000001:
        return
    local = [((a-u0)/du, (b-v0)/dv) for a, b in s]
    if uv is None:
        if name in WOOD:
            # Stay off adjacent strips even at the last useful mip level.
            span = min(.865, max(.055, dv/.183))
            uv = [(offset+a/2.83, (lane+.5+(q-.5)*span)/16) for (a, v), (p, q) in zip(s, local)]
        else:
            meter = {"Lime": 3.48, "Slate": 1.64, "Iron": .72, "Brass": .62}.get(name, 1.0)
            uv = [(a/meter+offset, v/meter+lane*.123) for a, v in s]
    idx = -1
    if name not in UNLIT:
        atlas = detail if active else charts
        idx = len(atlas)
        base = points[0] + t*(u0-s[0][0]) + b*(v0-s[0][1])
        atlas.append([*base, *(du*t), *(dv*b), *normal, du, dv, density])
        if active and normals:
            curved[len(points)].append((idx,local,normals))
        if cast:
            if len(points) > 4 and name == "Slate":
                # The perimeter of a dressed block has small indentations.
                # A fan from one corner would fill the chips all along it.
                centre = sum(points,V((0,0,0)))/len(points)
                for a,bp in zip(points,points[1:]+points[:1]):
                    triangles.append((tuple(centre), tuple(a), tuple(bp)))
            else:
                for i in range(2, len(points)):
                    triangles.append((tuple(points[0]), tuple(points[i-1]), tuple(points[i])))
    color = tuple(min(1., c*shade) for c in m[1])
    # Fourth vertex channel is the distance across a face. The shader
    # uses it to catch the worn lips, even at grazing incidence.
    cross = [v if dv > .067 else .5 for u,v in local]
    if active:
        cross = [(16*FINISH[name]+round(15*q))/255. for q in cross]
    elif name == "Lamp":
        # UV and alpha describe position relative to the flame in units of
        # lantern radii. Zero alpha tags the flat downlights and reflectors.
        cross = [0.] * len(points)
        if len(m) == 4:
            centre, radius = m[2:]
            r = [(p-centre)/radius for p in points]
            uv = [(p.x,-p.y) for p in r]
            cross = [.5+.3*p.z for p in r]
    if not zone and name in ("Oak", "Iron", "Brass"):
        zone = sector
    meshes[active or name+zone].append((idx, [tuple(p) for p in points], uv, local, color, cross, normals))


def solid(frame, verts, polys, mat, grain=Z, bevel=0, cast=True, rough=0, density=1.,
          zone="", segments=1):
    """Closed solids. Cut (and slightly chip) the arrises before atlasing."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in verts]
    for f in polys:
        bm.faces.new([vs[j] for j in f])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if bevel > 0:
        eligible = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > .52]
        if eligible:
            bmesh.ops.bevel(bm, geom=eligible, offset=bevel, segments=segments, profile=.5,
                            affect='EDGES', clamp_overlap=True, material=1)
    if rough > 0:
        for v in bm.verts:
            v.co += V([rng.uniform(-rough, rough) for _ in range(3)])
    # Non-convex cross sections and chipped block faces must cast the
    # very same silhouette as the one that is drawn.
    # Unlike a planar board a chipped quad can occlude its own atlas:
    # give each of its triangles its actual plane in the bake.
    ngons = [f for f in bm.faces if len(f.verts) > (3 if rough else 4)]
    if ngons:
        bmesh.ops.triangulate(bm, faces=ngons)
    bm.normal_update()
    name = mat[0]
    lane = rng.randrange(8) + (8 if name in ("Oak", "Coal") else 0)
    offset = rng.uniform(.0, 1.)
    var = rng.uniform(.89, 1.09) if name in WOOD else rng.uniform(.93, 1.06)
    if name in UNLIT:
        var = 1.
    gain = {"Oak": 1.46, "Floor": 1.04, "Blue": 1.16, "Slate": 1.36,
            "Iron": 1.78, "Brass": 1.39}.get(name, 1.)
    for f in bm.faces:
        if f.calc_area() < 1e-9:
            continue
        scale = var * (gain if f.material_index == 1 else 1.)
        face([frame(v.co) for v in f.verts], frame.axis(f.normal), mat, frame.axis(grain),
             scale, lane, offset, density, cast, zone=zone)
    bm.free()


def panel(frame, verts, mat, grain=Z, uv=None, density=1., cast=True, zone="", normals=None):
    """One-sided plane, wound CCW looking at the finished side."""
    p = [frame(v) for v in verts]
    # Area-weighted normal also works when the first corner is concave.
    n = sum(((a-p[0]).cross(b-p[0]) for a,b in zip(p[1:],p[2:])), V((0,0,0))).normalized()
    if active and len(p)==4 and cast:
        # A ruled quad need not be planar. Its two sides can deviate
        # from a flat light chart by more than the ray bias. This is most
        # visible at the hem of the coat and in the upholstered corners.
        if max(abs((p[i]-p[0]).dot(n)) for i in (1,3)) > .00093:
            for idx in ((0,1,2),(2,3,0)):
                tri = [p[k] for k in idx]
                nf = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
                st = [uv[k] for k in idx] if uv else None
                smooth = [frame.axis(normals[k]) for k in idx] if normals else [n]*3
                face(tri,nf,mat,frame.axis(grain),1.,rng.randrange(8),rng.random(),
                     density,cast,st,zone,smooth)
            return
    face(p, n, mat, frame.axis(grain), 1., rng.randrange(8), rng.random(),
         density, cast, uv, zone, [frame.axis(d) for d in normals] if normals else None)


CUBE = [(0,1,3,2), (4,5,7,6), (0,1,5,4), (1,3,7,5), (2,3,7,6), (0,2,6,4)]


def box(frame, x, y, z, mat=OAK, bevel=.006, **kw):
    d = [abs(a[1]-a[0]) for a in (x, y, z)]
    grain = [X, Y, Z][d.index(max(d))]
    solid(frame, [(i, j, k) for k in z for j in y for i in x], CUBE, mat,
          grain, min(bevel, min(d)*.38), **kw)


def axis_frame(frame, a, b, side):
    a, b = frame(a), frame(b)
    length = (b-a).length
    t = (b-a)/length
    u, v = uv_basis(t, frame.axis(side))
    return Frame(a, u, v, t), length


def beam(frame, a, b, w, depth=None, mat=OAK, bevel=.006, side=X, **kw):
    f, h = axis_frame(frame, a, b, side)
    dx, dy = w*.5, (depth or w)*.5
    box(f, (-dx, dx), (-dy, dy), (0, h), mat, bevel, **kw)


def bridge(n, steps=1, closed=True):
    faces = [tuple(reversed(range(n))), tuple(range(n*steps, n*(steps+1)))] if closed else []
    for j in range(steps):
        for i in range(n):
            a, b = j*n+i, j*n+(i+1)%n
            faces.append((a, b, b+n, a+n))
    return faces


def profile(frame, outline, y, mat=OAK, bevel=.005, grain=Z, **kw):
    """Extrude a polygon in the elevation of a wall."""
    solid(frame, [(x, d, z) for d in y for x, z in outline], bridge(len(outline)),
          mat, grain, bevel, **kw)


def turned(frame, a, b, section, mat, count=10, phase=0, **kw):
    """A turned piece. Section entries are (fraction of length, radius)."""
    f, h = axis_frame(frame, a, b, X)
    v = []
    for t, r in section:
        for i in range(count):
            s = (i+phase)*math.tau/count
            v.append((r*math.cos(s), r*math.sin(s), h*t))
    kw.setdefault("density", .6)
    solid(f, v, bridge(count, len(section)-1), mat, **kw)


def rod(frame, a, b, r, mat=IRON, count=8, **kw):
    turned(frame, a, b, [(0, r), (1, r)], mat, count, **kw)


def rivet(frame, x, y, z, r=.014, mat=BRONZE, count=8):
    turned(frame, (x, y+.003, z), (x, y-r*.8, z),
           [(0, r), (.55, r*.98), (1, .52*r)], mat, count, cast=False, density=.16)


def sweep(frame, path, width, y, mat=OAK, **kw):
    """Unbroken rectangular moulding. Unroll the grain along the curve:
    running it vertically on each short segment leaves dark cross-cuts."""
    closed = (V(path[0])-V(path[-1])).length < .00001
    strips = []
    along = [rng.random()]
    wooden = mat[0] in WOOD
    lane = rng.randrange(8,16)
    m = tint(mat, rng.uniform(.92,1.08))
    for i, p in enumerate(path):
        before = path[-2] if closed and i == 0 else path[max(0, i-1)]
        after = path[1] if closed and i == len(path)-1 else path[min(len(path)-1, i+1)]
        d = V(after) - V(before)
        d.normalize()
        if not closed and i in (0,len(path)-1) and abs(d.x) < .06:
            d = V((0,math.copysign(1.,d.y)))  # square end against a jamb
        cross = V((-d.y, d.x)) * width*.5
        strip = []
        for sign, depth in ((1,y[0]), (-1,y[0]), (-1,y[1]), (1,y[1])):
            q = V(p)+sign*cross
            strip.append(V((q.x, depth, q.y)))
        strips.append(strip)
        if i:
            along.append(along[-1]+(V(p)-V(path[i-1])).length/(2.83 if wooden else .66))
    for i, (a,b) in enumerate(zip(strips,strips[1:])):
        u, uu = along[i:i+2]
        for j in range(4):
            k = (j+1)%4
            span = (a[k]-a[j]).length
            centre = (lane+.5)/16
            dv = min(.43,span/.36)/16 if wooden else span/.66
            v, vv = centre-dv, centre+dv
            panel(frame, [a[j],a[k],b[k],b[j]], m, (b[j]-a[j]).normalized(),
                  uv=[(u,v),(u,vv),(uu,vv),(uu,v)], **kw)
    if not closed:
        panel(frame, strips[0][::-1], m, **kw)
        panel(frame, strips[-1], m, **kw)


def pack(regions):
    """Deterministic shelf pack. Texture coordinates go from first sample
    centre to last, no cross-talk between islands (linear, no mip)."""
    def trial(ppm):
        rects = []
        for i, c in enumerate(regions):
            a, b, k = c[-3:]
            # Small bevels don't need multiple rows across, even at a corner.
            def px(d):
                t = d * ppm * k
                return 1 if t < 1.25 else math.ceil(t)+1
            w, h = px(a), px(b)
            rects.append((min(h, w), max(h, w), w < h, i))
        rects.sort(reverse=True)
        layout = [None] * len(rects)
        shelves = []
        height = 0
        for h, w, rotate, i in rects:
            # Best fit from the most recent shelves.
            row = None
            for shelf in reversed(shelves):
                if shelf[1] > h*1.6:
                    break
                if shelf[0]+w <= SIZE:
                    row = shelf
                    break
            if row is None:
                row = [0, h, height]
                shelves.append(row)
                height += h
                if height > SIZE or w > SIZE:
                    return None
            layout[i] = (row[0], row[2], w, h, int(rotate))
            row[0] += w
        return layout
    # Hundreds of thousands of cut faces. Search the same density scale
    # without dozens of full sorts each time another object is fitted.
    lo, hi, packed = -1, 42, None
    while hi-lo>1:
        k = (lo+hi)//2
        layout = trial(22+3*k)
        if layout:
            lo, packed = k, layout
        else:
            hi = k
    if not packed:
        raise RuntimeError("Too many faces in the light atlas")
    print("Atlas:", len(regions), "faces at", 22+3*lo, "samples/m,",
          sum(w*h for x,y,w,h,r in packed), "samples")
    return packed


def export(out, temp):
    temp.mkdir(parents=True, exist_ok=True)
    house, furniture = pack(charts), pack(detail) if detail else []
    for regions, layout, path in [(charts, house, "surfaces"), (detail, furniture, "detail")]:
        if regions:
            smooth = {}
            if regions is detail:
                # Interpolate the same vertex normals used by Godot
                # inside each little chart. The true polygon normal
                # still offsets the rays and occludes nearby objects.
                coeff = np.zeros((len(detail),3,3), np.float32)
                coeff[:,0,:] = np.asarray(detail,np.float32)[:,9:12]
                for n, items in curved.items():
                    ids,uv,ns = zip(*items)
                    xy = np.ones((len(ids),n,3), np.float64)
                    xy[:,:,1:] = uv
                    coeff[list(ids)] = np.linalg.pinv(xy,rcond=1.e-4) @ np.asarray(ns, np.float64)
                smooth["normals"] = coeff
            np.savez(temp / (path+".npz"), layout=np.asarray(layout, np.int32),
                     charts=np.asarray(regions, np.float32), triangles=np.asarray(triangles, np.float32),
                     lights=np.asarray(sources, np.float32), **smooth)
    nodes = {}
    total = 0
    for group, surfaces in meshes.items():
        movable = group in mounts
        packed = furniture if movable else house
        points, polygons, grain, light, colors, smooth = [], [], [], [], [], []
        custom = any(s[-1] for s in surfaces)
        for idx, p, uv, st, color, cross, normals in surfaces:
            polygons.append(tuple(range(len(points), len(points)+len(p))))
            points.extend(p)
            if custom:
                # Zero tells Blender to keep the polygon's own normal.
                smooth.extend(normals or [(0,0,0)]*len(p))
            grain.extend((u, 1-v) for u, v in uv)
            colors.extend([(*color, a) for a in cross])
            if idx == -1:
                light.extend([(0., 0.)]*len(p))
                continue
            x, y, w, h, turn = packed[idx]
            for s, t in st:
                if turn:
                    s, t = t, s
                light.append(((x+.5+s*(w-1))/SIZE, 1-(y+.5+t*(h-1))/SIZE))
        if movable:
            frame = mounts[group][1]
            mat = np.asarray((frame.x, frame.y, frame.z), np.float32).T
            points = (np.asarray(points,np.float32)-np.asarray(frame.base,np.float32)) @ mat
            if custom:
                smooth = np.asarray(smooth, np.float32) @ mat
        m = bpy.data.meshes.new(group)
        m.from_pydata(points, [], polygons)
        m.update()
        if custom:
            m.normals_split_custom_set_from_vertices(smooth)
        for label, coords in [("Surface", grain), ("Illumination", light)]:
            uv = m.uv_layers.new(name=label)
            uv.uv.foreach_set("vector", np.asarray(coords, np.float32).reshape(-1))
        c = m.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        c.data.foreach_set("color", np.asarray(colors, np.float32).reshape(-1))
        m.color_attributes.active_color_index = 0
        nodes[group] = m
        count = len(points)-2*len(polygons)
        total += count
        print(group, count, "triangles")
    print("Scene:", len(nodes), "meshes,", total, "triangles")
    objects = {}
    for name in list(mounts) + [n for n in nodes if n not in mounts]:
        o = bpy.data.objects.new(name, nodes.get(name))
        bpy.context.scene.collection.objects.link(o)
        objects[name] = o
        if name in mounts:
            parent, pivot = mounts[name]
            xf = pivot.matrix()
            if parent:
                o.parent = objects[parent]
                xf = mounts[parent][1].matrix().inverted() @ xf
            o.matrix_basis = xf
            if not o.data:
                o.empty_display_type = 'ARROWS'
                o.empty_display_size = .08
    bpy.context.view_layer.update()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(out/"lodge.glb"), export_format='GLB', export_yup=True,
                              export_animations=False, export_texcoords=True,
                              export_materials='NONE', export_attributes=False,
                              export_vertex_color='ACTIVE', export_active_vertex_color_when_no_material=True,
                              export_normals=True, export_cameras=False)
