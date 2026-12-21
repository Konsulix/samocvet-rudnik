"""Blender -b -P art/astra/lapidary4_vault.py from project root.
Static dressing beyond the lap. Points below are in Godot coordinates (Y up).
"""
import bpy
import bmesh
import random
from math import pi, tau, sin, cos, sqrt
from mathutils import Vector
from pathlib import Path

random.seed(317)
rand = random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True)
groups = {}


def v(x, y, z):
    return Vector((x, -z, y))


def batch(name):
    if name not in groups:
        groups[name] = bmesh.new()
    return groups[name]


def box(mat, x, y, z, w, h, d, bevel=0, angle=0):
    bm = batch(mat)
    verts = bmesh.ops.create_cube(bm, size=1, calc_uvs=False)['verts']
    c, s = cos(angle), sin(angle)
    for p in verts:
        a, b, t = p.co
        p.co = v(x + w*a*c - h*t*s, y + w*a*s + h*t*c, z - d*b)
    if bevel:
        edges = list({e for p in verts for e in p.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect='EDGES')


def rod(mat, a, b, r, r2=None, n=8):
    bm = batch(mat)
    a, b = v(*a), v(*b)
    delta = b-a
    rot = delta.to_track_quat('Z', 'Y')
    pts = bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r,
                                 radius2=r if r2 is None else r2, depth=delta.length)['verts']
    for p in pts:
        p.co = rot @ p.co + (a+b)/2


def turn(mat, x, y, z, profile, n=32, smooth=True):
    bm = batch(mat)
    prev = None
    for level, radius in profile:
        ring = [bm.verts.new(v(x+radius*cos(tau*i/n), y+level, z-radius*sin(tau*i/n))) for i in range(n)]
        if prev is None:
            bm.faces.new(ring[::-1])
        else:
            for i in range(n):
                f = bm.faces.new([prev[i-1],prev[i],ring[i],ring[i-1]])
                f.smooth = smooth
        prev = ring
    if mat != 'Chimney':
        bm.faces.new(ring)


def band(mat, x, y, z, r, h=.012, n=24):
    turn(mat, x,y,z, [(0, r*.94),(h*.25,r),(h*.76,r),(h,r*.94)],n)


def hoop(mat, x, y, z, r, wire, a=0, b=tau, n=32):
    def p(i):
        t = a+(b-a)*i/n
        return (x + cos(t)*r, y+sin(t)*r, z)
    for i in range(n):
        rod(mat, p(i),p(i+1),wire,n=6)


# Recessed leaded lancet with a deep splayed reveal, iron ties and moon beyond.
cx, cy, cz = .84, .64, -1.84
R = .309
for side in [-1,1]:
    inner = cx+side*R
    box('Mortar',inner+side*1.6,.27,cz-.15,3.2,3.5,.20)
    for row in range(-4,6):
        x = inner
        while abs(x-inner)<2.6:
            width = rand(.29,.64)
            box('Ashlar', x+side*width*.5,cy+(row+.5)*.24,cz+rand(-.018,.01),
                width-.006, .235,.21,rand(.009,.022))
            x += width*side
    for row in range(5):
        box('Lintel',inner+side*.061,cy-.117-row*.234,cz+.093,.124,.23,.22,.012)
    for j in range(3):
        box('Lead',inner-side*j*.008,.18,cz+.06-j*.078,.025,.94,.06,.008)
for j in range(15):
    a = (j+.5)*pi/15
    box('Lintel',cx+.369*cos(a),cy+.369*sin(a),cz+.084,.144 if j==7 else .136,.08,.23,.009,a)
box('Mortar',cx,cy+.79,cz-.07,.82,.86,.27)
box('Sill',cx,-.242,cz+.12,.99,.094,.50,.017)
box('Sill',cx,-.312,cz+.09,.866,.067,.37,.012)
box('Night',cx,cy-.18,cz-.39,1.08,1.76,.04)
turn('Moon',cx-.135,.279,cz-.29,[(i*.01,sqrt(max(.000001,.084**2-(i*.01-.084)**2))) for i in range(18)],24)
hoop('Lead',cx,cy,cz,R-.01,.021,0,pi)
hoop('Lead',cx,cy+.023,cz+.02,.136,.013)
for i in [-1,1]:
    hoop('Lead',cx+i*.145,cy-.116,cz+.02,.145,.012,0,pi)
    rod('Lead',(cx+i*.284,-.22,cz),(cx+i*.284,cy,cz),.015)
