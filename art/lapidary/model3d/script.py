import bpy,math,os,sys
from math import sin,cos,pi,sqrt
from mathutils import Vector as V
from pathlib import Path
os.chdir(Path(__file__).parent)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def material(name):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    t=mat.node_tree
    p=t.nodes.get('Principled BSDF')
    def tex(tag,y):
        n=t.nodes.new('ShaderNodeTexImage')
        n.location=(-700,y)
        n.image=bpy.data.images.load(os.path.abspath(name+'_'+tag+'.jpg'))
        if tag!='color': n.image.colorspace_settings.name='Non-Color'
        return n.outputs[0]
    link=t.links.new
    link(tex('color',400),p.inputs['Base Color'])
    sep=t.nodes.new('ShaderNodeSeparateColor')
    sep.location=(-360,0)
    link(tex('MR',40),sep.inputs[0])
    link(sep.outputs[1],p.inputs['Roughness'])
    link(sep.outputs[2],p.inputs['Metallic'])
    n=t.nodes.new('ShaderNodeNormalMap')
    n.location=(-360,-270)
    link(tex('normal',-300),n.inputs[1])
    link(n.outputs[0],p.inputs['Normal'])
    return mat
mats=[material('foundry'),material('lap'),material('belt')]
Z=V((0,0,1)); X=V((1,0,0)); Y=V((0,1,0)); O=Z*0
A=V((.916,-.401,0)).normalized(); B=Z.cross(A)
W=V((1.245,.24,.382))
L=W+.115*A-.78*B-.595*Z
total=0
def start():
    global vs,fs,uvs,ids
    vs=[];fs=[];uvs=[];ids=[]
def face(indices,k,uv):
    fs.append(indices);ids.append(int(k==8))
    if k==9: uvs.extend(uv)
    elif k==8: uvs.extend([(.5+.490234*v.x,.5+.490234*v.y) for v in [vs[j] for j in indices]])
    else: uvs.extend([(.018+.964*u,1-(k+.066+.868*v)/8) for u,v in uv])
def finish(name,origin=O):
    global total
    me=bpy.data.meshes.new(name)
    me.from_pydata([v-origin for v in vs],[],fs)
    me.materials.append(mats[2 if name=='Belt' else 0])
    if 1 in ids: me.materials.append(mats[1])
    me.polygons.foreach_set('material_index',ids)
    me.uv_layers.new().data.foreach_set('uv',[f for uv in uvs for f in uv])
    import bmesh; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bm.to_mesh(me); bm.free(); me.update()
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    me.set_sharp_from_angle(angle=math.radians(42))
    ob=bpy.data.objects.new(name,me);sc.collection.objects.link(ob);ob.location=origin
    count=sum(len(f)-2 for f in fs);total+=count
    print(name,count,'total',total,flush=True)
    start()
    return ob
def strip(a,b,n,k,v,w):
    for i in range(n):
        j=(i+1)%n
        face([a+i,a+j,b+j,b+i],k,[(i/n,v),((i+1)/n,v),((i+1)/n,w),(i/n,w)])
def lat(c,axis,profile,k,n=24,scale=1):
    c=V(c);axis=axis.normalized()
    u=X if abs(axis.z)>.99 else Z.cross(axis).normalized()
    v=axis.cross(u)
    rings=[]
    for z,r in profile:
        rings.append(len(vs))
        vs.extend(c+axis*z+r*(cos(i*2*pi/n)*u+sin(i*2*pi/n)*v*scale) for i in range(n))
    closed=profile[0]==profile[-1]
    for j in range(len(profile)-1):
        strip(rings[j],rings[j+1],n,k if type(k)==int else k[j],j/(len(profile)-1),(j+1)/(len(profile)-1))
    if not closed:
        for j in (0,-1):
            order=list(range(n))
            if j==0:order.reverse()
            face([rings[j]+i for i in order],k if type(k)==int else k[j],[(.5+.49*cos(i*2*pi/n),.5+.49*sin(i*2*pi/n)) for i in order])
def cyl(c,a,z,t,r,k,n=24,e=0,scale=1):
    p=[(z,r),(t,r)] if not e else [(z,r-e),(z+e,r),(t-e,r),(t,r-e)]
    lat(c,a,p,k,n,scale)
