"""Build the Phoenix's flight feathers and three fitted capes in Blender.

blender -b -P <absolute>/model.py -- <absolute scratch folder> [--scene]
godot --resolution 320x240 --path godot --script <absolute>/pack.gd -- <same folder> save=astra_phoenix3

Geometry is in the scan's coordinates (+Y up, +Z to the bill). Only the
editable preview is converted to Blender axes. No head, neck or bird in
the flight mesh. The left arm is an independently animated reflection.
"""
import json
from math import cos, sin, pi, tau, sqrt
from pathlib import Path
import random
import struct
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
SCANS = HERE.parents[2] / "godot/assets/specimen/beasts"
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = Path(ARGS[0])
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
V = Vector
R = random.Random(9011)
rand = R.uniform
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def ramp(a, b, x):
    s = min(1., max(0., (x-a)/(b-a)))
    return s*s*(3.-2.*s)


def bezier(a, b, c, d, t):
    u = 1.-t
    p = a*u**3 + 3.*b*t*u*u + 3.*c*t*t*u + d*t**3
    v = (b-a)*u*u + 2.*(c-b)*u*t + (d-c)*t*t
    return p, v.normalized()


def blender(p):
    return p[0], -p[2], p[1]


class Plumes:
    """One indexed batch. Attributes stay constant on a vane except for
    its camber, local coordinates and the shade cast on its root."""
    def __init__(self):
        self.verts = []
        self.faces = []
        self.count = 0

    def loft(self, curve, up, half, joints, size, mark, light=1., primary=0.,
             roll=0., roundness=.55, slant=.11, steps=17, cols=6, train=False):
        a, b, c, d = curve
        seed = R.random()
        first = len(self.verts)
        phase = seed*tau
        self.count += 1
        for j in range(steps+1):
            t = j/steps
            p, tangent = bezier(a, b, c, d, t)
            side = tangent.cross(up).normalized()
            assert side.length > .98
            twist = roll*t*t + .045*sin(phase+5.*t)
            side = side*cos(twist) + tangent.cross(side)*sin(twist)
            normal = side.cross(tangent).normalized()
            # Full, rounded inner web. The long primaries have the
            # distinctly notched, narrow fingers of a soaring raptor.
            w = max(0., sin(pi*t**(1.63 if train else 1.07)))**roundness
            if primary:
                w *= 1. - .31*primary*ramp(.55, .81, t)
            w = .014 + .986*w
            for k in range(cols+1):
                x = 2.*k/cols-1.
                lobe = 1. + x*slant + .044*sin(t*12.+phase+x)
                if x < 0 and primary:
                    lobe *= 1.-.33*primary*ramp(.50, .58, t)
                u = x*lobe
                cup = (.18 + .09*sin(2.6*t+phase)) * x*x + .079*abs(x)
                q = p + (side*u-normal*cup)*half*w
                n = (normal + side*(.48*x+.14*sin(x*3.1))).normalized()
                shade = light*(.67+.33*ramp(.03,.61,t))
                data = [*q, *n, seed, size, mark, shade, x, t, *joints, *a, half]
                self.verts.append(data)
                if not j or not k:
                    continue
                i = first + j*(cols+1) + k
                h = i-cols-1
                self.faces.extend([(h-1, h, i-1), (i-1, h, i)])

    def occlusion(self, name):
        """Short-range hemispherical visibility at each vertex. The opposing
        vane covers only part of the sky when it lifts clear of its neighbour."""
        ray = BVHTree.FromPolygons([v[:3] for v in self.verts], self.faces, all_triangles=True)
        reach = 22. if name == 'flight' else .088
        directions = []
        for i in range(24):
            h = sqrt((i+.5)/24.)
            r = sqrt(1.-h*h)
            a = tau*.618034*i
            directions.append((r*cos(a),r*sin(a),h))
        for v in self.verts:
            n = V(v[3:6])
            y = n.orthogonal().normalized()
            x = n.cross(y)
            p = V(v[:3])+n*reach*.006
            blocked = 0.
            for u, w, h in directions:
                _, _, _, hit = ray.ray_cast(p,x*u+y*w+n*h,reach)
                if hit is not None:
                    blocked += 1.-ramp(.0,reach,hit)
            v[9] *= 1.-.94*blocked/len(directions)

    def save(self, name):
        if name != "cascade":
            self.occlusion(name)
        values = np.asarray(self.verts, dtype="<f4")
        indices = np.asarray(self.faces, dtype="<i4")
        xyz = values[indices, :3]
        areas = np.linalg.norm(np.cross(xyz[:, 1]-xyz[:, 0], xyz[:, 2]-xyz[:, 0]), axis=1)
        assert np.isfinite(values).all() and areas.min() > 1e-13
        assert np.min(np.linalg.norm(values[:, 3:6], axis=1)) > .999
        assert values[:, 6:10].min() >= 0. and values[:, 6:10].max() <= 1.
        print(name, self.count, 'vanes', len(values), 'verts', len(indices), 'triangles, min cross', areas.min())
        with (OUT / (name+".raw")).open("wb") as stream:
            stream.write(struct.pack("<II", len(values), len(indices)))
            stream.write(values.tobytes())
            stream.write(indices.tobytes())
        if "--scene" not in ARGS or name == "cascade":
            return
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([blender(v) for v in values], [], [tuple(reversed(f)) for f in self.faces])
        mesh.update()
        mesh.polygons.foreach_set('use_smooth', np.ones(len(mesh.polygons), dtype=bool))
        assert not mesh.validate(verbose=True)
        for tag, start, end in [('Vane', 10, 12), ('Elbow.Wrist', 12, 14)]:
            uv = mesh.uv_layers.new(name=tag)
            for loop in mesh.loops:
                uv.data[loop.index].uv = values[loop.vertex_index, start:end]
        for tag, col in [('seed', 6), ('row', 7), ('mark', 8), ('shade', 9), ('width', 17)]:
            attr = mesh.attributes.new(tag, 'FLOAT', 'POINT')
            attr.data.foreach_set("value", values[:, col].copy())
        roots = mesh.attributes.new('roots', 'FLOAT_VECTOR', 'POINT')
        roots.data.foreach_set('vector', np.array([blender(v[14:17]) for v in values], dtype='f').ravel())
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if name == 'flight':
            obj.scale = (.008,)*3
            obj.modifiers.new('Port wing', 'MIRROR')
        else:
            obj.location = ((('raven','hornbill','spoonbill').index(name)-1)*2.1, 0., -1.6)