rod('Lead',(cx,-.22,cz+.02),(cx,cy-.105,cz+.02),.014)
for y in [-.05,.226,.503]:
    box('Lead',cx,y,cz,.6,.015,.022,.003)
for side in [-1,1]:
    for j in range(-5,12):
        points = []
        for i in range(101):
            x = (i-50)*.006
            y = -.2+j*.158 + x*side*1.52
            if -.2<=y<=cy+sqrt(R**2-x*x): points.append((cx+x,y,cz-.018))
        if len(points)>1: rod('Lead',points[0],points[-1],.0042,n=4)
# Corner buttress, dark box shelves and drawers.
for j in range(9):
    box('Ashlar',-1.10,-.62+j*.246,-.94,.37,.242,1.74,.026)
    box('Lintel',-1.08,-.62+j*.246,-.20,.34,.241,.34,.026)
# Curved ribs of the vault crown the back wall.
for i in range(15):
    a = .12+i*(pi-.24)/14
    box('Ashlar', .02+1.14*cos(a), .10+1.14*sin(a), -1.02, .285,.238,.32,.017,a)
    box('Lintel', .02+.999*cos(a), .10+.999*sin(a), -.871, .063,.209,.118,.008,a)
for x in [-.8,.26,1.39]:
    box('Timber',x,.04,-1.34,.08,2.4,.51,.008)
    for k in [-1,1]: box('Bronze',x+k*.030,.04,-1.078,.006,2.4,.01)
for y in [-.41,.03,.514,.89]:
    box('Timber',-.27,y,-1.33,1.1,.051,.51,.006)
    box('Bronze',-.27,y-.006,-1.07,1.06,.006,.008)
for row in range(4):
    for i in range(4):
        x,y = -.65+i*.253,.113+row*.107
        box('Timber',x,y,-1.255,.249,.103,.313,.006)
        box('Burl',x,y,-1.084,.218,.080,.027,.008)
        box('Bronze',x,y,-1.068,.108,.042,.008,.003)
        box('Paper',x,y+.004,-1.062,.083,.025,.006)
        rod('Brass',(x,y-.008,-1.06),(x,y-.008,-1.037),.005,.014,10)
for i in range(11):
    h = rand(.16,.31)
    x = -.69+i*.068
    box('Binding',x,.54+h*.5,-1.27,.064,h,.31,.008)
    for dy in [.032,.044,h-.026]:
        box('Bronze',x,.54+dy,-1.111,.063,.005,.01)
for y in [-.44,-.103]:
    box('Timber',0,y-.04,-.79,3.1,.079,.646,.008)
    box('Bronze',0,y-.019,-.462,3.1,.01,.017)
# A turned brass student lamp with oil reservoir, wick wheel, fluted chimney,
# embossed copper shade, vents, a hanging ring and two wire stays.
X,Y,Z = -.425,-.041,-.70
for i in range(2):
    box('Binding',X,-.088+i*.031,Z,.415,.031,.405,.005)
    box('Paper',X,-.088+i*.031,Z+.008,.403,.020,.405,.002)
turn('Bronze',X,Y,Z,[(0,.170),(.01,.177),(.03,.175),(.036,.16),(.055,.159),(.061,.139),
    (.08,.11),(.093,.08),(.127,.072),(.142,.088),(.155,.131),(.184,.15),
    (.217,.157),(.244,.15),(.276,.119),(.284,.083),(.297,.072),(.337,.071)])
for y,r in [(.012,.18),(.05,.164),(.121,.084),(.203,.159),(.231,.159),(.284,.09),(.327,.077),(.356,.082)]:
    band('Brass',X,Y+y,Z,r)
for i in range(24):
    a=i*tau/24
    x,z = X+.072*cos(a),Z+.072*sin(a)
    rod('Brass',(x,Y+.324,z),(x,Y+.36,z),.004,n=5)
rod('Bronze',(X,Y+.305,Z),(X+.127,Y+.305,Z+.068),.012)
rod('Brass',(X+.12,Y+.305,Z+.065),(X+.145,Y+.305,Z+.078),.026,n=16)
turn('Chimney',X,Y,Z,[(.356,.068),(.38,.095),(.421,.111),(.456,.112),(.488,.10),
    (.54,.066),(.574,.057),(.707,.056),(.734,.064)])
turn('Wick',X,Y,Z,[(.36,.018),(.375,.035),(.407,.038),(.447,.022),(.504,.005),(.522,.001)],16)
for side in [-1,1]:
    x = X+.145*side
    rod('Brass',(X+.094*side,Y+.255,Z),(x,Y+.362,Z),.008)
    rod('Brass',(x,Y+.362,Z),(x,Y+.62,Z),.008)