def tube(points,r,k,n=7,up=None,flat=1):
    pts=list(map(V,points))
    if len(pts)>=4 and (n<=8 or k==1):
        def smooth(seq):
            a=[seq[0]]+seq+[seq[-1]]
            result=[]
            for i in range(1,len(a)-2):
                result.extend([a[i],(9*(a[i]+a[i+1])-a[i-1]-a[i+2])/16])
            return result+[seq[-1]]
        pts=smooth(pts)
        if type(r)==list:r=smooth(r)
    for j,p in enumerate(pts):
        d=(pts[min(j+1,len(pts)-1)]-pts[max(0,j-1)]).normalized()
        if j==0: u=up if up!=None else (Z if abs(d.z)<.87 else X)
        u=(u-d*d.dot(u)).normalized();v=d.cross(u)
        rad=r if type(r)!=list else r[j]
        a=len(vs)
        vs.extend(p+rad*(cos(i*2*pi/n)*u*flat+sin(i*2*pi/n)*v) for i in range(n))
        if j:strip(a-n,a,n,k,(j-1)/(len(pts)-1),j/(len(pts)-1))
    for idx,rev in [(a,False),(a-n*(len(pts)-1),True)]:
        order=list(range(n))
        if rev: order.reverse()
        face([idx+i for i in order],k,[(.5+.48*cos(i*2*pi/n),.5+.48*sin(i*2*pi/n)) for i in order])
def path(c,u,v,coords,r,k,n=7,flat=1):
    tube([c+x*u+y*v for x,y in coords],r,k,n,u.cross(v),flat)
start()
lat(O,Z,[(-.06,.986),(-.055,1),(-.006,1),(0,.994)],[7,7,8],112)
finish('Disc')
lat(O,Z,[(0,.11),(.005,.112),(.027,.112),(.032,.105),(.033,.043),(.049,.043),(.056,.035)],[3,1,2,1,2,1],36)
finish('Hub')
lat(O,Z,[(-.352,.862),(-.34,.922),(-.321,.944),(-.303,.944),(-.296,.927),(-.11,.927),(-.093,.964),(-.076,.97),(-.06,.966)],[6,0,1,2,0,3,1,6],64)
cyl(O,Z,-.125,-.113,.934,1,64)
for ang in [-.76,.76,2.38,-2.38]:
    D=X*sin(ang)-Y*cos(ang);T=Z.cross(D)
    C=.983*D
    cyl(C,Z,-.45,-.387,.14,3,14,.014)
    for i in [-1,0,1]:
        P=C+i*.071*T
        cyl(P+.044*D,Z,-.447,-.393,.062,1,10,.012)
        path(P,D,Z,[(.085,-.401),(.098,-.372),(.075,-.354),(.03,-.35),(-.018,-.302),(-.028,-.224),(-.06,-.195),(-.084,-.217)],[.028,.037,.039,.037,.032,.037,.033,.016],1 if i else 2,8)
    path(C,D,Z,[(.025,-.368),(-.052,-.341),(-.105,-.276),(-.092,-.218)],[.073,.089,.079,.062],0,10)
    for i in [-1,0,1]:
        cyl(C+i*.071*T-.37*Z,D,.122,.138,.022,2,10,.005)
# raised cartouche
for k,width,height,y in [(3,.246,.083,-.944),(2,.236,.075,-.953),(1,.228,.068,-.958)]:
    w=width;h=height
    shape=[(-w+.025,-h),(w-.025,-h),(w,-h+.024),(w,h-.024),(w-.025,h),(-w+.025,h),(-w,h-.024),(-w,-h+.024)]
    a=len(vs)
    for depth in [y+.052,y]:
        vs.extend(V((x,depth,z-.211)) for x,z in shape)
    strip(a,a+8,8,k,0,1)
    face([a+8+i for i in range(8)],k,[(.5+x/(2*w),.5+z/(2*h)) for x,z in shape])
for s in [-1,1]:
    for z in [-.255,-.167]:
        cyl((s*.193,-.958,z),-Y,0,.012,.014,2,10,.004)
    def leaf(coords,r,k=1):
        tube([V((s*x,-sqrt(.929**2-x*x),z)) for x,z in coords],r,k,6,-Y,.7)
    leaf([(.245,-.287),(.304,-.271),(.36,-.227),(.429,-.19),(.498,-.18),(.54,-.15)],[.003,.009,.012,.011,.008,.002],2)
    for x,z,dx,dz in [(.29,-.273,-.016,.12),(.335,-.246,.012,.102),(.37,-.222,.073,-.055),(.414,-.2,.078,-.027),(.44,-.191,.062,.047),(.308,-.266,.091,-.019)]:
        leaf([(x,z),(x+dx*.32-.019,dz*.45+z),(x+dx*.72-.023,z+dz*.89),(x+dx,z+dz),(x+dx+.014,z+dz*.83)],[.003,.009,.016,.012,.002])
    D=V((s*.827,-.562,0))
    lat(.905*D-.204*Z,D,[(-.03,.102),(.035,.117),(.054,.112),(.055,.085),(.074,.073),(.076,.032),(.098,.032)],[0,1,2,3,0,1],22)

