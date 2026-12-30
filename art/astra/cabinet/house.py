# the cabinet's grey model, sizes in metres:  blender -b -P house.py -- <out dir> [furn] [pics=phone,wide,out]
# wall k (1..8) looks at 45*(k-1) degrees clockwise from +Y; wall 1 the stones, 2 the big window, 3 the fire, 4 the door,
# 5 the winter garden, 6 the jewels, 7 the tapestry, 8 the bench and its niche
import bpy, bmesh, sys, os
from math import *
from mathutils import Vector, Matrix
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; FURN='furn' in A
PICS=next((a[5:].split(',') for a in A if a.startswith('pics=')),['phone','wide','out'])
R=4.4; AP=R*cos(pi/8); SIDE=2*R*sin(pi/8); H=3.1; DOME=2.15; RING=0.42; T=0.16   # corner radius, wall distance, wall width, wall and dome heights
GW=SIDE-.3; GD=2.3; GS=1.95; RIDGE=2.95; GDOOR=2.35; GSTEP=0.14       # the garden: width, depth, where its vault springs, the step up
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene; C=S.collection
def mat(n,c,rough=.7,alpha=1,emit=0):
    m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=rough; b.inputs['Alpha'].default_value=alpha
    if emit: b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=emit
    if alpha<1: m.surface_render_method='BLENDED'
    return m
WOOD=mat('wood',(.20,.095,.045)); PLAST=mat('plaster',(.13,.17,.15),.9); STONE=mat('stone',(.16,.15,.14),.9); FLOOR=mat('floor',(.10,.05,.028),.45)
BLUE=mat('ceiling',(.018,.03,.075),.8); BAR=mat('bar',(.05,.04,.035)); FIRE=mat('fire',(1,.35,.06),emit=9); LAMP=mat('lamp',(1,.6,.25),emit=14)
GREEN=mat('green',(.06,.13,.04)); BRASS=mat('brass',(.55,.36,.12),.35); CLOTH=mat('cloth',(.22,.04,.05)); GREY=mat('furniture',(.30,.24,.19)); GEM=mat('gem',(.35,.2,.8),.2,emit=1.2); SNOW=mat('ground',(.10,.13,.2)); 
def mesh(n,v,f,m,smooth=False):
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(x) for x in v],[],f); me.update()
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(n,me); me.materials.append(m); C.objects.link(o)
    return o
def frame(k): # wall k: x to the right as seen from inside, y outward, z up, the origin on the inner face at the floor
    a=radians(45*(k-1)); out=Vector((sin(a),cos(a),0)); right=Vector((cos(a),-sin(a),0))
    M=Matrix((right,out,Vector((0,0,1)))).transposed().to_4x4(); M.translation=out*AP; return M
def box(n,k,x,y,z,m):  # ranges on wall k
    F=frame(k) if k else Matrix()
    v=[F@Vector((X,Y,Z)) for Z in z for Y in y for X in x]
    return mesh(n,v,[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)],m)
def arch(w,z0,spring,n=20,rise=None):  # an arched outline, counter-clockwise
    r=w/2; h=r if rise is None else rise
    if h==0: return [(-r,z0),(r,z0),(r,spring),(-r,spring)]
    return [(-r,z0),(r,z0)]+[(r*cos(pi*i/n),spring+h*sin(pi*i/n)) for i in range(n+1)]
def prism(n,k,o,y0,y1,m):
    F=frame(k); L=len(o); v=[F@Vector((x,y,z)) for y in (y0,y1) for x,z in o]
    return mesh(n,v,[tuple(range(L)),tuple(range(L,2*L))]+[(i,(i+1)%L,(i+1)%L+L,i+L) for i in range(L)],m)
def cut(o,c):
    b=o.modifiers.new('c','BOOLEAN'); b.object=c; b.operation='DIFFERENCE'; b.solver='EXACT'
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='c'); 
def drop(c): bpy.data.objects.remove(c)
def bar(n,k,p,q,w,m):   # a stick between two points of wall k
    F=frame(k) if k else Matrix(); p=F@Vector(p); q=F@Vector(q); d=(q-p); z=d.normalized(); u=z.orthogonal().normalized(); t=z.cross(u)
    v=[a+u*s*w/2+t*r*w/2 for a in (p,q) for s,r in((-1,-1),(1,-1),(1,1),(-1,1))]
    return mesh(n,v,[(0,1,2,3),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],m)
