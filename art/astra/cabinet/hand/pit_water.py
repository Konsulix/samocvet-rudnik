"""Blender 5.2 -b --factory-startup -P pit_water.py
Only the water, centred on the tapered handle of machine.glb. Coordinates
are in lap radii, +Y up, +Z towards the worker's fingertips. No room bake.
"""
from pathlib import Path
import bpy
import numpy as np

OUT = Path(__file__).resolve().parents[4] / "godot/assets/cabinet3d/pit_water.glb"
H = .004
LO = np.array([-.569, -.23, -.48], np.float32)
HI = np.array([.30, 1.01, .23], np.float32)


def union(a, b, k):
    return np.minimum(a, b) - .25 / k * np.maximum(k - np.abs(a-b), 0)**2


def stroke(grid, control, k, aspect=(1, 1, 1)):
    """A chain of tapered volumes. Work only in a narrow band of each."""
    pts = np.array(control, np.float32)
    scale = np.array(aspect, np.float32)
    lo = np.floor(((pts[:, :3] - pts[:, 3:]*scale).min(0)-k-.02-LO)/H).astype(int).clip(0)
    hi = np.ceil(((pts[:, :3] + pts[:, 3:]*scale).max(0)+k+.02-LO)/H).astype(int)
    region = tuple(slice(a, b) for a, b in zip(lo, np.minimum(hi, grid.shape)))
    xyz = [(x*H+a)/r for x, a, r in zip(np.ogrid[region], LO, scale)]
    x, y, z = (x.astype(np.float32) for x in xyz)
    pts[:, :3] /= scale
    skin = np.full(grid[region].shape, 1., np.float32)
    for (a, b, c, r), end in zip(pts, pts[1:]):
        dx, dy, dz, dr = end - [a, b, c, r]
        t = ((x-a)*dx+(y-b)*dy+(z-c)*dz)/max(dx*dx+dy*dy+dz*dz, 1.e-8)
        t = t.clip(0, 1)
        dist = np.sqrt((x-a-t*dx)**2 + (y-b-t*dy)**2 + (z-c-t*dz)**2) - (r+t*dr)
        skin = union(skin, dist, .007)
    grid[region] = union(grid[region], skin, k)


# Little finger first. Centre line from the raised knuckle to the pad.
# The handle has a radius of .062 at the pommel, only .036 at the index.
FINGERS = [
    [(-.101,.106,.019,.046), (-.108,.063,.073,.036), (-.104,.026,.097,.038),
     (-.103,-.021,.088,.033), (-.099,-.059,.071,.034), (-.092,-.084,.034,.032)],
    [(-.028,.123,.038,.049), (-.032,.070,.081,.040), (-.031,.017,.096,.042),
     (-.030,-.033,.084,.037), (-.027,-.076,.053,.038), (-.022,-.091,-.008,.036)],
    [(.047,.128,.044,.051), (.046,.067,.080,.042), (.047,.011,.085,.044),
     (.043,-.039,.075,.039), (.040,-.073,.041,.039), (.037,-.079,-.025,.037)],
    [(.122,.108,.032,.046), (.121,.058,.072,.039), (.121,.008,.085,.041),
     (.118,-.034,.073,.036), (.113,-.067,.046,.036), (.102,-.085,-.002,.034)],
    # Opposed thumb. Pass behind the spindle, fold across the index pad.
    [(.068,.135,-.119,.065), (.118,.087,-.098,.058), (.152,.034,-.077,.049),
     (.163,-.017,-.052,.044), (.157,-.059,-.023,.043), (.130,-.096,.013,.039)]
]


def mould():
    field = np.full(np.ceil((HI-LO)/H).astype(int), 1., np.float32)
    # Heel, palm and the slightly cupped ridge across the knuckles.
    stroke(field, [(-.059,.211,-.162,.085), (-.035,.172,-.105,.100),
                   (-.004,.133,-.049,.104), (.005,.115,.008,.086)], .022, (1.42,.63,.95))
    stroke(field, [(-.101,.11,-.108,.058), (-.101,.095,-.027,.047)], .045, (.88,1.05,1))
    stroke(field, [(.018,.138,-.118,.083), (.075,.106,-.070,.062)], .043)
    # The broad root twists into a cord with a last swelling of water.
    stroke(field, [(-.052,.199,-.141,.089), (-.094,.235,-.178,.090),
                   (-.158,.261,-.199,.096), (-.212,.296,-.207,.083),
                   (-.259,.349,-.198,.064), (-.286,.403,-.185,.043),
                   (-.289,.445,-.165,.028), (-.277,.475,-.155,.017),
                   (-.258,.501,-.153,.016), (-.243,.532,-.148,.033),
                   (-.231,.560,-.140,.046), (-.212,.586,-.135,.038),
                   (-.194,.609,-.134,.024), (-.184,.638,-.132,.005)], .047, (1.06,1.,.91))
    # Rivulets roll around the outside of the bend.
    stroke(field, [(-.082,.236,-.116,.035), (-.142,.268,-.128,.041),
                   (-.188,.303,-.138,.034), (-.249,.355,-.159,.022),
                   (-.277,.414,-.162,.014)], .024)
    stroke(field, [(-.171,.244,-.180,.060), (-.245,.277,-.176,.037),
                   (-.300,.364,-.183,.020), (-.302,.408,-.179,.012)], .023)
    # Keep narrow channels all the way round the folded digits. A fused
    # fingertip would pull its neighbour with it when the grip opens.
    area = tuple(slice(a,b) for a,b in zip(np.floor(([-.18,-.16,-.22]-LO)/H).astype(int),
                                           np.ceil(([.23,.23,.17]-LO)/H).astype(int)))
    digits = []
    for j, points in enumerate(FINGERS):
        if j != 4:
            x, y, z, r = points[0]
            stroke(field, [(-.053+.57*x,.212,-.158,.039),
                           (.87*x-.018,y+.052,-.057,r*.80), (x,y,z,r)], .018, (.93,.93,1.))
        finger = np.full_like(field, 1.)
        stroke(finger, points, .01, (.96,1.,1.))
        digits.append(finger[area].copy())
    d = np.sort(digits, axis=0)
    split = (d[1]-d[0])*.5
    level = np.arange(area[1].start,area[1].stop,dtype=np.float32)[None,:,None]*H+LO[1]
    gap = np.minimum(.0055-split,.063-level)
    surface = -union(-d[0], -gap, .009)
    field[area] = union(field[area], surface, .017)
    # An unbroken grip around the wood, with the crease at its two ends.
    x, y, z = np.ogrid[tuple(slice(0, n) for n in field.shape)]
    x, y, z = [a.astype(np.float32)*H+b for a,b in zip((x,y,z), LO)]
    radius = np.interp(x, [-.173,-.151,-.11,.071,.107,.135,.16], [.049,.061,.062,.036,.037,.047,.038])
    wood = np.maximum(np.sqrt(y*y+z*z)-radius+.001, np.abs(x+.0065)-.1665)
    field[:] = -union(-field, wood, .008)
    return field