# bearing stand
P=W-.144*A-.382*Z
def block(c,u,v,w,l,h,t,k):
    a=len(vs)
    for z in [-t,t]:
        vs.extend(c+x*l*u+y*h*v+z*w for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)])
    strip(a,a+4,4,k,0,1)
    for order in [[3,2,1,0],[4,5,6,7]]:
        face([a+i for i in order],k,[(0,0),(1,0),(1,1),(0,1)])
block(P-.35*B-.393*Z,A,B,Z,.125,.54,.04,0)
block(P-.35*B-.354*Z,A,B,Z,.13,.54,.007,1)
for b in [-.79,.105]:
    cyl(P+b*B,Z,-.45,-.426,.095,3,10)
for b in [-.24,.13]:
    path(P,B,Z,[(b,-.36),(b*.91,-.216),(b*.4,.195),(0,.38)],[.105,.085,.05,.058],0,8)
    path(P+.066*A,B,Z,[(b,-.35),(b*.91,-.216),(b*.4,.195),(0,.38)],[.01,.012,.008,.004],1,6)
cyl(W,A,-.205,.17,.047,1,20,.005)
cyl(W,A,-.194,-.058,.083,3,20,.008)
cyl(L,A,-.35,.047,.044,1,16,.005)
lat(L,A,[(-.13,.089),(-.06,.091),(-.049,.066),(.04,.066),(.044,.075),(.057,.075),(.064,.061),(.07,.035),(.084,.032)],[0,1,3,1,2,1,3,2],20)
path(L,B,Z,[(0,-.164),(0,-.097),(0,0)],[.11,.086,.073],0,8)
finish('Base')
lat(W,A,[(-.054,.488),(-.054,.536),(-.049,.549),(-.041,.551),(-.039,.545),(.039,.545),(.041,.551),(.049,.549),(.054,.536),(.054,.488),(.045,.474),(-.045,.474),(-.054,.488)],[0,1,2,3,0,3,2,1,0,0,0,0],64)
for j in range(6):
    t=j*pi/3+.21
    D=B*cos(t)+Z*sin(t);T=A.cross(D)
    path(W,D,T,[(.065,0),(.143,.008),(.293,.043),(.411,.041),(.481,.016),(.498,.012)],[.065,.044,.031,.039,.061,.063],0,8,.61)
    path(W+.022*A,D,T,[(.1,0),(.143,.008),(.293,.043),(.411,.041),(.47,.021)],[.006,.005,.004,.005,.006],1,5)
lat(W,A,[(-.068,.085),(-.048,.107),(.045,.107),(.062,.095),(.064,.075),(.075,.067),(.076,.056),(.15,.056),(.152,.065),(.164,.065)],[1,0,0,1,3,2,3,1,2],24)
finish('Flywheel',W)
C=W+.184*A
path(C,B,Z,[(0,0),(-.006,-.066),(.04,-.158),(.052,-.217),(.047,-.247)],[.042,.029,.022,.023,.032],1,10,.63)
cyl(C,A,-.027,.028,.039,1,16,.006)
cyl(C,A,.027,.039,.02,3,12,.004)
H=C+.047*B-.247*Z
lat(H,A,[(-.023,.036),(.026,.039),(.032,.046),(.047,.046),(.053,.038),(.083,.033),(.189,.051),(.221,.055),(.247,.048),(.26,.031),(.263,.017),(.274,.014)],[1,3,2,3,5,5,5,5,5,3,1],18)
finish('Crank',W)
# closed leather drive loop
U=W+.115*A
D=(U-L).normalized();T=A.cross(D)
loops=[]
for c,r,t in [(U,.06,0),(L,.07,pi)]:
    for j in range(13):
        angle=t+pi*j/12
        q=T*cos(angle)+D*sin(angle)
        loops.append((c+q*r,q))
loops.append(loops[0])
lengths=[(b[0]-a[0]).length for a,b in zip(loops,loops[1:])]
u=0
for j,(c,q) in enumerate(loops):
    a=len(vs)
    vs.extend(c+A*x+q*y for x,y in [(-.033,-.004),(.033,-.004),(.033,.004),(-.033,.004)])
    if j:
        end=u+8*lengths[j-1]/sum(lengths)
        for i,(v,w) in enumerate([(0,1),(1,.93),(1,0),(0,.07)]):
            b=a+(i+1)%4
            face([a-4+i,b-4,b,a+i],9,[(u,v),(u,w),(end,w),(end,v)])
        u=end
finish('Belt',L)
# oil reservoir and swan neck
S=V((-1.15,.095,0))
R=S+.162*X
path(S,X,Z,[(.26,-.228),(.153,-.208),(.112,-.129),(.016,-.103),(-.035,-.106)],[.06,.054,.044,.036,.034],0,10)
cyl(S,Z,-.097,-.058,.095,1,20,.008)
cyl(S,Z,-.06,.574,.027,1,18)
for h in [-.055,.128,.537]:
    lat(S+h*Z,Z,[(0,.048),(.009,.051),(.013,.043),(.051,.042),(.056,.05),(.062,.046)],[2,3,1,3,2],16)
