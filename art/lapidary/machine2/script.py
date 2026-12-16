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
for k in ['gold','iron','lap','wood','belt','plate']:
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
G,I,L,W,B,PL=mats
mats['bronze']=mats[G].copy()
mats['bronze'].name='Worn brass'
bs=mats['bronze'].node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.42,.19,.055,1)
mats['bronze'].node_tree.links.remove(bs.inputs['Base Color'].links[0])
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
 if node=='Base':
  for i in range(rubyStart,rubyEnd):mesh.polygons[i].use_smooth=False
 layer=mesh.uv_layers.new();layer.data.foreach_set('uv',[x for pair in uv for x in pair])
 mesh.set_sharp_from_angle(angle=radians(56 if node in ("Base","Flywheel") else 39))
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
   if node=='Guard':pts=[(x*5,y*1.65) for x,y in pts]
   if node=='Flywheel' and n==48:pts=[(x*4,y*1.25) for x,y in pts]
   # Reserve a burnished strip for contact surfaces and raised beads.
   if (node=='Crank' and m==G) or (node=='Guard' and j in [1,6,7]) or (node=='Flywheel' and n==48 and j in [3,4,10,11]):
    pts=[(x,.973+.018*y) for x,y in pts]
   if m==L:pts=[(.5+verts[h][0]*.5,.5-verts[h][1]*.5) for h in ids]
   face(ids,m[j] if isinstance(m,list) else m,pts)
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
setback=.590
F=V((-1.69,.45,-.34-setback));P=V((-1.69,-.305,.810-setback))
A=V((-1.33,-.305,.927-setback));D=V((-1.114,-.305,.927-setback))
T=V((A.x,P.y,P.z));J=V((D.x,D.y,0));K=-Y*.305
post=V((-.936,0,-.665));tip=V((.18,.27,.55))
def bush(p,w,a,b,r=.019,h=.045,m=G):
 lat(p,w,[(a,r),(a,h),(b,h),(b,r)],m,12 if p==F else 8,True)
start('Disc')
lat(O,Y,[(-.071,0),(-.071,.99),(-.06,1),(0,1),(0,0)],L,96)
end()
start('Hub')
lat(O,Y,[(0,0),(0,.134),(.014,.134),(.022,.124),(.022,.069),(.029,.063),(.029,.044),(.049,.044),(.055,.037),(.055,0)],G,14)
end()
start('Guard')
lat(O,Y,[(-.099,1.008),(-.099,1.044),(-.089,1.054),(-.074,1.054),(-.07,1.048),(.022,1.048),(.026,1.054),(.037,1.054),(.041,1.048),(.041,1.01),(.035,1.008)],G,64,True)
end()
start('Base')
# Vary the drum's radius independently of the flat inspection port.
angles=[-1.04+i*(pi+2.12)/39 for i in range(40)]
def contour(r,d):
 # Rejoin the drum ahead of the rear paw, then flare out to the flywheel support.
 front=[(-1.545-d,1.011+d),(-.928,1.011+d),(-.914,1.017+d)]
 rear=[(-1.045,-.536-d),(-1.12,-.536-d-setback),(-1.44,-.525-d-setback),(-1.54,-.48-setback),(-1.573-d,-.426-setback)]
 side=[(-1.573-d,.735),(-1.573-d,.885),(-1.57-d,.985+d)]
 return [(x,z-setback) for x,z in front]+[(r*sin(t),r*cos(t)) for t in angles]+rear+[(x,z-setback) for x,z in side]
outline=contour(.973,0)
def loop(y,r,d=0):
 return [vert((x,y,z)) for x,z in contour(r,d)]
def join(a,b,m):
 for i in range(len(a)):
  j=(i+1)%len(a);face([a[i],a[j],b[j],b[i]],m,[(i*.07,.972),(j*.07,.972),(j*.07,.992),(i*.07,.992)] if len(a)>40 and m==G else None)