turn('Copper',X,Y,Z,[(.606,.296),(.617,.291),(.634,.264),(.662,.184),(.699,.111),(.722,.088),(.739,.084)])
# Separate inner reflector with a warm enamel finish.
turn('Enamel',X,Y,Z,[(.601,.288),(.602,.287)])
for y,r in [(.603,.303),(.62,.288),(.702,.118),(.73,.097),(.782,.10),(.82,.063)]:
    band('Brass',X,Y+y,Z,r)
for i in range(16):
    x,z = X+.081*cos(i*pi/8),Z+.081*sin(i*pi/8)
    rod('Copper',(x,Y+.74,z),(x,Y+.787,z),.009,n=6)
turn('Bronze',X,Y,Z,[(.787,.099),(.80,.094),(.818,.068),(.835,.034),(.857,.023)])
hoop('Brass',X,Y+.914,Z,.06,.009)
for i in range(18):
    a=tau*i/18
    x,z=cos(a),sin(a)
    for r1,h1,r2,h2 in [(.29,.616,.184,.662),(.184,.662,.111,.699)]:
        rod('Bronze',(X+x*r1,Y+h1,Z+z*r1),(X+x*r2,Y+h2,Z+z*r2),.002,n=5)
    rod('Brass',(X+x*.131,Y+.647,Z+z*.131),(X+x*.18,Y+.649,Z+z*.18),.004,n=5)
# Vials of abrasive, ground stoppers and paper labels.
def flask(x,y,z,r,h,mat):
    turn(mat,x,y,z,[(0,.86*r),(.032*h,r),(.55*h,r),(.607*h,.94*r),
        (.72*h,.39*r),(.81*h,.39*r),(.82*h,.52*r),(.87*h,.52*r),(.88*h,.36*r)],16)
    band('Bronze',x,y+h*.782,z,r*.44,h*.032,16)
    rod('Cork',(x,y+h*.88,z),(x,y+h,z),r*.355,r*.405,12)
    band('Paper',x,y+h*.18,z,r*1.025,h*.263,16)
    for j in range(7):
        a = j*.21-.76
        start = (x+sin(a)*r*1.04,y+h*.306,z+cos(a)*r*1.04)
        rod('Binding',start,(start[0]+.002,start[1]+h*rand(.013,.066),start[2]),.002,n=4)
    for t in [.18,.421]:
        band('Bronze',x,y+h*t,z,r*1.035,h*.018,16)

for x,z,r,h,m in [(.097,-.845,.105,.375,'Amber'),(.238,-.873,.061,.335,'Jade'),
    (.011,-.606,.048,.172,'Jade'),(.677,-.93,.071,.32,'Jade'),(.89,-.816,.099,.395,'Amber'),
    (.751,-.64,.061,.209,'Amber'),(.931,-.562,.067,.27,'Jade'),(-.786,-.71,.075,.29,'Amber')]:
    flask(x,-.103,z,r,h,m)
# Pair of brass dividers and little rock-crystal points.
for side in [-1,1]:
    rod('Brass',(.736,.445,-.581),(.736+side*.116,-.103,-.581),.014,.0025)
hoop('Brass',.736,.443,-.581,.038,.009)
rod('Bronze',(.658,.224,-.58),(.814,.224,-.58),.006)
for base in [-.71,.415,.94]:
    for i in range(11):
        x,z=base+rand(-.093,.093),rand(-.646,-.54)
        h=rand(.03,.155)
        mid=(x+rand(-.04,.04),-.103+h*.78,z)
        rod('Quartz',(x,-.103,z),mid,.032,.024,6)
        rod('Quartz',mid,(mid[0]+.003,-.103+h,z),.024,.001,6)
# Planar UVs for timber and stone. Draw in batches by finish.
triangles=0
for name,bm in groups.items():
    bm.normal_update()
    uv = bm.loops.layers.uv.new()
    for f in bm.faces:
        axes=sorted(range(3),key=lambda j: abs(f.normal[j]))[:2]
        for loop in f.loops:
            loop[uv].uv = tuple(loop.vert.co[j] for j in axes)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    triangles+=len(bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(bpy.data.materials.new(name))
print('VAULT',len(groups),triangles)
bpy.ops.export_scene.gltf(filepath=str(Path.cwd()/'godot/assets/lapidary/vault.glb'),
    export_format='GLB', export_yup=True, export_animations=False)