cyl(S+.564*Z,X,0,.112,.031,1,14,.004)
cyl(S+.151*Z,X,.03,.107,.021,1,12)
cyl(S+.151*Z,X,.092,.113,.035,2,14,.005)
lat(R,Z,[(.345,.026),(.378,.034),(.385,.062),(.418,.13),(.433,.14),(.441,.137),(.446,.132),(.686,.132),(.692,.146),(.706,.146),(.71,.129),(.731,.111),(.75,.078),(.761,.034),(.773,.034),(.778,.017),(.797,.017),(.808,.032),(.829,.027),(.84,.012)],[1,3,1,2,3,2,1,3,2,3,1,1,1,2,3,1,1,2,1],32)
for z in [.458,.671,.719]:cyl(R,Z,z,z+.006,.135 if z<.7 else .124,2,32)
for s in [-1,1]:
    for j in range(3):
        tube([R+s*x*X-sqrt(.132**2-x*x)*Y+(z+j*.031)*Z for x,z in [(0,.488),(.017,.525),(.054,.547),(.079,.537),(.066,.52),(.052,.524)]],[.003,.007,.01,.007,.005,.0015],2,6)
path(R-.132*Y,X,Z,[(0,.484),(0,.578),(0,.647)],[.002,.006,.001],2,6)
path(R,X,Z,[(0,.369),(0,.328),(.009,.312),(.029,.307),(.191,.29),(.224,.281),(.246,.26),(.254,.232),(.254,.185)],.014,1,12)
tip=R+.254*X+.174*Z
lat(tip,Z,[(0,.009),(0,.019),(.004,.023),(.008,.023),(.012,.019),(.012,.009),(0,.009)],[2,2,2,2,1,6],12)
cyl(R+.307*Z,X,.039,.063,.023,3,12,.004)
can=finish('DripCan',S)
marker=bpy.data.objects.new('DripTip',None)
sc.collection.objects.link(marker)
marker.parent=can
marker.location=tip-S
marker.empty_display_size=.01
assert total<25000
bpy.ops.export_scene.gltf(filepath=os.path.abspath('machine.glb'),export_format='GLB',export_image_format='AUTO',export_yup=True,export_tangents=True,export_animations=False)

sc.render.engine='CYCLES'
sc.cycles.samples=16
sc.cycles.use_denoising=True
sc.cycles.max_bounces=4
sc.world=bpy.data.worlds.new('Studio')
sc.world.color=(.29,.226,.183)
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.render.resolution_x=1440;sc.render.resolution_y=900
sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'
def point(ob,t):
    ob.rotation_euler=(V(t)-ob.location).to_track_quat('-Z','Y').to_euler()
def light(loc,power,color,w,h,aim=O):
    l=bpy.data.lights.new('Softbox','AREA')
    l.shape='RECTANGLE';l.size=w;l.size_y=h;l.energy=power;l.color=color
    obj=bpy.data.objects.new('Softbox',l)
    sc.collection.objects.link(obj);obj.location=loc;point(obj,aim)
light((0,-3,.03),24,(1,.68,.39),1.7,.44)
light((-2.4,-1.7,2.9),230,(1,.6,.28),1.45,2)
light((1.9,-2.5,1.35),95,(1,.83,.66),1.1,2.1)
light((.5,1.7,2.2),190,(.81,.87,1),2,.5)
light((-1.65,1.5,.9),95,(1,.47,.12),.4,1.55)
light((2.3,.7,.75),64,(1,.65,.36),.45,1.2)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.451))
ground=bpy.context.object
mat=bpy.data.materials.new('Umber');mat.diffuse_color=(.044,.021,.014,1);mat.roughness=.85
mat.use_nodes=True
bs=mat.node_tree.nodes.get("Principled BSDF")
bs.inputs["Base Color"].default_value=(.032,.013,.007,1)
bs.inputs["Roughness"].default_value=.97
bs.inputs["Specular IOR Level"].default_value=.065
ground.data.materials.append(mat)
bpy.ops.object.camera_add()
cam=sc.camera=bpy.context.object
cam.data.type='ORTHO'
for label,loc,scale,target in [('front',(.17,-6,1.04),3.32,(.17,0,.225)),('34',(3.55,-6,2.37),3.43,(.104,0,.166))]:
    cam.location=loc;cam.data.ortho_scale=scale;point(cam,target)
    sc.render.filepath=os.path.abspath('preview_'+label+'.png')
    bpy.ops.render.render(write_still=True)
