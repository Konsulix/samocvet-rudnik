import struct,json,io
import numpy as np
from pathlib import Path
from PIL import Image
data=Path('machine.glb').read_bytes()
magic,version,size,jlen,typ=struct.unpack_from('<4sIII4s',data)
assert (magic,version,size,typ)==(b'glTF',2,len(data),b'JSON') and size<3000000
d=json.loads(data[20:20+jlen]);buf=data[28+jlen:]
def view(i):
 v=d['bufferViews'][i];p=v.get('byteOffset',0)
 return buf[p:p+v['byteLength']]
def acc(i):
 a=d['accessors'][i];k={'VEC3':3,'VEC2':2,'SCALAR':1,'VEC4':4}[a['type']]
 values=np.frombuffer(view(a['bufferView']),{5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']],count=a['count']*k,offset=a.get('byteOffset',0)).reshape(-1,k)
 assert np.isfinite(values).all()
 return values
nodes={n['name']:n for n in d['nodes']}
pivots=dict.fromkeys(['Base','Disc','Hub','Guard'],(0,0,0))
pivots.update(Flywheel=(-1.69,.45,-.93),Pulley=(-1.69,-.305,.220),GearA=(-1.33,-.305,.337),GearB=(-1.114,-.305,.337),DripCan=(-.936,0,-.665),DripTip=(1.116,.27,1.215),Shaft=(-1.114,-.305,0),Spindle=(0,0,0))
pivots['Crank']=pivots['Flywheel'];pivots['Belt']=pivots['Pulley']
pivots['Hand']=(-2.07,.11958155,-.76349575)
pivots['ArmTop']=(.122,1.505,.274)
assert d['nodes'][nodes['Hand']['children'][0]]==nodes['ArmTop'] and 'mesh' not in nodes['ArmTop']
assert set(nodes)==set(pivots) and len(d['nodes'])==16
assert d['nodes'][nodes['DripCan']['children'][0]]==nodes['DripTip']
assert 'mesh' not in nodes['DripTip']
assert np.allclose(np.add(pivots['DripCan'],pivots['DripTip']),[.18,.27,.55])
pos={};total=0
for name,n in nodes.items():
 assert 'matrix' not in n and np.allclose(n.get('rotation',[0,0,0,1]),[0,-1,0,0] if name=='Hand' else [0,0,0,1],atol=1e-6) and n.get('scale',[1]*3)==[1]*3
 assert np.allclose(n.get('translation',[0]*3),pivots[name])
 if 'mesh' not in n:continue
 pts=[];count=0
 for p in d['meshes'][n['mesh']]['primitives']:
  attrib={k:acc(v) for k,v in p['attributes'].items()}
  idx=acc(p['indices']).reshape(-1,3)
  assert idx.max()<len(attrib['POSITION']) and p.get('mode',4)==4
  count+=len(idx);pts.append(attrib['POSITION'])
  if name=='Hand':
   assert 2000<=len(idx)<=4000 and len(d['meshes'][n['mesh']]['primitives'])==1
   assert np.allclose(np.linalg.norm(attrib['NORMAL'],axis=1),1)
   verts=attrib['POSITION']
   edges={(int(a),int(b)) for tri in idx for a,b in zip(tri,np.roll(tri,1))}
   print('Hand topology',len(verts),len(edges),len(idx),len(verts)-len(edges)//2+len(idx))
   assert len(edges)==3*len(idx) and all((b,a) in edges for a,b in edges)
   graph=[set() for _ in verts]
   for a,b in edges:graph[a].add(b)
   todo=[0];seen=set()
   while todo:
    i=todo.pop()
    if i not in seen:seen.add(i);todo.extend(graph[i]-seen)
   assert len(seen)==len(verts)
  if name=='Belt':
   uv=attrib['TEXCOORD_0'];assert np.allclose(uv.min(0),0) and np.allclose(uv.max(0),[16,1])
   rings=np.unique(uv[:,0]);assert len(rings)==79
   path=[]
   for j,u in enumerate(rings):
    center=np.zeros(3) if j<25 or j==78 else np.subtract(pivots['Flywheel'],pivots['Pulley'])
    row=pts[-1][uv[:,0]==u];r=.124 if j<25 or j==78 else .714
    radii=np.linalg.norm((row-center)[:,1:],axis=1)
    assert np.isclose(radii.max(),r+.006) and np.allclose(abs(row[:,0]),.015)
    direction=row.mean(0)-center
    path.append(center+r*direction/np.linalg.norm(direction))
   path=np.array(path)
   assert np.allclose(path[0],path[-1],atol=1e-6)
   distance=np.linalg.norm(np.subtract(pivots['Flywheel'],pivots['Pulley']))
   alpha=np.arccos(.59/distance)
   length=2*(np.sqrt(distance**2-.59**2)+alpha*.124+(np.pi-alpha)*.714)
   assert np.allclose(np.linalg.norm(np.diff(path,axis=0),axis=1),np.diff(rings)*length/16,rtol=.002)
   for i,j in [(24,25),(77,78)]:
    fc=np.subtract(pivots['Flywheel'],pivots['Pulley'])
    c1,c2=(0,fc) if i==24 else (fc,0)
    assert abs((path[j]-path[i])@(path[i]-c1))<1e-6
    assert abs((path[j]-path[i])@(path[j]-c2))<1e-6
   print('belt length',length)
 pos[name]=np.concatenate(pts);total+=count;print(name,count)
assert total<25000
t=pos['Disc'];assert t[:,1].max()==0 and np.isclose(np.linalg.norm(t[t[:,1]==0][:,[0,2]],axis=1).max(),1)
assert np.isclose(pos['Base'][:,1].min(),-.760)
assert np.isclose(np.linalg.norm(pos['Guard'][:,[0,2]],axis=1).min(),1.008)
soles=np.unique(pos['Base'][np.isclose(pos['Base'][:,1],-.760)],axis=0)
assert len(soles)==160
for x,z in [(1,1),(-1,1),(1,-1),(-1,-1)]:
 pad=soles[(soles[:,0]*x>0)&(soles[:,2]*z>0)]*[x,1,z]
 assert len(pad)==40 and np.isclose(pad[:,0].mean(),pad[:,2].mean())
 if x==z==1:master=pad
 assert np.max(np.min(np.linalg.norm(master[:,None]-pad,axis=2),axis=1))<1e-6
print('Four mirrored soles, 40 points each at Y = -0.760')
# Clearance in plan from the shoulder's rear edge to the inspection face.
base=pos['Base']
shoulder=base[(base[:,0]<-.5)&(base[:,2]>.5)&np.isclose(base[:,1],-.162)]
rim=base[(base[:,0]<-.92)&np.isclose(base[:,1],-.179)]
face_z=rim[:,2].max()
assert np.isclose(face_z,.421)
gap=shoulder[:,2].min()-face_z
assert .15<=gap<=.25
print('Shoulder to housing face, Z gap',gap)
shaft=pos['GearB'][np.isclose(np.linalg.norm(pos['GearB'][:,:2],axis=1),.017)]
assert np.allclose(np.unique(shaft[:,2]) + pivots['GearB'][2],[.047,.358])
assert len(d['images'])==18
for im in d['images']:
 pic=Image.open(io.BytesIO(view(im['bufferView'])))
 assert pic.format=='JPEG' and im['mimeType']=='image/jpeg'
 assert pic.size==((1024,)*2 if im['name'].startswith('lap') else (1024,512) if im['name'].startswith('plate') else (512,)*2)
 if im['name']=='lap_mr':
  mr=np.array(pic).mean((0,1))/255;print('lap MR',mr);assert abs(mr[1]-.22)<.015 and mr[2]>.99
for name,n in [('GearA',19),('GearB',17)]:
 t=pos[name];t=t[np.isclose(t[:,2],-.019)]
 assert len(np.unique(t,axis=0))==10*n
 assert np.isclose(np.linalg.norm(t[:,:2],axis=1).max(),.006*(n+1.96))
assert np.isclose(np.linalg.norm(np.subtract(pivots['GearA'],pivots['GearB'])),.216)
arm=pos['DripCan']+pivots['DripCan']
assert arm[:,0].max()<.201
mouth=arm[np.isclose(arm[:,1],.27)]
assert np.isclose(np.linalg.norm(mouth[:,[0,2]]-[.18,.55],axis=1).min(),.01)
assert np.linalg.norm([.18-.5,.55-.4])>.22
print(total,'triangles,',size,'bytes')
for label in ['34','front','top','game','gears','plate','hand','paws','close','paw']:
 im=Image.open('preview_'+label+'.png');im.verify()
print('DONE')