levels=[(-.596,.906,-.035),(-.586,.978,-.004),(-.574,.999,.008),(-.553,.999,.008),(-.541,.971,-.002),(-.518,.939,-.014),(-.431,.963,0),(-.315,.993,0),(-.232,.979,0),(-.179,.966,0),(-.171,1.005,.009),(-.158,1.022,.016),(-.136,1.022,.016),(-.126,1.042,.018),(-.108,1.042,.018)]
rs=[loop(*v) for v in levels]
for i,(a,b) in enumerate(zip(rs,rs[1:])):
 if 6<=i<=8:continue
 join(a,b,G if i in (1,4,10,12) else I)
for i in range(1,len(outline)):
 j=(i+1)%len(outline)
 if i==len(outline)-3:
  for z0,z1,y0,y1 in [(.735,.78,-.431,-.179),(.84,.885,-.431,-.179),(.78,.84,-.431,-.335),(.78,.84,-.275,-.179)]:
   face([vert((-1.573,y,z-setback)) for z,y in [(z0,y0),(z1,y0),(z1,y1),(z0,y1)]],I)
 else:
  for a,b in zip(rs[6:9],rs[7:10]):face([a[i],a[j],b[j],b[i]],I)
face(rs[0][::-1],I)
for y,row,sign in [(-.108,rs[-1],1),(-.178,loop(-.178,.984),-1)]:
 # Cap the projecting wing separately so the spindle fan never folds
 # back over the re-entrant corner behind the inspection port.
 drum=row[3:3+len(angles)]
 face((row[2+len(angles):]+row[:4])[::sign],I)
 inner=[vert(radial(t)*.031+Y*y) for t in angles]
 for i in range(len(drum)):face([drum[i-1],drum[i],inner[i],inner[i-1]][::sign],I)
# port reveal and chased lip
def frame(l,r,b,t,k,z):
 return [vert((x,y,z)) for x,y in [(l,b+k),(l+k,b),(r-k,b),(r,b+k),(r,t-k),(r-k,t),(l+k,t),(l,t-k)]]
frames=[frame(-1.545+d,-.928-d,-.431+d,-.179-d,k,z+.045-setback) for d,k,z in [(0,.0001,.966),(.004,.026,.981),(.016,.026,.981),(.021,.024,.963),(.021,.024,.908)]]
for i,(a,b) in enumerate(zip(frames,frames[1:])):join(a,b,G if i in (0,1,2) else I)
for x in [-1.525,-.948]:
 for y in [-.411,-.199]:cyl(V((x,y,1.015-setback)),Z,0,.013,.012,G,8)
bush(O,Y,-.107,-.079,.03,.082)
exec(compile(open('tablet.py').read(),'tablet.py','exec'))
pawStart=len(faces)
# Cross sections follow the hock forward into the pad.
def foot(c,a):
 u=radial(a);v=radial(a+pi/2)
 def loft(sections,n,m,side=0):
  prev=None
  for y,forward,width,depth in sections:
   row=[vert(c+Y*y+v*(side+width*sin(i*tau/n))+u*(forward+depth*cos(i*tau/n))) for i in range(n)]
   if prev:join(prev,row,m)
   elif y==-.76:face(row[::-1],m)
   prev=row
  if not side:face(prev,m)
 loft([(-.67,0,.137,.116),(-.46,0,.107,.099),(-.343,0,.113,.109),(-.245,0,.138,.119),(-.162,0,.145,.12)],8,I)
 loft([(-.76,.033,.116,.103),(-.722,.042,.151,.127),(-.662,.046,.16,.133),(-.611,.032,.144,.123),(-.578,.019,.123,.119),(-.537,.012,.108,.107)],8,G)
 for j in [-1.5,-.5,.5,1.5]:
  d=.151-.011*j*j
  loft([(-.76,d,.036,.048),(-.706,d+.009,.047,.067),(-.67,d+.003,.046,.064),(-.614,d-.032,.036,.047),(-.585,d-.062,.01,.011)],8,G,j*.083)
  # Arched talon with a broad root set into the pad.
  prev=None
  for f,y,r in [(.056,-.700,.024),(.093,-.707,.021),(.119,-.729,.013)]:
   row=[vert(c+u*(d+f)+v*(j*(.083+.052*(f-.056))+r*cos(t*tau/6))+Y*(y+r*sin(t*tau/6))) for t in range(6)]
   if prev:join(prev,row,'bronze')
   prev=row
  point=vert(c+u*(d+.135)+v*(j*.088)-Y*.759)
  for t in range(6):face([prev[t-1],prev[t],point],'bronze')
 for side in [-1,1]:
  tube([c+Y*y+u*f+v*x*side for y,f,x in [(-.627,.139,.088),(-.577,.117,.069),(-.514,.088,.054),(-.429,.088,.043),(-.326,.095,.059),(-.25,.093,.104),(-.199,.071,.139)]],[.017,.026,.016,.009,.012,.021,.005],G,5)
 tube([c+Y*y+u*f for y,f in [(-.618,.153),(-.562,.133),(-.521,.115),(-.47,.094)]],[.024,.039,.022,.003],G,6)
