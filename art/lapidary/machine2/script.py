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
F=V((-1.29,.45,-.34));P=V((-1.29,-.305,.765))
A=V((-.93,-.305,.882));D=V((-.714,-.305,.882))
T=V((-.93,-.305,.765));J=V((-.714,-.305,0));K=-Y*.305
post=V((-.936,0,-.665));tip=V((.18,.27,.55))
def bush(p,w,a,b,r=.019,h=.045,m=G):
 lat(p,w,[(a,r),(a,h),(b,h),(b,r)],m,12,True)
start('Disc')
lat(O,Y,[(-.071,0),(-.071,.99),(-.06,1),(-.004,1),(0,1),(0,0)],L,128)
end()
start('Hub')
lat(O,Y,[(0,0),(0,.134),(.014,.134),(.022,.124),(.022,.069),(.029,.063),(.029,.044),(.049,.044),(.055,.037),(.055,0)],G,24)
end()
start('Guard')
lat(O,Y,[(-.099,1.008),(-.099,1.044),(-.089,1.054),(-.076,1.054),(-.072,1.048),(.022,1.048),(.028,1.054),(.037,1.054),(.041,1.048),(.041,1.01),(.035,1.008)],G,72,True)
end()
start('Base')
# One continuous D-shaped shell. First edge is the inspection port.
outline=[(-1.145,.966),(-.528,.966),(-.444,.953),(-.34,.919),(-.21,.912)]
outline += [(.933*sin(t),.933*cos(t)) for t in [i*pi/24 for i in range(26)]]
outline += [(-.55,-.878),(-.898,-.786),(-1.056,-.689),(-1.122,-.53),(-1.173,-.22),(-1.173,.69),(-1.173,.84),(-1.175,.932)]
def loop(y,s):
 return [vert((x*s,y,z*s)) for x,z in outline]
def join(a,b,m,skip=0):
 for i in range(skip,len(a)):
  if skip and i==len(a)-3:
   # pierced left wall around the pulley journal
   for z0,z1,y0,y1 in [(.69,.735,-.431,-.179),(.795,.84,-.431,-.179),(.735,.795,-.431,-.335),(.735,.795,-.275,-.179)]:
    face([vert((-1.173,y,z)) for z,y in [(z0,y0),(z1,y0),(z1,y1),(z0,y1)]],I)
   continue
  j=(i+1)%len(a);face([a[i],a[j],b[j],b[i]],m)
levels=[(-.459,.991),(-.449,1.008),(-.437,1.008),(-.431,1),(-.179,1),(-.168,1.012),(-.146,1.012),(-.119,1.017),(-.108,1.008)]
rs=[loop(*v) for v in levels]
for i,(a,b) in enumerate(zip(rs,rs[1:])):join(a,b,G if i in (1,5) else I,int(i==3))
face(rs[0][::-1],I);face(loop(-.432,.999),I)
# annular deck with actual shaft aperture
for y,row,sign in [(-.108,rs[-1],1),(-.178,loop(-.178,.999),-1)]:
 inner=[vert(unit(X*x+Z*z)*.031+Y*y) for x,z in outline]
 for i in range(len(row)):face([row[i-1],row[i],inner[i],inner[i-1]][::sign],I)
# port reveal and chased lip
def frame(l,r,b,t,k,z):
 return [vert((x,y,z)) for x,y in [(l,b+k),(l+k,b),(r-k,b),(r,b+k),(r,t-k),(r-k,t),(l+k,t),(l,t-k)]]
frames=[frame(-1.145+d,-.528-d,-.431+d,-.179-d,k,z) for d,k,z in [(0,.0001,.966),(.006,.026,.978),(.014,.026,.978),(.021,.024,.963),(.021,.024,.908)]]
for i,(a,b) in enumerate(zip(frames,frames[1:])):join(a,b,G if i==1 else I)
for x in [-1.125,-.548]:
 for y in [-.411,-.199]:cyl(V((x,y,.97)),Z,0,.013,.012,G,8)
# circular cornice under splash tray
lat(O,Y,[(-.164,.905),(-.142,1.013),(-.12,1.045),(-.1,1.045),(-.1,.89)],I,64,True)
bush(O,Y,-.107,-.079,.03,.082)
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
# rounded cast paws, broad heel and three lobes
def foot(c,a):
 u=radial(a);v=radial(a+pi/2)
 lat(c,Y,[(-.51,0),(-.51,.114),(-.485,.126),(-.438,.119),(-.395,.084),(-.33,.06),(-.236,.076),(-.17,.102),(-.16,0)],I,12)
 for j in [-1,0,1]:
  q=c+u*(.12-.024*j*j)+v*.076*j
  lat(q,Y,[(-.512,0),(-.512,.043),(-.493,.056),(-.46,.057),(-.429,.043),(-.413,.022),(-.41,0)],G,9)
 lat(c+u*.049,Y,[(-.47,.109),(-.446,.122),(-.412,.113),(-.383,.085),(-.366,.05),(-.364,0)],G,12)
 lat(c,Y,[(-.392,.085),(-.374,.093),(-.36,.083),(-.35,.06)],G,12)