def flight():
    """Right wing at the top of the stroke. Forearm and hand at different
    depths. Each family sits forward of the shafts of the preceding one."""
    out = Plumes()
    shoulder = V((6., -3., 0.))
    elbow = V((48., 25., -20.))
    wrist = V((82., 108., 9.))
    knuckle = V((131., 150., -7.))

    def arm(f):
        if f < 0:
            s = 1.+f
            return shoulder.lerp(elbow, s)+Y*(6.*sin(pi*s)), (ramp(.44,1.,s),0.)
        if f < 1:
            return elbow.lerp(wrist, f)+V((-5., 5., 6.))*sin(f*pi), (1., 0.)
        s = f-1.
        return wrist.lerp(knuckle, s)+V((-4., 7., 8.))*sin(s*pi), (1., ramp(0.,.44,s))

    def flight_feather(root, tip, half, joints, bow, rank, kind, finger=0., shadow=1., twist=None):
        axis = tip-root
        across = axis.cross(Z).normalized()
        arch = min(half*1.14, axis.length*.115)
        bend = across*bow
        b = root+axis*.31+bend+Z*(arch*.78)
        c = root+axis*.75+bend*.88+Z*arch
        if finger:
            c += Y*(-12.*finger)+Z*rand(-8.,4.)
        roll = rand(-.49,.46) if twist is None else twist
        steps = 33 if kind < .2 else (21 if kind < .49 else 13)
        out.loft((root, b, c, tip), Z, half, joints, kind, rank, shadow,
                 finger, roll, .34 if finger else rand(.41,.6),
                 -.23 if finger else rand(-.20,.04), steps, 10 if kind < .2 else 6)

    # P1 at the carpal end. The longest four never touch at their tips.
    # Bending towards the trailing edge makes the last third sweep up.
    fan = [(140,-13), (159,5), (176,26), (193,49), (205,77),
           (215,112), (215,151), (207,188), (189,221), (163,238)]
    for i, (x, y) in enumerate(fan):
        f = i/9.
        finger = ramp(.24,.74,f)
        root, _ = arm(1.04+.95*f**.89)
        root += V((rand(-1.,1.), -4., -8.+5.*f))
        tip = V((x+rand(-2.,2.), y+rand(-3.,3.), -24.+22.*f-13.*sin(4.6*f)+rand(-3.,3.)))
        flight_feather(root, tip, (16.9-4.1*f)*rand(.95,1.04),
                       (1.,1.), 14.+11.*sin(f*3.2), f, .0, finger, .97,
                       -.12-.32*f+rand(-.16,.22))

    # Inner secondaries are shorter, round and tightly lapped. Their roots
    # run up the ulna, with the innermost tertials shielding the elbow.
    for i in range(14):
        f = i/13.
        root, joints = arm(.035+.93*f)
        root += V((0.,-7.,-4.+rand(-1.2,1.2)))
        tip = V((50.+82.*f+7.*sin(pi*f), -76.+51.*f*f-11.*sin(3.9*f),
                 -36.+11.*f+5.*sin(pi*1.5*f)))
        tip += V((rand(-2.,2.), rand(-3.,3.), rand(-4.,4.)))
        flight_feather(root, tip, rand(9.7,12.9), joints, 7.+9.*f, f, .14,
                       shadow=rand(.72,.97))
    for i in range(8):
        f = i/7.
        root, joints = arm(-.96+.93*f)
        tip = V((24.+22.*f, -44.-36.*f+rand(-6.,4.), -31.+rand(-3.,6.)))
        flight_feather(root, tip, 9.1, joints, 5.+f*7., f, .16, shadow=.88)

    # Greater, median, lesser and marginal coverts, growing across the
    # folds. Keep the knuckle proud, leave the palm's leading edge slim.
    for row, (count, span, half, z, kind) in enumerate([
            (26,75.,11.,6.,.32),(30,52.,9.2,16.,.48),
            (36,34.,7.4,22.,.63),(38,21.,5.6,25.,.78)]):
        for i in range(count):
            f = (i+rand(-.22,.22))/(count-1)
            f = max(0.,min(1.,f))
            q = -1.+f*(2.93-.042*row)
            root, joints = arm(q)
            hand = ramp(.74,1.94,q)
            wrist_tip = sin(pi*ramp(-.65,1.79,q))
            root += V((rand(-2.,2.)-row*.6, row*1.6+rand(-2.,2.),
                       z+rand(-1.,1.)+4.*wrist_tip))
            length = span*(.60+.40*ramp(-.94,.5,q))*(1.-.28*hand)*rand(.91,1.08)
            angle = -.15+.68*ramp(-1.,.0,q)+.31*ramp(.02,.84,q)+1.55*hand
            angle += rand(-.15,.16)-.14*row/3.
            axis = V((sin(angle),-cos(angle),-.18-.27*hand))
            end = root+axis*length
            end.z += -3.+rand(-3.,3.)
            flight_feather(root, end, half*rand(.83,1.16), joints,
                           length*rand(.06,.17), f, kind, shadow=rand(.79,1.0))
    # Three separate thumb feathers. Short, narrow leading-edge down
    # breaks the contour between wrist and shoulder.
    for i in range(3):
        root = wrist + V((-6.+i*2.,-7.,27.))
        end = root+V((11.+11.*i,41.+5.*i,-8.))
        flight_feather(root,end,6.1,(1.,.76),7.,i/2.,.84,twist=.26)
    for i in range(42):
        f = i/41.
        root, joints = arm(-.97+f*2.7)
        root += V((rand(-4.,4.),rand(-2.,4.),rand(18.,26.)))
        end = root + V((rand(1.,10.),rand(-17.,-8.),rand(-5.,3.)))
        flight_feather(root,end,rand(1.9,4.2),joints,3.,f,.94,shadow=rand(.61,.86))
    out.save("flight")
    # Emission sites sampled on the curved webs. Each tiny billboard
    # stores its original feather's pin, joint weights, rank and station.
    flakes = Plumes()
    rnd = np.random.default_rng(4130)
    pts = np.array(out.verts)
    tris = np.array(out.faces)
    xyz = pts[tris,:3]
    area = np.linalg.norm(np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0]),axis=1)
    for face in rnd.choice(len(tris), 1960, p=area/area.sum()):
        pick = rnd.dirichlet([1.,1.,1.]) @ pts[tris[face]]
        a = len(flakes.verts)
        n = V(pick[3:6]).normalized()
        seed = rnd.random()
        for u,w in [(-1.,-1.),(1.,-1.),(1.,1.),(-1.,1.)]:
            origin = V(pick[:3])+V((u,w,0.))*.1
            flakes.verts.append([*origin,*n,*pick[6:9],pick[11],u,w,*pick[12:17],seed])
        flakes.faces.extend([(a,a+1,a+2),(a,a+2,a+3)])
    flakes.save("cascade")

