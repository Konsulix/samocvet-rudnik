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
pivots.update(Flywheel=(-1.29,.45,-.18),Pulley=(-1.29,-.305,.82),GearA=(-.999,-.292,.86),GearB=(-.789,-.292,.86),DripCan=(-.91,0,-.655),DripTip=(1.36,.25,1.005))
pivots['Crank']=pivots['Flywheel'];pivots['Belt']=pivots['Pulley']
assert set(nodes)==set(pivots) and len(d['nodes'])==12
assert d['nodes'][nodes['DripCan']['children'][0]]==nodes['DripTip']
assert 'mesh' not in nodes['DripTip']
assert np.allclose(np.add(pivots['DripCan'],pivots['DripTip']),[.45,.25,.35])
pos={};total=0
for name,n in nodes.items():
 assert 'matrix' not in n and n.get('rotation',[0,0,0,1])==[0,0,0,1] and n.get('scale',[1]*3)==[1]*3
 assert np.allclose(n.get('translation',[0]*3),pivots[name])
 if 'mesh' not in n:continue
 pts=[];count=0
 for p in d['meshes'][n['mesh']]['primitives']:
  attrib={k:acc(v) for k,v in p['attributes'].items()}
  idx=acc(p['indices']).reshape(-1,3)
  assert idx.max()<len(attrib['POSITION']) and p.get('mode',4)==4
  count+=len(idx);pts.append(attrib['POSITION'])
  if name=='Belt':
   uv=attrib['TEXCOORD_0'];assert np.allclose(uv.min(0),0) and np.allclose(uv.max(0),[16,1])
   rings=np.unique(uv[:,0]);assert len(rings)==79
   path=np.array([pts[-1][uv[:,0]==u].mean(0) for u in rings])
   assert np.allclose(path[0],path[-1])
   assert np.allclose(np.linalg.norm(np.diff(path,axis=0),axis=1),np.diff(rings)*5.421992245/16,rtol=.002)
   for center,part,rad in [(np.zeros(3),path[:25],.124),(np.subtract(pivots['Flywheel'],pivots['Pulley']),path[25:-1],.714)]:
    assert np.allclose(np.linalg.norm(part-center,axis=1),rad,atol=1e-6)
 pos[name]=np.concatenate(pts);total+=count;print(name,count)
assert total<25000
t=pos['Disc'];assert t[:,1].max()==0 and np.isclose(np.linalg.norm(t[t[:,1]==0][:,[0,2]],axis=1).max(),1)
assert np.isclose(pos['Base'][:,1].min(),-.512)
assert np.isclose(np.linalg.norm(pos['Guard'][:,[0,2]],axis=1).min(),1.008)
assert len(d['images'])==15
for im in d['images']:
 pic=Image.open(io.BytesIO(view(im['bufferView'])))
 assert pic.format=='JPEG' and im['mimeType']=='image/jpeg'
 assert pic.size==((1024,)*2 if im['name'].startswith('lap') else (512,)*2)
 if im['name']=='lap_mr':
  mr=np.array(pic).mean((0,1))/255;print('lap MR',mr);assert abs(mr[1]-.22)<.015 and mr[2]>.99
def outline(name,n):
 p=pos[name];p=p[np.isclose(p[:,2],-.022)]
 z=np.unique(np.round(p[:,0]+1j*p[:,1],6));assert len(z)==4*n
 return z[np.argsort(np.angle(z))]
a0=outline('GearA',16);b0=outline('GearB',12)
def side(a,b,c):return ((b-a).conj()*(c-a)).imag>0
for r in np.linspace(0,1,721):
 a=a0[:,None]*np.exp(2j*np.pi*r/16);b=b0*np.exp(-2j*np.pi*r/12)+.21
 c=np.roll(a,1,0);e=np.roll(b,1)
 assert not ((side(a,c,b)!=side(a,c,e))&(side(b,e,a)!=side(b,e,c))).any(),r
print(total,'triangles,',size,'bytes')
for label in ['34','front','top','game']:
 im=Image.open('preview_'+label+'.png');im.verify()
print('DONE')
