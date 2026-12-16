import bpy,math,os,sys
from math import *
from mathutils import Vector as V
from collections import defaultdict
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
X,Y,Z,O=map(V,[(1,0,0),(0,1,0),(0,0,1),(0,0,0)])
def xyz(p):return (p[0],-p[2],p[1])
def unit(a):return V(a).normalized()
def radial(a):return X*sin(a)+Z*cos(a)
def basis(axis):
 w=unit(axis);u=unit(w.cross(Z if abs(w.z)<.95 else X));return u,w.cross(u),w
mats={}
for k in ['gold','iron','lap','wood','belt']:
 m=bpy.data.materials.new(k);m.use_nodes=True;mats[k]=m
 n=m.node_tree.nodes;link=m.node_tree.links.new;bs=n.get('Principled BSDF')
 def tex(s):
  t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(k+s+'.jpg'))
  if s:t.image.colorspace_settings.name='Non-Color'
  return t.outputs[0]
 link(tex(''),bs.inputs['Base Color'])
 sep=n.new('ShaderNodeSeparateColor');link(tex('_mr'),sep.inputs[0])
 for i,key in [(1,'Roughness'),(2,'Metallic')]:link(sep.outputs[i],bs.inputs[key])
 norm=n.new('ShaderNodeNormalMap');link(tex('_n'),norm.inputs['Color']);link(norm.outputs[0],bs.inputs['Normal'])
G,I,L,W,B=mats
objs={}
def start(name,p=O):
 global verts,faces,uv,colors,pivot,node
 verts=[];faces=[];uv=[];colors=[];pivot=V(p);node=name
def vert(p):
 verts.append(xyz(V(p)-pivot));return len(verts)-1
def face(ids,m,coords=None):
 faces.append(ids);colors.append(m)
 uv.extend(coords if coords else [(verts[i][0]+verts[i][1]*.45,verts[i][2]+verts[i][1]*.72) for i in ids])
def end():
 mesh=bpy.data.meshes.new(node);mesh.from_pydata(verts,[],faces);mesh.update()
 ob=bpy.data.objects.new(node,mesh);sc.collection.objects.link(ob);ob.location=xyz(pivot);objs[node]=ob
 keys=list(dict.fromkeys(colors))
 for k in keys:mesh.materials.append(mats[k])
 for f,c in zip(mesh.polygons,colors):f.material_index=keys.index(c);f.use_smooth=True
 layer=mesh.uv_layers.new();layer.data.foreach_set('uv',[x for pair in uv for x in pair])
 mesh.set_sharp_from_angle(angle=radians(39))
 print(node,sum(len(f)-2 for f in faces),flush=True)
def lat(p,ax,prof,m=G,n=32,closed=False):
 p=V(p);u,v,w=basis(ax);rows=[];dist=[0]
 for j,(t,r) in enumerate(prof):
  if j:dist.append(dist[-1]+hypot(t-prof[j-1][0],r-prof[j-1][1]))
  rows.append([vert(p+w*t+r*(cos(i*tau/n)*u+sin(i*tau/n)*v)) for i in range(n)] if r else [vert(p+w*t)]*n)
 for j in range(len(rows)-1+closed):
  a,b=rows[j],rows[(j+1)%len(rows)]
  for i in range(n):
   ii=(i+1)%n;ids=[a[i],a[ii],b[ii],b[i]]
   pts=[(i/n,dist[j]*2),((i+1)/n,dist[j]*2),((i+1)/n,dist[(j+1)%len(dist)]*2),(i/n,dist[(j+1)%len(dist)]*2)]
   if a[i]==a[ii]:ids.pop(0);pts.pop(0)
   if b[i]==b[ii]:ids.pop();pts.pop()
   if m==L:pts=[(.5+verts[h][0]*.5,.5-verts[h][1]*.5) for h in ids]
   face(ids,m,pts)