firstPaw=len(verts)
foot(radial(pi/4)*1.012,pi/4)
pawSize=len(verts)-firstPaw
master=faces[pawStart:].copy()
for sx,sz in [(-1,1),(1,-1),(-1,-1)]:
 shift=len(verts)-firstPaw
 for x,z,y in verts[firstPaw:firstPaw+pawSize]:verts.append((sx*x,sz*z,y))
 for i,f in enumerate(master):face([v+shift for v in f[::sx*sz]],colors[pawStart+i])
pawEnd=len(faces)
# Tapered palmettes with folded leaves, following the curved casting.
for sign in [-1,1]:
 def leaf(coords,widths):
  pts=[]
  for t,y in coords:
   a=.365+t*.218
   r=.993-.63*abs(y+.315)**1.5
   pts.append(radial(sign*a)*(r+.009)+Y*y)
  tube(pts,widths,G,4)
 leaf([(0,-.42),(.18,-.43),(.32,-.408),(.51,-.326),(.68,-.269),(.84,-.25),(.97,-.271),(1,-.314),(.94,-.335),(.88,-.31)],[.004,.012,.016,.018,.022,.028,.023,.016,.013,.002])
 leaf([(.47,-.34),(.49,-.291),(.35,-.234),(.25,-.249)],[.008,.015,.021,.001])
# Integral projecting socket on the rear cornice
socket=V((-.403,0,-1.08))
lat(socket,Y,[(-.19,0),(-.19,.079),(-.135,.098),(-.108,.098),(-.108,0)],I,16)
rod(socket-Y*.182,socket+Z*.218-Y*.242,.068,I,12)
lat(socket,Y,[(-.134,.096),(-.13,.101),(-.119,.101),(-.116,.096)],G,16)
q=V((-1.51,0,F.z))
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
def grooved(p,r,inside,n):
 profile=[(-.081,inside),(-.081,r+.014),(-.075,r+.024),(-.025,r+.024),(-.018,r),(.018,r),(.025,r+.024),(.075,r+.024),(.081,r+.014),(.081,inside)]
 if p==F:
  # Raised bronze cheek, broad shoulder and a narrow polished lip on the channel.
  half=[(.018,r),(.025,r+.024),(.069,r+.026),(.077,r+.026),(.083,r+.018),(.081,r-.011),(.081,inside+.017),(.074,inside)]
  lat(p,X,[(-x,y) for x,y in half[::-1]]+half,[I,I,G,G,G,G,I,I,I,G,G,G,G,I,I,I],n,True)
 else:lat(p,X,profile,G,n,True)
grooved(F,.708,.604,48)
for i in range(8):
 a=tau*i/8;u=Y*cos(a)+Z*sin(a);v=X.cross(u)
 prev=None
 for d,bend,width,depth in [(.102,0,.059,.054),(.183,.021,.044,.043),(.32,.048,.036,.036),(.465,.047,.034,.036),(.559,.02,.042,.043),(.62,0,.062,.047)]:
  row=[vert(F+u*d+v*(bend+width*cos(t*tau/6))+X*(depth*sin(t*tau/6))) for t in range(6)]
  if prev:join(prev,row,I)
  prev=row