def cape(name):
    """Comb feather tracts on the actual exterior of the cranium. Choose
    roots with rays from outside the scan, never on a hidden eye wall."""
    model = json.loads((SCANS / (name+".json")).read_text())
    part = model['parts']['cranium']
    mesh = BVHTree.FromPolygons(np.array(part['v']).reshape(-1, 3).tolist(),
                                np.array(part['f']).reshape(-1, 3).tolist(),
                                all_triangles=True)
    out = Plumes()
    eye = V(model['lm']['eye_front'])
    radius = model['lm']['eye_r']
    cy, slope, last, scale, rows = {
        'raven': (.053,.105,.115,1.,11),
        'hornbill': (-.015,.15,.035,.92,10),
        'spoonbill': (-.10,.166,-.115,.76,9),
    }[name]

    def tuft(p, n, axis, length, width, lift, size, light, mark=0., train=False):
        axis -= n*axis.dot(n)
        if axis.length < .02:
            return
        axis.normalize()
        cross = axis.cross(n).normalized()
        drift = cross*rand(-.165,.165)*length
        p = p - n*.005
        b = p + (axis*.286 + n*(.08+lift*.48))*length
        c = p + (axis*.68 + n*(.14+lift*.67))*length + drift*.46
        d = p + (axis + n*(lift+rand(-.067,.064)))*length + drift
        if train:
            d += V((0.,-.23,-.11))*length
        out.loft((p,b,c,d), n, width, (0.,0.), size, mark, light,
                 roll=rand(-.51,.51), roundness=rand(.39,.55) if train else rand(.48,.74),
                 slant=rand(-.17,.17), steps=18 if train else 13,
                 cols=6 if train else 4, train=train)

    for row in range(rows):
        f = row/(rows-1)
        rear = 1.-ramp(.02,.46,f)
        front = ramp(.59,1.,f)
        zbase = -.632+f*(last+.632)
        spacing = .317 if f<.5 else .264
        max_angle = 2.67 - .61*front
        if name == 'spoonbill':
            spacing *= 1.15
        for col in range(-10,11):
            angle = (col+.5*(row%2)+rand(-.09,.09))*spacing
            if abs(angle)>max_angle:
                continue
            z = zbase + scale*(.022*sin(3.*angle+1.4)+rand(-.011,.011))
            radial = V((sin(angle), cos(angle), 0.))
            origin = V((0., cy+slope*z, z))
            p, normal, _, dist = mesh.ray_cast(origin+radial*.6,-radial,.58)
            if p is None or dist>.57:
                continue
            if normal.dot(radial)<0:
                normal = -normal
            if normal.dot(radial)<.18:
                continue
            lateral = eye.copy()
            lateral.x *= 1. if p.x>0 else -1.
            rel = p-lateral
            if rel.length<radius*1.06 or (rel.yz.length<radius*.79 and abs(p.x)>.04):
                continue
            n = (radial*1.62+normal).normalized()
            fan = ramp(.42,1.76,abs(angle))
            axis = V((rand(-.11,.11),-slope-.25*fan+rand(-.13,.14),-1.))
            length = (.196+.096*rear-.096*front+.041*fan)*scale*rand(.87,1.11)
            near = rel + axis*max(0.,min(-rel.dot(axis),length))
            if near.length < radius*1.18:
                axis += rel.normalized()*1.34
                length *= .59
            half = length*rand(.155,.212)*(1.+.21*front)
            height = .14+.16*rear+.063*fan+rand(.0,.11)
            size = max(.15, min(1., length/.274))
            light = (.67+.3*ramp(-.97,.34,radial.y))*rand(.8,1.)
            tuft(p,n,axis,length,half,height,size,light,.32*rear)
            if row in (0,1,2) and (col+row)%2==0:
                long = length*rand(1.13,1.42)
                tuft(p,n,axis+V((.15*radial.x,-.14,0.)),long,long*.176,
                     .32+.18*rear,1.,.98,1. if row==1 and col%4==1 else .27,True)
            if R.random() < .47:
                tuft(p,n,axis+V((rand(-.4,.4),-.32,0.)),length*.71,
                     half*.49,height+.17,size*.63,light*.93)
    # Brow and cheek arcs keep a negative space around the orbital rim.
    for sign in (-1,1):
        for i in range(19):
            a = tau*i/19.
            along = V((0.,sin(a),cos(a)))
            origin = V((sign*.48, eye.y,eye.z)) + along*radius*1.11
            p, n, _, dist = mesh.ray_cast(origin,-sign*X,.47)
            if p is None or dist>.44:
                continue
            axis = along*.85-Z*.52
            length = radius*rand(.52,1.02)
            tuft(p, (sign*X + along*.25).normalized(), axis, length, length*.25,
                 rand(.19,.42),.28,.97)
    if name == 'spoonbill':
        # Its eye takes most of the available skull. Long, swept nape
        # plumes grow from behind the socket, rising clear of the ferns
        # on the supporting stone without obstructing the bill.
        for row in range(3):
            for col in range(-10,11):
                a = (col+.38*(row%2)+rand(-.18,.18))*.181
                radial = V((sin(a),cos(a),0.))
                z = -.682+.019*row+rand(-.007,.007)
                p, _, _, _ = mesh.ray_cast(V((0.,-.222,z))+radial*.6,-radial,.59)
                if p is None:
                    continue
                p -= .004*radial
                lift = (radial+Y*(.29+rand(-.09,.12))).normalized()
                span = (.60-.14*row)*rand(.89,1.08)
                b = p+span*(lift*.34-Z*.16)
                c = p+span*(lift*.78-Z*.54+Y*.16)
                d = p+span*(lift*(.67+.12*abs(sin(a)))-Z*.89+Y*.106)
                d += V((rand(-.03,.03),rand(-.041,.033),rand(-.05,.05)))
                wide = span*rand(.081,.121)
                out.loft((p,b,c,d),(radial+Z*.73).normalized(),wide,(0.,0.),
                         .94-.18*row,.66 if col%5==1 else .27,.96,
                         roll=rand(-.41,.4), roundness=rand(.41,.57),train=True)
    out.save(name)