# walls
W=SIDE/2+.06
holes={2:arch(2.5,.62,1.55,n=32),4:arch(1.05,0,2.1,rise=0),5:arch(GW,GSTEP,GDOOR,rise=0)}
for k in range(1,9):
    if k==5: continue   # the room and the garden are one space
    low=box('dado%d'%k,k,(-W,W),(-.035,T),(0,.85),WOOD if k not in(3,) else STONE); up=box('wall%d'%k,k,(-W,W),(0,T),(.85,H),PLAST)
    if k in holes:
        c=prism('cut',k,holes[k],-.5,.6,WOOD); cut(low,c); cut(up,c); drop(c)
        o=holes[k]; hw=o[1][0]; o2=arch(hw*2+.28,o[0][1]-.12,1.55,n=32) if k==2 else arch(hw*2+.28,o[0][1],o[2][1]+.18,rise=0)
        fr=prism('frame%d'%k,k,o2,-.07,T+.03,WOOD); c=prism('cut',k,o if k==2 else [(x,z-1 if z<=GSTEP else z) for x,z in o],-.5,.6,WOOD); cut(fr,c); drop(c)
    if k==8:
        c=box('cut',k,(-.9,.9),(-.2,.3),(1.42,2.12),WOOD); cut(up,c); drop(c)
        box('nback',k,(-.9,.9),(.28,.33),(1.42,2.12),STONE)
        box('nsill',k,(-1.12,1.12),(-.2,.3),(1.34,1.43),WOOD); box('nhead',k,(-1.12,1.12),(-.16,.3),(2.10,2.24),WOOD); box('ncorn',k,(-1.2,1.2),(-.24,.05),(2.24,2.31),WOOD)
        for x in(-.99,-.31,.31,.99): box('npost',k,(x-(.09 if abs(x)>.5 else .05),x+(.09 if abs(x)>.5 else .05)),(-.12,.3),(1.43,2.10),WOOD)
        for x in(-.65,0,.65):
            for q in(-1,1): bar('nb',k,(x+q*.27,-.04,1.93),(x+q*.08,-.04,2.11),.06,WOOD)
            box('nped',k,(x-.16,x+.16),(.02,.24),(1.43,1.5),STONE)
        for x in(-.95,.95): bar('nbr',k,(x,-.02,1.05),(x,-.17,1.36),.09,WOOD)
    box('plate%d'%k,k,(-W,W),(-.10,T),(H,H+.2),WOOD)
    for s in(-1,1):  # braces from the posts to the plate
        if k!=3: bar('brace',k,(s*(SIDE/2-.05),-.03,H-.5),(s*(SIDE/2-.5),-.03,H+.03),.1,WOOD)
# posts, ribs, ring
def dome(t): return R+(RING-R)*t, H+.2+DOME*t   # straight rafters, as the real octagon cabins have
N=1
for i in range(8):
    a=radians(22.5+45*i); d=Vector((sin(a),cos(a),0)); s=Vector((cos(a),-sin(a),0)); w=.12
    v=[d*r+s*q+Vector((0,0,z)) for z in(0,H+.2) for r,q in((R-.17,-w),(R+.1,-w),(R+.1,w),(R-.17,w))]
    mesh('post',v,[(0,1,2,3),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)],WOOD)
    v=[];f=[]
    for j in range(N+1):
        r,z=dome(j/N); n=Vector((DOME,R-RING)).normalized(); 
        for b,q in((-.22,-.085),(-.22,.085),(.03,.085),(.03,-.085)): v.append(d*(r+n.x*b)+s*q+Vector((0,0,z+n.y*b)))
    for j in range(N):
        for q in range(4): f.append((j*4+q,j*4+(q+1)%4,j*4+4+(q+1)%4,j*4+4+q))
    mesh('rib',v,f+[(0,1,2,3),tuple(N*4+q for q in range(4))],WOOD)