lat(F,X,[(-.104,0),(-.104,.094),(-.084,.112),(-.06,.132),(.06,.132),(.084,.112),(.105,.094),(.105,0)],I,16)
lat(F,X,[(-.121,0),(-.121,.082),(-.115,.096),(-.103,.097),(-.099,.111),(-.086,.118),(-.077,.109)],G,14)
end()
start('Crank',F)
u=unit(.45*Z-.893*Y);q=F+u*.37
box(F-X*.145+u*.185,X*.023,u*.186,X.cross(u)*.042,G)
for p in [F,q]:
 cyl(p,X,-.179,-.121,.055);cyl(p,X,-.189,-.179,.033,I,8)
lat(q,-X,[(.18,0),(.18,.05),(.209,.052),(.225,.037),(.225,0)],G,16)
lat(q,-X,[(.22,0),(.22,.038),(.245,.047),(.273,.037),(.309,.036),(.49,.062),(.531,.061),(.553,.049),(.553,0)],W,20)
lat(q,-X,[(.522,.059),(.526,.064),(.54,.063),(.554,.052),(.557,.034),(.561,.031),(.561,0)],G,16)
end()
exec(compile(open('hand.py').read(),'hand.py','exec'))
start('Pulley',P)
cyl(P,X,-.1,.1,.071,G,16)
grooved(P,.118,.066,24)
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
 for i in range(len(a)):face([a[i-1],a[i],b[i],b[i-1]],G)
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
cyl(J,Z,.047,D.z+.021,.017,I,12)
spur(D,17,-X,.5)
miter(J,Z,X,0)
end()
start('Shaft',J)
cyl(J,X,.047,1.068,.017,I,12)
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
 rows.append([vert(pt+u*h+X*w) for h,w in [(.006,-.015),(.006,.015),(-.006+pad,.015),(-.006+pad,-.015)]])
for i,a in enumerate(rows):
 b=rows[(i+1)%len(rows)];l=seq[i][2]*16/length;r=seq[i+1][2]*16/length if i+1<len(rows) else 16
 for j,(v,w) in enumerate([(0,1),(1,.96),(1,0),(.04,0)]):
  k=(j+1)%4
  face([a[j],b[j],b[k],a[k]],B,[(l,v),(r,v),(r,w),(l,w)])
end()
start('DripCan',post)
postPivot=post
post=V((-.403,0,-1.08))
c=V((-.524,0,-.24))
direction=unit(V((tip.x-c.x,0,tip.z-c.z)))
c+=Y*.228
lat(post,Y,[(-.108,0),(-.108,.071),(-.066,.071),(-.043,.05),(-.021,.04),(.896,.04),(.896,.058),(.935,.058),(.948,.048),(.948,0)],G,9)
for y in [0,.38,.857]:
 lat(post,Y,[(y,.041),(y+.008,.057),(y+.036,.057),(y+.044,.041)],G,9)
 cyl(post+Y*(y+.022),Z,.05,.077,.016,G,7)
rod(post+Y*.878,c+Y*.65,.033)
lat(c,Y,[(.404,0),(.404,.046),(.433,.053),(.45,.151),(.465,.174),(.484,.174),(.49,.164),(.767,.164),(.775,.177),(.79,.177),(.797,.161),(.797,0) ],G,13)
lat(c,Y,[(.797,0),(.797,.174),(.809,.181),(.822,.169),(.829,.146),(.856,.122),(.874,.079),(.88,.032),(.897,.024),(.907,.046),(.934,.044),(.951,.024),(.953,0) ],G,13)
for y in [.505,.751]:
 lat(c,Y,[(y,.163),(y+.006,.17),(y+.013,.163) ],G,13)
for a in [tau*i/5 for i in range(5)]:
 u=radial(a);v=radial(a+pi/2);p=c+u*.164+Y*.525
 tube([p,p+Y*.11,p+Y*.156,p+Y*.196],[.004,.008,.021,.001],G,4)
 for s in [-1,1]:
  for y in [.018,.072]:
   tube([p+Y*y,p+Y*(y+.047)+v*s*.027,p+Y*(y+.06)+v*s*.059-u*.01],[.004,.017,.001],G,4)