def cyl(p,axis,a,b,r,m=G,n=16):lat(p,axis,[(a,0),(a,r),(b,r),(b,0)],m,n)
def rod(p,q,r,m=G,n=12):cyl(p,q-p,0,(q-p).length,r,m,n)
def tube(path,r,m=G,n=8):
 rows=[];prev=None
 for i,p in enumerate(path):
  w=unit(path[min(len(path)-1,i+1)]-path[max(0,i-1)])
  u=basis(w)[0] if prev is None else unit(prev-w*prev.dot(w));prev=u;v=w.cross(u)
  rr=r[i] if isinstance(r,list) else r
  rows.append([vert(p+rr*(cos(tau*j/n)*u+sin(tau*j/n)*v)) for j in range(n)])
 for a,b in zip(rows,rows[1:]):
  for i in range(n):face([a[i-1],a[i],b[i],b[i-1]],m)
def box(c,a,b,d,m=I):
 ids=[vert(c+a*i+b*j+d*k) for k in [-1,1] for j in [-1,1] for i in [-1,1]]
 for f in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)]:face([ids[i] for i in f],m)
def block(c,x,y,z,m=I):box(V(c),X*x/2,Y*y/2,Z*z/2,m)
F=V((-1.29,.45,-.18));P=V((-1.29,-.305,.82))
A=V((-.999,-.292,.86));D=V((-.789,-.292,.86))
post=V((-.91,0,-.655));tip=V((.45,.25,.35))
start('Disc')
lat(O,Y,[(-.071,0),(-.071,.99),(-.06,1),(-.004,1),(0,1),(0,0)],L,128)
end()
start('Hub')
lat(O,Y,[(-.005,0),(-.005,.134),(.014,.134),(.022,.124),(.022,.069),(.029,.063),(.029,.044),(.049,.044),(.055,.037),(.055,0)],G,40)
end()
start('Guard')
lat(O,Y,[(-.099,1.008),(-.099,1.044),(-.089,1.054),(-.076,1.054),(-.072,1.048),(.022,1.048),(.028,1.054),(.037,1.054),(.041,1.048),(.041,1.01),(.035,1.008)],G,96,True)
end()
start('Base')
lat(O,Y,[(-.438,0),(-.438,.895),(-.425,.95),(-.402,.963),(-.38,.929),(-.33,.906),(-.218,.906),(-.164,.95),(-.14,1.02),(-.124,1.046),(-.1,1.046),(-.09,.98),(-.08,0)],I,64)
for y,r in [(-.405,.965),(-.143,1.02),(-.105,1.048)]:
 lat(O,Y,[(y-.007,r-.012),(y-.004,r),(y+.004,r),(y+.007,r-.012)],G,64)
# escutcheon with stepped chamfered perimeter
outline=[(-.30,-.064),(-.264,-.105),(.264,-.105),(.30,-.064),(.30,.064),(.264,.105),(-.264,.105),(-.30,.064)]
rows=[]
for z,s in [(.845,1),(.932,1),(.943,.96),(.943,.87),(.935,.83),(.945,.78)]:
 rows.append([vert((x*s,-.274+y*s,z)) for x,y in outline])
for j,(a,b) in enumerate(zip(rows,rows[1:])):
 for i in range(8):face([a[i-1],a[i],b[i],b[i-1]],I if j==3 else G)
face(rows[-1],G)
for x in [-.245,.245]:
 p=V((x,-.274,.942));cyl(p,Z,0,.009,.023,I);cyl(p,Z,.009,.017,.016,G,8)
# cast feet and fluted toes
def foot(c,a):
 u=radial(a);v=radial(a+pi/2)
 lat(c,Y,[(-.51,0),(-.51,.112),(-.484,.12),(-.436,.106),(-.402,.074),(-.33,.054),(-.25,.074),(-.17,.094),(-.143,.106),(-.143,0)],I,14)
 for j in range(-1,3):
  b=(j-.5)*.51;q=c+.107*(u*cos(b)+v*sin(b))
  lat(q,Y,[(-.512,0),(-.512,.036),(-.501,.044),(-.472,.043),(-.449,.035),(-.431,.017),(-.429,0)],G,9)
  tube([q-Y*.44,c+(q-c)*.95-Y*.415,c+(q-c)*.69-Y*.36,c+(q-c)*.61-Y*.31],[.023,.022,.012,.002],G,6)
 lat(c,Y,[(-.451,.099),(-.434,.115),(-.419,.11),(-.398,.076)],G,14)
