import bpy,os,sys,math
from pathlib import Path
import numpy as np
from mathutils import Vector
os.chdir(Path(__file__).resolve().parent)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def material(name):
    m=bpy.data.materials.new(name);m.use_nodes=True
    n=m.node_tree.nodes;link=m.node_tree.links.new
    bs=n.get('Principled BSDF')
    for s,target in [('color','Base Color'),('rough','Roughness'),('normal','Normal')]:
        tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(os.path.abspath(name.lower()+'_'+s+'.jpg'))
        if s!='color':tex.image.colorspace_settings.name='Non-Color'
        out=tex.outputs[0]
        if s=='normal':
            nm=n.new('ShaderNodeNormalMap');link(out,nm.inputs['Color']);out=nm.outputs[0]
        link(out,bs.inputs[target])
    return m
rind=material('Rind');fresh=material('Break')
data=np.load('surface.npz')
P,T,U,G,K,H,C=[data[k] for k in ('p','T','uv','groups','cuts','pairs','col')]
def create(name,vs,faces,uv,count,center):
    me=bpy.data.meshes.new(name)
    me.from_pydata((vs-center).tolist(),[],faces.tolist());me.update()
    me.materials.append(rind)
    if count<len(faces):me.materials.append(fresh)
    me.polygons.foreach_set('material_index',(np.arange(len(faces))>=count).astype('i'))
    me.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
    layer=me.uv_layers.new(name='UVMap')
    layer.data.foreach_set('uv',np.asarray(uv,'f').ravel())
    obj=bpy.data.objects.new(name,me);S.collection.objects.link(obj);obj.location=center
    return obj
skin,remap=np.unique(T,return_inverse=True)
whole=create('Whole',P[skin],remap.reshape(-1,3),U,len(T),np.zeros(3))
me=whole.data
color=me.color_attributes.new(name='Crack',type='FLOAT_COLOR',domain='POINT')
color.data.foreach_set('color',np.column_stack([C[skin],np.zeros(len(skin)),np.ones(len(skin))]).astype('f').ravel())
me.color_attributes.active_color=color
normals=np.zeros_like(P)
normals[skin]=np.array([v.normal[:] for v in me.vertices])
chunks=[]
for g in range(8):
    outer=T[G==g];count=len(outer)
    sel=(H==g).any(1)
    inner=K[sel].copy();pairs=H[sel]
    rev=pairs[:,1]==g
    inner[rev]=inner[rev,::-1]
    ids,ix=np.unique(np.vstack([outer,inner]),return_inverse=True)
    verts=P[ids];faces=ix.reshape(-1,3)
    uv=np.empty((len(faces),3,2));uv[:count]=U[G==g]
    A,B,D=verts[faces].transpose(1,0,2)
    vol=(A*np.cross(B,D)).sum(1)
    center=vol@(A+B+D)/(4*vol.sum())
    custom=normals[ids][faces]
    fn=np.cross(B-A,D-A)
    for pair in np.unique(pairs,axis=0):
        idx=np.flatnonzero((pairs==pair).all(1))+count
        ax=abs(fn[idx].sum(0)).argmax()
        uv[idx]=np.delete(verts[faces[idx]],ax,axis=2)*.56+.5
        avg=np.zeros_like(verts)
        for t in range(3):np.add.at(avg,faces[idx,t],fn[idx])
        ns=avg[faces[idx]]
        custom[idx]=ns/np.linalg.norm(ns,axis=2,keepdims=True)
    obj=create('Chunk'+str(g),verts,faces,uv,count,center)
    obj.data.normals_split_custom_set(custom.reshape(-1,3).tolist())
    chunks.append(obj)
    print(g,len(faces),vol.sum()/6,center)
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('geode.glb'),export_format='GLB',export_image_format='JPEG',export_jpeg_quality=81,export_vertex_color='ACTIVE',export_yup=True,export_tangents=True)
if '--skip-render' not in sys.argv:exec(Path('render.py').read_text(encoding='utf-8-sig'))