path=[c+Y*.42]+[c+Y*(.403-.047*sin(t))+direction*.047*(1-cos(t)) for t in [i*pi/12 for i in range(7)]]
path+=[tip+Y*(.048+.119*cos(t))-direction*.119*(1-sin(t)) for t in [i*pi/16 for i in range(9)]]+[tip+Y*.007]
tube(path,.017,G,7)
cyl(c+Y*.356,direction,.084,.126,.024)
lat(tip,Y,[(.022,.01),(0,.01),(0,.019),(.007,.019),(.012,.015),(.023,.015)],G,12)
cyl(tip,Y,.015,.017,.011,I)
end()
empty=bpy.data.objects.new('DripTip',None);sc.collection.objects.link(empty);empty.parent=objs['DripCan'];empty.location=xyz(tip-postPivot)
if '--front-only' not in sys.argv:bpy.ops.export_scene.gltf(filepath=os.path.abspath('machine.glb'),export_format='GLB',export_image_format='AUTO',export_yup=True,export_animations=False)
if '--geometry' in sys.argv:sys.exit(0)
sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=True
sc.cycles.max_bounces=5
try:
 pref=bpy.context.preferences.addons['cycles'].preferences;pref.compute_device_type='OPTIX';pref.get_devices()
 for dev in pref.devices:dev.use=dev.type=='OPTIX'
 if any(dev.use for dev in pref.devices):sc.cycles.device='GPU'
except Exception as e:print(e)
sc.world=bpy.data.worlds.new('Studio');sc.world.color=(.34,.36,.41)
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.761))
floor=bpy.data.materials.new('Walnut');floor.diffuse_color=(.038,.019,.012,1);floor.roughness=.86;floor.use_nodes=True;fb=floor.node_tree.nodes.get("Principled BSDF");fb.inputs["Base Color"].default_value=(.022,.010,.006,1);fb.inputs["Roughness"].default_value=.92;fb.inputs["Specular IOR Level"].default_value=.08
fb.inputs["Emission Color"].default_value=(.022,.012,.008,1);fb.inputs["Emission Strength"].default_value=.84
ground=bpy.context.object
bpy.context.object.data.materials.append(floor)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,12,0),rotation=(pi/2,0,0))
bpy.context.object.data.materials.append(floor)
def aim(ob,t):ob.rotation_euler=(V(xyz(t))-ob.location).to_track_quat('-Z','Y').to_euler()
def light(p,t,power,col,w,h):
 bpy.ops.object.light_add(type='AREA',location=xyz(p));ob=bpy.context.object;aim(ob,t)
 l=ob.data;l.energy=power;l.color=col;l.shape='RECTANGLE';l.size=w;l.size_y=h
light((-3,3.8,2),O,193,(1,.69,.43),2.6,1.2)
light((2,2,-2.8),O,7,(1,.72,.44),.6,3)
light((0,1.5,-4),O,21,(.72,.83,1),3,.7)
light((2,.55,3),O,52,(1,.85,.66),.65,2.4)
light((-.85,-.16,3.55),(-.78,-.29,.85),47,(1,.81,.62),2.3,.68)
light((-2.9,1,1.3),F,42,(.8,.87,1),.85,2)
light((-3,.3,-1),F,115,(1,.53,.26),.65,2.8)
light((-3.9,2.4,-2.1),F,115,(1,.86,.61),1.7,.32)
light((1.5,3.8,-1.7),O,65,(.57,.72,1),2,.5)
bpy.ops.object.camera_add();cam=sc.camera=bpy.context.object
def render(label,eye,target,width,w,h,ortho=False):
 if "--paw-only" in sys.argv and label!="paw":return
 if "--front-only" in sys.argv and label!="front":return
 cam.location=xyz(eye);aim(cam,target);cam.data.type='ORTHO' if ortho else 'PERSP'
 cam.data.ortho_scale=width;cam.data.lens=36*(V(eye)-V(target)).length/width
 sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.resolution_percentage=55 if "--draft" in sys.argv else 100
 if "--draft" in sys.argv:sc.cycles.samples=6
 sc.render.filepath=os.path.abspath('preview_'+label+'.png');bpy.ops.render.render(write_still=True)