for a in [-.585,.585,2.38,-2.38]:foot(radial(a)*.93,a)
for a in [0,1.48,-1.48,pi]:
 for s in [-1,1]:
  for pts in [[(.32,-.32),(.38,-.29),(.43,-.235),(.48,-.205),(.53,-.196),(.555,-.21)],[(.385,-.29),(.445,-.268),(.489,-.274),(.51,-.303)],[(.434,-.236),(.431,-.204),(.409,-.19)]]:
   tube([radial(a+s*t)*(.914+max(0,y+.23)*.52)+Y*y for t,y in pts],[.004]+[.014]*(len(pts)-2)+[.002],G,6)
# left gearbox and journal
block((-.934,-.294,.282),.536,.291,1.03)
block((-1.074,-.298,-.36),.287,.278,.58)
for y in [-.135,-.445]:
 block((-.915,y,.304),.564,.036,1.185)
 block((-.915,y,.9),.565,.012,.012,G)
for x in [-1.177,-.656]:
 block((x,-.29,.841),.039,.292,.11)
 block((x,-.29,.9),.01,.29,.012,G)
 for y in [-.174,-.408]:cyl(V((x,y,.9)),Z,0,.012,.014,G,8)
foot(V((-1.105,0,.638)),0);foot(V((-1.104,0,-.525)),pi)
q=V((-1.123,0,-.18))
lat(q,Y,[(-.188,.141),(-.105,.13),(-.05,.091),(.31,.06),(.412,.084),(.45,.082)],I,16)
for y in [-.083,.326]:cyl(q,Y,y,y+.021,.092)
cyl(F,X,.104,.259,.095,I,24);cyl(F,X,.233,.267,.08)
cyl(P,X,.095,.135,.062,I)
for p in [A,D]:cyl(p,Z,-.07,-.018,.053)
rod(post-Y*.15,post+X*.34-Y*.15,.073,I)
end()
start('Flywheel',F)
lat(F,X,[(-.081,.614),(-.081,.695),(-.074,.708),(.074,.708),(.081,.695),(.081,.614),(.069,.6),(-.069,.6)],I,64,True)
def rim(p,r,h,n):
 for s in [-1,1]:
  lat(p,X,[(t*s,d) for t,d in ([(h-.025,r-.032),(h-.025,r+.008),(h-.019,r+.012),(h-.004,r+.012),(h,r+.006),(h,r-.032)][::s])],G,n,True)
rim(F,.708,.081,64)
for i in range(8):
 a=tau*i/8;u=Y*cos(a)+Z*sin(a);v=X.cross(u)
 box(F+u*.36,X*.039,u*.265,v*.029)
 box(F+u*.36,X*.044,u*.26,v*.007,G)
lat(F,X,[(-.104,0),(-.104,.094),(-.084,.112),(-.06,.132),(.06,.132),(.084,.112),(.105,.094),(.105,0)],I,24)
cyl(F,X,-.121,-.09,.091,G,24)
end()
start('Crank',F)
u=unit(.77*Z-.64*Y);q=F+u*.37
box(F-X*.145+u*.185,X*.023,u*.186,X.cross(u)*.042,G)
for p in [F,q]:
 cyl(p,X,-.179,-.116,.055);cyl(p,X,-.189,-.179,.033,I,8)
lat(q,-X,[(.18,0),(.18,.044),(.209,.047),(.225,.037),(.225,0)],G,16)
lat(q,-X,[(.22,0),(.22,.038),(.245,.047),(.273,.037),(.309,.036),(.411,.054),(.449,.054),(.47,.043),(.47,0)],W,20)
cyl(q,-X,.47,.477,.03)
end()
start('Pulley',P)
lat(P,X,[(-.1,0),(-.1,.063),(-.082,.071),(-.082,.118),(.082,.118),(.082,.071),(.1,.063),(.1,0)],G,32)
rim(P,.118,.081,32)
cyl(P,X,-.12,-.1,.042,I,8)
end()
start('Belt',P)
phi=atan2((P-F).z,(P-F).y);alpha=acos(.59/(P-F).length)
seq=[];length=0
for p,r,a,b,n in [(P,.124,phi-alpha,phi+alpha,24),(F,.714,phi+alpha,phi-alpha+tau,52)]:
 for i in range(n+1):
  t=a+(b-a)*i/n;u=Y*cos(t)+Z*sin(t);pt=p+u*r
  if seq:length+=(b-a)*r/n if i else (pt-seq[-1][0]).length
  seq.append((pt,u,length))