def surface(field):
    """Surface nets. Average zero crossings around each mixed cell."""
    inside = field < 0
    sides = []
    for axis in range(3):
        i = np.argwhere(np.diff(inside, axis=axis))
        j = i.copy()
        j[:, axis] += 1
        a, b = field[tuple(i.T)], field[tuple(j.T)]
        hit = i.astype(float)
        hit[:, axis] += a/(a-b)
        axes = np.eye(3, dtype=int)
        u, v = axes[(axis+1)%3], axes[(axis+2)%3]
        corners = np.stack((i, i-u, i-u-v, i-v), axis=1)
        corners[a>0] = corners[a>0, ::-1]
        sides.append((np.ravel_multi_index(tuple(corners.transpose(2,0,1)), field.shape), hit))
    quad = np.concatenate([q for q, _ in sides])
    hit = np.concatenate([p for _, p in sides])
    cells, ids, count = np.unique(quad.ravel(), return_inverse=True, return_counts=True)
    verts = np.stack([np.bincount(ids, p.repeat(4))/count for p in hit.T], axis=-1)
    return LO + H*verts, ids.reshape(-1,4)


def skinning(p):
    # First UV is distance along each bent finger, second is which one.
    # No skeleton or animation data is needed in the mobile scene.
    uv = np.zeros((len(p),2))
    closest = np.full(len(p), .038)
    for digit, points in enumerate(FINGERS, 1):
        for j, (a,b) in enumerate(zip(points, points[1:])):
            d = np.subtract(b,a)
            t = ((p-a[:3])@d[:3]/(d[:3]@d[:3])).clip(0,1)
            dist = np.linalg.norm(p-a[:3]-t[:,None]*d[:3],axis=1)-a[3]-d[3]*t
            use = dist < closest
            closest[use] = dist[use]
            uv[use,0] = (j+t[use])*.2
            uv[use,1] = digit
    return uv


def soften(p, n, field):
    # Short-range occlusion between the fingers. Long-range shading is live.
    ao = np.zeros(len(p))
    for reach in [.013,.028,.052,.09]:
        ids = np.rint((p+n*reach-LO)/H).astype(int).clip(0, np.array(field.shape)-1)
        ao += np.clip(1.-field[tuple(ids.T)]/reach, 0., 1.)*.25
    return 1.-ao


def make():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    field = mould()
    p, q = surface(field)
    print("Surface:", len(p), "vertices", flush=True)
    mesh = bpy.data.meshes.new("Pit water")
    # Keep model axes during decimation, convert to Blender axes at export.
    mesh.from_pydata(p.tolist(), [], q.tolist())
    mesh.update()
    obj = bpy.data.objects.new("Grip", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    smooth = obj.modifiers.new("Meniscus", 'SMOOTH')
    smooth.factor = .62
    smooth.iterations = 4
    bpy.ops.object.modifier_apply(modifier=smooth.name)
    reduce = obj.modifiers.new("Folds", 'DECIMATE')
    reduce.ratio = min(1., 8700/(len(q)*2))
    reduce.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=reduce.name)
    mesh = obj.data
    mesh.polygons.foreach_set('use_smooth', np.ones(len(mesh.polygons), bool))
    p = np.array([v.co[:] for v in mesh.vertices])
    n = np.array([v.normal[:] for v in mesh.vertices])
    uv = skinning(p)
    ao = soften(p, n, field)
    # Blender flips V when writing glTF.
    uv[:,1] = 1.-uv[:,1]
    loop = [l.vertex_index for l in mesh.loops]
    layer = mesh.uv_layers.new(name="Curl")
    layer.data.foreach_set("uv", uv[loop].astype(np.float32).ravel())
    attr = mesh.color_attributes.new(name="Seams", type='FLOAT_COLOR', domain='POINT')
    attr.data.foreach_set("color", np.stack([ao,ao,ao,np.ones_like(ao)],1).astype(np.float32).ravel())
    mesh.vertices.foreach_set("co", (p[:,[0,2,1]]*[1,-1,1]).astype(np.float32).ravel())
    mesh.update()
    print("Grip:", len(p), "vertices", len(mesh.polygons), "triangles", flush=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT), export_format='GLB', export_materials='NONE',
        export_vertex_color='ACTIVE', export_animations=False, export_cameras=False, export_lights=False)


if __name__ == "__main__":
    make()