def coals():
    """A tileable solid field, used on bone and fire. Store true 3D cell
    distances, not an image projected on the surface of the beak."""
    rng = np.random.default_rng(9072)
    n = 96
    xyz = np.indices((n, n, n), dtype=np.float32)/n
    def noise(period):
        lattice = rng.random((period,period,period), dtype=np.float32)
        cell = (xyz*period).astype(np.int32)
        r = (xyz*period-cell).astype(np.float32)
        t = r*r*(3.-2.*r)
        total = np.zeros_like(xyz[0])
        for offset in np.ndindex(2,2,2):
            weight = np.ones_like(total)
            ids = []
            for axis, k in enumerate(offset):
                weight *= t[axis] if k else (1.-t[axis])
                ids.append((cell[axis]+k)%period)
            total += lattice[tuple(ids)]*weight
        return total
    field = np.zeros((n,n,n,4),dtype=np.float32)
    field[...,0] = .42*noise(6)+.28*noise(12)+.18*noise(24)+.12*noise(48)
    field[...,1] = noise(4)
    for channel, period in ((2,6),(3,13)):
        coord = xyz*period
        for k in range(3):
            coord[k] += .46*(noise(5)-.5)+.22*(noise(15)-.5)+.066*(noise(32)-.5)
        cell = np.floor(coord).astype(np.int32)
        grains = .09+.82*rng.random((3,period,period,period), dtype=np.float32)
        f1, f2 = np.full_like(coord[0],8.), np.full_like(coord[0],8.)
        for off in np.ndindex(3,3,3):
            corner = [cell[k]+off[k]-1 for k in range(3)]
            ids = tuple(c%period for c in corner)
            r2 = np.zeros_like(f1)
            for k in range(3):
                delta = (coord[k]-corner[k]).astype(np.float32)-grains[k][ids]
                r2 += delta*delta
            f2 = np.minimum(f2, np.maximum(f1,r2))
            f1 = np.minimum(f1,r2)
        field[...,channel] = np.sqrt(f2)-np.sqrt(f1)
    np.rint(255.*np.clip(field,0.,1.)).astype(np.uint8).tofile(OUT / "coals.raw")


if "--wing" in ARGS or "--capes" not in ARGS:
    flight()
if "--wing" not in ARGS:
    for beast in ('raven','hornbill','spoonbill'):
        R.seed(361+len(beast))
        cape(beast)
    if "--capes" not in ARGS:
        coals()
if "--scene" in ARGS:
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "Phoenix.blend"))
