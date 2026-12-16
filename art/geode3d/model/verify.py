import bpy,json,struct,os,numpy as np
from pathlib import Path
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
from collections import Counter
os.chdir(Path(__file__).resolve().parent)
raw=Path('geode.glb').read_bytes()
j=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
assert all(im['mimeType']=='image/jpeg' for im in j['images'])
assert len(j['images'])==6
for n in j['nodes']:
    assert 'matrix' not in n and n.get('rotation',[0,0,0,1])==[0,0,0,1] and n.get('scale',[1]*3)==[1]*3
    if n['name']=='Whole':assert 'COLOR_0' in j['meshes'][n['mesh']]['primitives'][0]['attributes']
bpy.ops.wm.read_factory_settings(use_empty=True)
assert 'FINISHED' in bpy.ops.import_scene.gltf(filepath=os.path.abspath('geode.glb'))
obs=bpy.context.scene.objects
names=['Whole']+['Chunk'+str(i) for i in range(8)]
assert set(obs.keys())==set(names)
assert obs['Whole'].location.length<1e-7
points=[];faces=[];volumes=[];counts=[];skin={};cuts=Counter();errors=[];bounds=[]
def key(f):
    a,b,c=f
    return min((a,b,c),(b,c,a),(c,a,b))
for index,name in enumerate(names):
    o=obs[name];m=o.data
    V=np.array([v.co[:] for v in m.vertices]);W=V+np.array(o.location)
    F=np.array([p.vertices[:] for p in m.polygons]);counts.append(len(F))
    A,B,C=V[F].transpose(1,0,2);v=(A*np.cross(B,C)).sum(1)
    center=v@(A+B+C)/(4*v.sum());volumes.append(v.sum()/6)
    assert v.sum()>0 and (not index or np.linalg.norm(center)<1e-5)
    print(name,len(F),'volume',volumes[-1],'glTF origin',tuple(np.round([o.location.x,o.location.z,-o.location.y],6).tolist()))
    tree=KDTree(len(points)+len(W))
    for k,p in enumerate(points):tree.insert(p,k)
    base=len(points)
    for k,p in enumerate(W):tree.insert(p,base+k)
    tree.balance()
    ids=[]
    for p in W:
        k=min(t[1] for t in tree.find_range(p,2e-6));ids.append(k)
        errors.append(np.linalg.norm(p-(points[k] if k<base else W[k-base])))
    points.extend(W)
    tris=np.array(ids)[F].tolist()
    edges=Counter((a,b) for f in tris for a,b in zip(f,f[1:]+f[:1]))
    assert all(n==1 and edges[b,a]==1 for (a,b),n in edges.items())
    uv=np.array([l.uv[:] for l in m.uv_layers.active.data]).reshape(-1,3,2)
    for f,poly,tex in zip(tris,m.polygons,uv):
        if index:faces.append(f)
        if m.materials[poly.material_index].name=='Break':
            cuts[key(f)]+=1
        else:
            tag=key(f);tu=np.roll(tex,-f.index(tag[0]),axis=0)
            if index:
                assert np.max(abs(tu-skin.pop(tag)))<1e-6
                bounds.extend([points[k] for k in f])
            else:skin[tag]=tu
    if not index:ref=W
assert not skin and all(n==1 and cuts[key(f[::-1])]==1 for f,n in cuts.items())
assert abs(sum(volumes[1:])-volumes[0])<1e-5
assert np.max(abs(np.ptp(ref,axis=0)-np.ptp(bounds,axis=0)))<2e-6
# Exclude coincident interfaces and incident triangles from crossing tests.
bvh=BVHTree.FromPolygons(points,faces,all_triangles=True)
bad=[(i,k) for i,k in bvh.overlap(bvh) if i<k and set(faces[i]).isdisjoint(faces[k])]
print('crossings',len(bad),'max weld distance',max(errors),'paired cuts',len(cuts)//2)
assert not bad
print('size',len(raw),'triangles',counts[0],sum(counts[1:]),'dimensions XYZ',np.ptp(ref,axis=0)[[0,2,1]])
print('DONE')