# ceiling: every field bends one way only, so it can be boarded or glazed
for k in range(1,9):
    e=[radians(45*(k-1)+x) for x in(-22.5,22.5)]; P=lambda t,u:(lambda r,z:(Vector((sin(e[0]),cos(e[0]),0))*(1-u)+Vector((sin(e[1]),cos(e[1]),0))*u)*r+Vector((0,0,z)))(*dome(t))
    if k!=5:
        v=[P(j/N,u) for j in range(N+1) for u in(0,1)]; mesh('field%d'%k,v,[(2*j,2*j+1,2*j+3,2*j+2) for j in range(N)],BLUE)
        bar('jack',0,P(.0,.5)-Vector((0,0,.09)),P(.97,.5)-Vector((0,0,.09)),.12,WOOD); bar('purlin',0,P(.5,0)-Vector((0,0,.16)),P(.5,1)-Vector((0,0,.16)),.13,WOOD)
    else:
        for u in(.25,.5,.75): bar('g',0,P(0,u),P(1,u),.06,WOOD)
        for t in(.2,.4,.6,.8): bar('g',0,P(t,.02),P(t,.98),.035,BAR)
bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=RING+.1,depth=.24,location=(0,0,H+.2+DOME),rotation=(0,0,pi/8)); bpy.context.object.data.materials.append(WOOD)
# floor
v=[Vector((sin(radians(22.5+45*i))*(R+.2),cos(radians(22.5+45*i))*(R+.2),0)) for i in range(8)]; mesh('floor',v,[tuple(range(8))],FLOOR)
for i in range(-24,25):
    x=i*.27/2*2
    l=min(AP,(R*sqrt(2)*.0+AP*sqrt(2)-abs(x))) if abs(x)<AP else 0
    if l>0: box('gap',0,(x-.006,x+.006),(-l,l),(0,.002),BAR)
# the window bars
q0=1.25; zs=1.55
for x in(-.625,0,.625): bar('m',2,(x,.06,.62),(x,.06,zs+(sqrt(q0*q0-x*x) if x==0 else 0)),.09 if x==0 else .05,WOOD)
for z in(1.08,zs): bar('m',2,(-q0,.06,z),(q0,.06,z),.05,WOOD)
for d in(-1,1):   # crossing tracery in the round head
    A0=[(d*q0-d*q0*cos(pi/3*i/8),zs+q0*sin(pi/3*i/8)) for i in range(9)]
    for a,b in zip(A0,A0[1:]): bar('m',2,(a[0],.06,a[1]),(b[0],.06,b[1]),.05,WOOD)
# the door, ajar towards the garden
F=frame(4); d=prism('door',4,arch(1.03,.02,2.08,rise=0),.02,.08,WOOD)
# the fire
c=prism('cut',3,arch(1.15,.22,1.0,rise=0),-1,.02,WOOD); b=box('hearth',3,(-.95,.95),(-.55,0),(0,1.35),STONE); cut(b,c); drop(c)
box('mantel',3,(-1.05,1.05),(-.66,0),(1.35,1.47),STONE); box('step',3,(-1.0,1.0),(-.85,-.5),(0,.12),STONE); box('back',3,(-.6,.6),(-.03,.0),(.1,1.3),BAR)
box('breast',3,(-.72,.72),(-.42,0),(1.47,3.34),STONE)
box('stack',3,(-.45,.45),(T,T+.55),(-.3,6.0),STONE)
for x in(-.2,0,.2): bar('flame',3,(x,-.25,.2),(x*.6,-.25,.62-abs(x)*.6),.13,FIRE)
# the winter garden: one space with the room; its glass breaks at the eaves and goes on almost level, so the far end stays tall.
# end=flat - a straight end; end=bay - three-sided, as the house itself
END=next((a[4:] for a in A if a.startswith('end=')),'bay'); g=T; e=g+GD; r=GW/2; W5=SIDE/2
zr=lambda y:H+.2-.20*y
PTS=[(-r,0),(-r,e),(r,e),(r,0)] if END=='flat' else [(-r,0),(-r,e-.95),(-r+.95,e+.15),(r-.95,e+.15),(r,e-.95),(r,0)]
F5=frame(5); v=[F5@Vector((x,y,z)) for z in(-.1,GSTEP) for x,y in PTS]; n5=len(PTS)
mesh('gfloor',v,[tuple(range(n5)),tuple(range(n5,2*n5))]+[(i,(i+1)%n5,(i+1)%n5+n5,i+n5) for i in range(n5)],STONE)
for (x0,y0),(x1,y1) in zip(PTS,PTS[1:]):
    L=hypot(x1-x0,y1-y0); m=max(2,round(L/.62)); at=lambda t:(x0+(x1-x0)*t,y0+(y1-y0)*t)
    d=Vector((x1-x0,y1-y0,0)).normalized(); o=Vector((-d.y,d.x,0)); 
    kv=[F5@(Vector((x,y,z))+o*q) for z in(GSTEP-.24,.62) for q in(0,.12) for x,y in((x0,y0),(x1,y1))]
    mesh('gknee',kv,[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)],STONE)
    bar('gsill',5,(x0,y0,.65),(x1,y1,.65),.09,WOOD); bar('gplate',5,(x0,y0,zr(y0)-.05),(x1,y1,zr(y1)-.05),.13,WOOD)
    bar('gtr',5,(x0,y0,2.15),(x1,y1,2.15),.05,BAR)
    for i in range(m+1):
        x,y=at(i/m); c=i in(0,m) and y>.01; bar('gm',5,(x,y,.62),(x,y,zr(y)-.05),.12 if c else .045,WOOD if c else BAR)