for a in [.63,2.38,-2.36]:foot(radial(a)*.937,a)
foot(V((-.456,0,.905)),-.25)
foot(V((-1.056,0,.555)),-.6)
for sgn in [-1,1]:
 for pts in [[(.32,-.32),(.38,-.29),(.43,-.235),(.48,-.205),(.53,-.196),(.555,-.21)],[(.385,-.29),(.445,-.268),(.489,-.274),(.51,-.303)],[(.434,-.236),(.431,-.204),(.409,-.19)]]:
  tube([radial(sgn*t)*((.934 if sgn>0 else .964)+max(0,y+.23)*.1)+Y*y for t,y in pts],[.004]+[.014]*(len(pts)-2)+[.002],G,6)
q=V((-1.11,0,-.34))
lat(q,Y,[(-.16,.088),(-.105,.088),(-.05,.075),(.31,.052),(.39,.072),(.39,0)],I,16)
for y in [-.083,.326]:cyl(q,Y,y,y+.021,.074,G,16)
bush(F,X,.115,.267,.034,.093,I);bush(F,X,.112,.129,.034,.081)
bush(P,X,.108,.216,.019,.058)
# bridges to roof for all layshaft journals
for origin,w,a,b in [(T,Z,-.17,-.118),(D,Z,-.134,-.092),(J,Z,.136,.185),(J,X,.15,.205),(K,X,-.2,-.145)]:
 bush(origin,w,a,b)
 block(origin+w*((a+b)/2)+Y*.083,.048,.095,.048)
bush(K,Y,.113,.215,.026,.064)
end()
start('Flywheel',F)
cyl(F,X,.104,.279,.032)
lat(F,X,[(-.081,.614),(-.081,.695),(-.074,.708),(.074,.708),(.081,.695),(.081,.614),(.069,.6),(-.069,.6)],I,48,True)
def rim(p,r,h,n):
 for s in [-1,1]:
  lat(p,X,[(t*s,d) for t,d in ([(h-.025,r-.032),(h-.025,r+.008),(h-.019,r+.012),(h-.004,r+.012),(h,r+.006),(h,r-.032)][::s])],G,n,True)
rim(F,.708,.081,48)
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
 cyl(p,X,-.179,-.121,.055);cyl(p,X,-.189,-.179,.033,I,8)
lat(q,-X,[(.18,0),(.18,.044),(.209,.047),(.225,.037),(.225,0)],G,16)
lat(q,-X,[(.22,0),(.22,.038),(.245,.047),(.273,.037),(.309,.036),(.411,.054),(.449,.054),(.47,.043),(.47,0)],W,20)
cyl(q,-X,.47,.477,.03)
end()
start('Pulley',P)
lat(P,X,[(-.1,0),(-.1,.063),(-.082,.071),(-.082,.118),(.082,.118),(.082,.071),(.1,.063),(.1,0)],G,20)
rim(P,.118,.081,24)
cyl(P,X,-.12,-.1,.042,I,8)
def tooth(n,bevel):
 if bevel:n*=sqrt(2)  # equivalent tooth count on the developed back cone
 pressure=radians(20)
 def half(h):
  angle=acos(min(1,cos(pressure)/(1+2*h/n)))
  return (.238 if bevel else .244)+n/tau*(tan(pressure)-pressure-tan(angle)+angle)
 flank=[(half(h),h) for h in [-1.22,-.48,0,.49,.98]]
 return [(-f,h) for f,h in flank]+flank[::-1]
def wheel(p,w,u,n,phase,r,bevel=False):
 # Tooth sections indexed from mating pitch ray, right handed about w
 rows=[]
 for sign in [-1,1]:
  row=[]
  for i in range(n):
   for f,h in tooth(n,bevel):
    t=(i+phase+f)*tau/n;v=u*cos(t)+w.cross(u)*sin(t)
    if bevel:
     d=h*sqrt(2)/n
     pt=p+((1-d)*w+(1+d)*v)*r*(.61 if sign<0 else 1)
    else:pt=p+w*.019*sign+v*r*(1+h*2/n)
    row.append(vert(pt))
  rows.append(row)
 a,b=rows
 for i in range(n*4):face([a[i-1],a[i],b[i],b[i-1]],G)
 if bevel:
  # recessed webs close the toothed cones
  for row,k,sg in [(a,.61,-1),(b,1,1)]:
   hub=vert(p+w*r*k*1.11)
   for i in range(len(row)):face([hub,row[i-1],row[i]][::sg],G)
 else:
  face(a[::-1],G);face(b,G)