length+=(seq[-1][0]-seq[0][0]).length
print('belt length',length)
rows=[]
for pt,u,d in seq:rows.append([vert(pt+u*h+X*w) for h,w in [(.006,-.054),(.006,.054),(-.006,.054),(-.006,-.054)]])
for i,a in enumerate(rows):
 b=rows[(i+1)%len(rows)];l=seq[i][2]*16/length;r=seq[i+1][2]*16/length if i+1<len(rows) else 16
 for j,(v,w) in enumerate([(0,1),(1,.96),(1,0),(.04,0)]):
  k=(j+1)%4
  face([a[j],b[j],b[k],a[k]],B,[(l,v),(r,v),(r,w),(l,w)])
end()
for name,p,n,offset in [('GearA',A,16,0),('GearB',D,12,.5)]:
 start(name,p);r=n*.0075
 rows=[]
 for z in [-.022,.022]:
  rows.append([vert(p+Z*z+(X*cos(t)+Y*sin(t))*(r+h)) for i in range(n) for f,h in [(-.34,-.018),(-.122,.013),(.122,.013),(.34,-.018)] for t in [(i+offset+f)*tau/n]])
 a,b=rows
 for i in range(n*4):face([a[i-1],a[i],b[i],b[i-1]],G)
 face(a[::-1],G);face(b,G)
 cyl(p,Z,.022,.024,r*.68,I,24)
 lat(p,Z,[(.024,r*.64),(.031,r*.62),(.031,r*.55),(.024,r*.51)],G,24)
 for i in range(6):
  u=radial(0);t=i*tau/6;u=X*cos(t)+Y*sin(t)
  box(p+Z*.028+u*r*.39,u*r*.205,Z.cross(u)*.008,Z*.005,G)
 cyl(p,Z,.024,.044,.035);cyl(p,Z,.044,.056,.021,I,6);cyl(p,Z,.056,.06,.012,G,10)
 end()
start('DripCan',post)
direction=unit(V((tip.x-post.x,0,tip.z-post.z)))
c=post+direction*.243
lat(post,Y,[(-.16,0),(-.16,.071),(-.066,.071),(-.043,.05),(-.021,.04),(.625,.04),(.625,.058),(.664,.058),(.677,.048),(.677,0)],G,20)
for y in [0,.31,.54]:
 lat(post,Y,[(y,.041),(y+.008,.057),(y+.036,.057),(y+.044,.041)],G,20)
 cyl(post+Y*(y+.022),Z,.05,.077,.016,G,10)
rod(post+Y*.56,c+Y*.56,.027)
lat(c,Y,[(.404,0),(.404,.046),(.433,.053),(.45,.128),(.465,.148),(.484,.148),(.49,.139),(.715,.139),(.72,.149),(.736,.149),(.743,.136),(.743,0)],G,40)
lat(c,Y,[(.744,0),(.744,.149),(.753,.15),(.761,.143),(.766,.116),(.798,.065),(.805,.029),(.819,.022),(.829,.039),(.853,.037),(.869,.019),(.869,0)],G,32)
for y in [.495,.7,.74]:
 cyl(c,Y,y,y+.006,.14,I,32)
for a in [tau*i/8 for i in range(8)]:
 u=radial(a);v=radial(a+pi/2);p=c+u*.14+Y*.523
 tube([p,p+Y*.085,p+Y*.144],[.003,.009,.001],G,6)
 for s in [-1,1]:
  for y in [.015,.061]:
   tube([p+Y*y,p+Y*(y+.035)+v*s*.018,p+Y*(y+.05)+v*s*.039-u*.004],[.003,.01,.001],G,6)