yend=lambda x: e if END=='flat' else (e+.15 if abs(x)<=r-.95 else e+.15-(abs(x)-(r-.95))*1.1/.95)
for u in(.25,.5,.75): x=(2*u-1)*W5; bar('g',5,(x,0,zr(0)),(x,yend(x),zr(yend(x))),.06,WOOD)
for y in(.8,1.6): bar('g',5,(-r if y<=e-.95 or END=='flat' else -r+(y-(e-.95))*.95/1.1,y,zr(y)),(r if y<=e-.95 or END=='flat' else r-(y-(e-.95))*.95/1.1,y,zr(y)),.035,BAR)
bar('geave',5,(-r,0,zr(0)),(r,0,zr(0)),.07,WOOD)
# bench round the corner, beds of earth, the telescope
box('bench',5,(-r+.02,-r+.47),(g+.1,e-1.0),(GSTEP,.58),WOOD); box('seat',5,(-r+.02,-r+.49),(g+.1,e-1.0),(.58,.66),CLOTH)
box('bed',5,(r-.42,r-.02),(g+.1,e-1.0),(GSTEP,.42),WOOD); box('earth',5,(r-.39,r-.05),(g+.13,e-1.03),(.42,.46),GREEN)
c0=(.22,e-.6,1.22)
for q in(0,120,240): bar('leg',5,c0,(.22+.28*sin(radians(q)),e-.6+.28*cos(radians(q)),GSTEP),.03,BRASS)
bar('tube',5,(.1,e-.92,1.06),(.36,e-.25,1.5),.1,BRASS)
# the lantern under the ring, two on the posts by the garden
bar('chain',0,(0,0,H+DOME),(0,0,3.65),.02,BAR); bar('lantern',0,(0,0,3.35),(0,0,3.65),.2,LAMP)
for s in(-1,1): bar('lamp',5,(s*(SIDE/2-.02),-.2,1.95),(s*(SIDE/2-.02),-.2,2.13),.12,LAMP)
if FURN:
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=1.75,depth=.02,location=(0,0,.012)); bpy.context.object.data.materials.append(CLOTH)
    box('f',1,(-1.35,1.35),(-.62,-.04),(0,.9),GREY)
    for x in(-1,1): box('f',1,sorted((x*1.35,x*1.28)),(-.52,-.04),(.9,2.45),GREY)
    box('f',1,(-1.42,1.42),(-.58,-.02),(2.45,2.58),GREY)
    for x in(-.84,0,.84): bar('s',1,(x,-.28,.92),(x,-.28,1.5+(.12 if x==0 else 0)),.46,GEM)
    box('f',2,(-.95,.95),(-1.15,-.4),(.72,.79),GREY); box('f',2,(-.93,-.45),(-1.12,-.43),(0,.72),GREY); box('f',2,(.45,.93),(-1.12,-.43),(0,.72),GREY)
    box('f',8,(-1.4,1.4),(-.82,-.05),(.84,.94),GREY)
    for x in(-1.28,1.28): box('f',8,(x-.09,x+.09),(-.76,-.09),(0,.84),GREY)
    bar('wheel',8,(-.6,-.43,.95),(-.6,-.43,1.04),.62,BRASS)
    for x in(-.65,0,.65): bar('s',8,(x,.13,1.5),(x,.13,1.78),.17,GEM)
    box('f',6,(-.9,.9),(-.45,-.04),(0,.8),GREY); box('f',6,(-.8,.8),(-.08,-.04),(.95,2.0),CLOTH)
    box('t',7,(-.8,.8),(-.07,-.04),(.35,2.35),CLOTH)
    box('t',7,(-.35,.35),(-.75,-.25),(0,.4),GREY); bar('s',7,(0,-.5,.4),(0,-.5,1.0),.45,GEM)