def miter(p,w,u,phase):wheel(p,w,u,16,phase,.083,True)
cyl(P,X,.098,.286,.017,I,12)
miter(T,-X,-Z,0)
end()
start('GearA',A)
cyl(A,Z,-.305,.024,.017,I,12)
miter(T,-Z,-X,.5)

def spur(p,n,u,phase):
 r=n*.006
 wheel(p,Z,u,n,phase,r)
 cyl(p,Z,.019,.022,r*.66,I,18)
 lat(p,Z,[(.022,r*.64),(.028,r*.59),(.028,r*.52),(.022,r*.48)],G,18)
 for i in range(6):
  t=i*tau/6;v=X*cos(t)+Y*sin(t)
  box(p+Z*.025+v*r*.36,v*r*.19,Z.cross(v)*.006,Z*.004,G)
 cyl(p,Z,.022,.037,.029,G,12);cyl(p,Z,.037,.049,.018,I,6);cyl(p,Z,.049,.051,.011,G,8)
spur(A,19,X,0)
end()
start('GearB',D)
cyl(J,Z,.047,.903,.017,I,12)
spur(D,17,-X,.5)
miter(J,Z,X,0)
end()
start('Shaft',J)
cyl(J,X,.047,.668,.017,I,12)
miter(J,X,Z,.5);miter(K,-X,Y,0)
end()
start('Spindle',O)
cyl(K,Y,.047,.234,.024,I,12)
miter(K,Y,-X,.5)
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
for index,(pt,u,d) in enumerate(seq):
 pad=.00018 if index<25 else .0007
 rows.append([vert(pt+u*h+X*w) for h,w in [(.006,-.044),(.006,.044),(-.006+pad,.044),(-.006+pad,-.044)]])
for i,a in enumerate(rows):
 b=rows[(i+1)%len(rows)];l=seq[i][2]*16/length;r=seq[i+1][2]*16/length if i+1<len(rows) else 16
 for j,(v,w) in enumerate([(0,1),(1,.96),(1,0),(.04,0)]):
  k=(j+1)%4
  face([a[j],b[j],b[k],a[k]],B,[(l,v),(r,v),(r,w),(l,w)])
end()
start('DripCan',post)
direction=unit(V((tip.x-post.x,0,tip.z-post.z)))
c=post+direction*.417
lat(post,Y,[(-.108,0),(-.108,.071),(-.066,.071),(-.043,.05),(-.021,.04),(.625,.04),(.625,.058),(.664,.058),(.677,.048),(.677,0)],G,20)
for y in [0,.31,.54]:
 lat(post,Y,[(y,.041),(y+.008,.057),(y+.036,.057),(y+.044,.041)],G,20)
 cyl(post+Y*(y+.022),Z,.05,.077,.016,G,10)
rod(post+Y*.56,c+Y*.56,.027)
lat(c,Y,[(.404,0),(.404,.046),(.433,.053),(.45,.128),(.465,.148),(.484,.148),(.49,.139),(.715,.139),(.72,.149),(.736,.149),(.743,.136),(.743,0)],G,24)
lat(c,Y,[(.743,0),(.744,.149),(.753,.15),(.761,.143),(.766,.116),(.798,.065),(.805,.029),(.819,.022),(.829,.039),(.853,.037),(.869,.019),(.869,0)],G,20)
for y in [.495,.7,.74]:
 cyl(c,Y,y,y+.006,.14,I,20)
for a in [tau*i/5 for i in range(5)]:
 u=radial(a);v=radial(a+pi/2);p=c+u*.14+Y*.523
 tube([p,p+Y*.085,p+Y*.144],[.003,.009,.001],G,6)
 for s in [-1,1]:
  for y in [.034]:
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
render('34',(-3.63,1.52,5.65),(-.29,.23,0),3.7,1500,1050)
render('front',(-.34,1.18,7),(-.34,.285,0),3.28,1500,1000)
render('top',(-.33,6,.0001),(-.33,0,0),3.22,1500,1120,True)
render('gears',(-1.21,-.205,2.38),(-.838,-.30,.9),.87,1300,800)
def proof(name,p,profile,col,metal):
 m=bpy.data.materials.new(name);m.use_nodes=True;mats[name]=m
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*col,1)
 bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=.14
 start(name,p);lat(p,Y,profile,name,4 if name=='Stone' else 16);end()
 for f in objs[name].data.polygons:f.use_smooth=name!='Stone'
proof('Stone',V((.5,.26,.4)),[(-.2,0),(0,.2),(.2,0)],(.72,.79,.91),.22)
proof('Water',V((.18,.134,.55)),[(-.034,0),(-.03,.014),(-.019,.022),(-.007,.023),(.012,.016),(.049,.002),(.051,0)],(.47,.79,1),.55)
render('game',(.3,.7,2.6),(.35,0,.45),1.90,1500,1100)
print('DONE')