render('close',(-.39,.38,4.45),(-.33,-.517,.96),2.85,1880,654)
if '--close-only' in sys.argv:sys.exit(0)
render('plate',(-.22,-.18,2.52),(0,-.466,1.02),1.34,1600,980)
if '--plate-only' in sys.argv:sys.exit(0)
from mathutils import Matrix
for i in [0,1]:
 rot=Matrix.Rotation(i*pi,3,V(xyz(X)))
 for name in ['Crank','Flywheel']:objs[name].rotation_euler=rot.to_euler()
 hand.location=V(xyz(F))+rot@V(xyz(grip-F))
 target=hand.location+V((-.04,.08,.68))
 target=V((target.x,target.z,-target.y))
 render('arm'+str(i),target+V((-3.9,.26,2.65)),target,2.11,890,1360,True)
for name in ['Crank','Flywheel']:objs[name].rotation_euler=(0,0,0)
hand.location=xyz(grip)
# Isolate the actual Base polygons for the orthographic inspection.
base=objs['Base'];proofFeet=base.copy();proofFeet.data=base.data.copy()
sc.collection.objects.link(proofFeet)
bm=bmesh.new();bm.from_mesh(proofFeet.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if not pawStart<=f.index<pawEnd],context='FACES')
bm.to_mesh(proofFeet.data);bm.free()
for ob in objs.values():ob.hide_render=True
ground.hide_render=True
light((0,-3,1),O,48,(1,.84,.59),2,.5)
under=bpy.context.object
render('under',(0,-2.8,5),(0,-.475,0),2.18,1100,1200,True)
bm=bmesh.new();bm.from_mesh(proofFeet.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if max(v.co.z for v in f.verts)>-.53],context='FACES')
bm.to_mesh(proofFeet.data);bm.free()
render('soles',(0,5,.0001),(0,-.475,0),3.48,1000,1250,True)
under.hide_render=proofFeet.hide_render=True
ground.hide_render=False
for ob in objs.values():ob.hide_render=False
if '--details' in sys.argv:sys.exit(0)
render('34',(-6.26,3.15,12.4),(-.692,.338,0),4.45,1500,1050)
if '--draft' in sys.argv:sys.exit(0)
render('front',(-.59,1.095,7),(-.59,.377,0),4.56,1500,1000)
render('top',(-.59,6,.0001),(-.59,0,0),3.86,1500,1120,True)
render('gears',(-1.61,-.205,2.425-setback),(-1.238,-.30,.945-setback),.87,1300,800)
def proof(name,p,profile,col,metal):
 m=bpy.data.materials.new(name);m.use_nodes=True;mats[name]=m
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*col,1)
 bs.inputs['Metallic'].default_value=metal;bs.inputs['Roughness'].default_value=.14
 start(name,p);lat(p,Y,profile,name,4 if name=='Stone' else 16);end()
 for f in objs[name].data.polygons:f.use_smooth=name!='Stone'
proof('Stone',V((.5,.26,.4)),[(-.2,0),(0,.2),(.2,0)],(.72,.79,.91),.22)
proof('Water',V((.18,.134,.55)),[(-.034,0),(-.03,.014),(-.019,.022),(-.007,.023),(.012,.016),(.049,.002),(.051,0)],(.47,.79,1),.55)
render('ingame',(-.34,1.095,7),(-.59,.377,0),3.97,1500,1100)
render('game',(.3,.7,2.6),(.35,0,.45),1.90,1500,1100)
# Rotate the entire assembly, including the preview props, around machine +Y.
turn=Matrix.Rotation(.5,4,V(xyz(Y)))
bpy.context.view_layer.update()
for ob in objs.values():
 if not ob.parent:ob.matrix_world=turn@ob.matrix_world
# Off-centre film crop matches the framing of paw_merge without changing camera aim.
cam.data.shift_x=-.117
cam.data.shift_y=-.34
render('paw',(0,1.25/.32,3.4/.32),(0,.12/.32,-.15/.32),3.08,840,510)
print('DONE')