# outside, light, sky
mesh('ground',[(-40,-40,-.3),(40,-40,-.3),(40,40,-.3),(-40,40,-.3)],[(0,1,2,3)],SNOW)
def light(t,n,p,e,c,size=.1,rot=None):
    l=bpy.data.lights.new(n,t); l.energy=e; l.color=c; o=bpy.data.objects.new(n,l); o.location=p; C.objects.link(o)
    if t=='POINT': l.shadow_soft_size=size
    else: l.angle=.02
    if rot: o.rotation_mode='QUATERNION'; o.rotation_quaternion=Vector(rot).to_track_quat('-Z','Y')
    return o
light('POINT','fire',frame(3)@Vector((0,-.75,.55)),110,(1,.42,.12),.15); light('POINT','lantern',(0,0,3.2),130,(1,.62,.3),.12)
for s in(-1,1): light('POINT','l',frame(5)@Vector((s*(SIDE/2-.05),-.38,2.0)),20,(1,.58,.25),.06)
moon=Vector((.10,1,-.80)); light('SUN','moon',(0,-10,10),2.6,(.55,.7,1),rot=moon)
light('POINT','niche',frame(8)@Vector((0,-.05,2.0)),5,(1,.62,.3),.05)
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.022,.045,.13,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
S.render.engine='BLENDER_EEVEE'; S.eevee.taa_render_samples=24; S.view_settings.view_transform='AgX'; S.view_settings.exposure=.6
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); C.objects.link(co); S.camera=co; cam.clip_start=.05
def shot(name,p,look,vfov,w,h):
    co.location=p; co.rotation_mode='QUATERNION'; co.rotation_quaternion=(Vector(look)-Vector(p)).to_track_quat('-Z','Y')
    cam.sensor_fit='VERTICAL'; cam.angle=radians(vfov); S.render.resolution_x=w; S.render.resolution_y=h; S.render.filepath=os.path.join(OUT,name+'.png'); bpy.ops.render.render(write_still=True)
D=lambda deg:Vector((sin(radians(deg)),cos(radians(deg)),0)); Z=Vector((0,0,1))
if 'phone' in PICS:
    for k in range(1,9): d=D(45*(k-1)); shot('phone_%d'%k,d*-1.75+Z*1.6,d*3+Z*1.85,75,390,844)
if 'wide' in PICS:
    shot('front',D(22.5)*-3.1+Z*1.6,D(22.5)*2+Z*1.75,70,1600,900); shot('back',D(202.5)*-3.1+Z*1.6,D(202.5)*2+Z*1.75,70,1600,900)
if 'try' in PICS:
    d=D(180); shot('phone_5',d*-1.75+Z*1.6,d*3+Z*1.85,75,390,844); shot('back',D(202.5)*-3.1+Z*1.6,D(202.5)*2+Z*1.75,70,1600,900)
if 'out' in PICS:
    light('SUN','day',(0,0,9),2.2,(1,.95,.9),rot=(-.3,.5,-.8)); shot('outside',D(150)*13.5+Z*6.2,Z*2.0+D(180)*.8,38,1200,900)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'house.blend'))