path=[c+Y*.42]+[c+Y*(.403-.047*sin(t))+direction*.047*(1-cos(t)) for t in [i*pi/12 for i in range(7)]]
path+=[tip+Y*(.031+.075*cos(t))-direction*.075*(1-sin(t)) for t in [i*pi/16 for i in range(9)]]+[tip+Y*.007]
tube(path,.014,G,12)
cyl(c+Y*.356,direction,.084,.126,.024)
lat(tip,Y,[(.022,.01),(0,.01),(0,.019),(.007,.019),(.012,.015),(.023,.015)],G,16)
cyl(tip,Y,.015,.017,.011,I)
end()
empty=bpy.data.objects.new('DripTip',None);sc.collection.objects.link(empty);empty.parent=objs['DripCan'];empty.location=xyz(tip-post)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('machine.glb'),export_format='GLB',export_image_format='AUTO',export_yup=True,export_animations=False)
sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=True
sc.cycles.max_bounces=5
try:
 pref=bpy.context.preferences.addons['cycles'].preferences;pref.compute_device_type='OPTIX';pref.get_devices()
 for dev in pref.devices:dev.use=dev.type=='OPTIX'
 if any(dev.use for dev in pref.devices):sc.cycles.device='GPU'
except Exception as e:print(e)
sc.world=bpy.data.worlds.new('Studio');sc.world.color=(.43,.44,.49)
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.513))
floor=bpy.data.materials.new('Walnut');floor.diffuse_color=(.038,.019,.012,1);floor.roughness=.86;floor.use_nodes=True;fb=floor.node_tree.nodes.get("Principled BSDF");fb.inputs["Base Color"].default_value=(.022,.010,.006,1);fb.inputs["Roughness"].default_value=.92;fb.inputs["Specular IOR Level"].default_value=.08
fb.inputs["Emission Color"].default_value=(.022,.012,.008,1);fb.inputs["Emission Strength"].default_value=.84
bpy.context.object.data.materials.append(floor)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,12,0),rotation=(pi/2,0,0))
bpy.context.object.data.materials.append(floor)
def aim(ob,t):ob.rotation_euler=(V(xyz(t))-ob.location).to_track_quat('-Z','Y').to_euler()
def light(p,t,power,col,w,h):
 bpy.ops.object.light_add(type='AREA',location=xyz(p));ob=bpy.context.object;aim(ob,t)
 l=ob.data;l.energy=power;l.color=col;l.shape='RECTANGLE';l.size=w;l.size_y=h
light((-3,3.8,2),O,225,(1,.67,.39),2.6,1.8)
light((2,2,-2.8),O,39,(1,.7,.42),1.2,3)
light((0,1.5,-4),O,17,(.72,.83,1),3,.7)
light((2,.55,3),O,74,(1,.85,.66),1.3,2.4)
light((-.85,-.16,3.55),(-.78,-.29,.85),47,(1,.81,.62),2.3,.68)
light((-2.9,1,1.3),F,42,(.8,.87,1),.85,2)
light((-3,.3,-1),F,85,(1,.53,.26),.65,2.8)
bpy.ops.object.camera_add();cam=sc.camera=bpy.context.object
def render(label,eye,target,width,w,h,ortho=False):
 cam.location=xyz(eye);aim(cam,target);cam.data.type='ORTHO' if ortho else 'PERSP'
 cam.data.ortho_scale=width;cam.data.lens=36*(V(eye)-V(target)).length/width
 sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.resolution_percentage=100
 sc.render.filepath=os.path.abspath('preview_'+label+'.png');bpy.ops.render.render(write_still=True)
render('34',(-3.22,1.45,5.75),(-.29,.23,0),3.7,1500,1050)
render('front',(-.34,1.18,7),(-.34,.285,0),3.28,1500,1000)
render('top',(-.33,6,.0001),(-.33,0,0),3.22,1500,1120,True)
render('game',(.15,.7,2.6),(-.045,-.055,.34),2.93,1500,1000)
print('DONE')




