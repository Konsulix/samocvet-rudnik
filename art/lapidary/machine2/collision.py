"""Run with Blender -b --factory-startup --python-exit-code 1 -P collision.py."""
import bpy, os
from math import tau
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from itertools import combinations
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath('machine.glb'))
objs={o.name:o for o in bpy.context.scene.objects if o.type=='MESH'}
X,Y,Z=Vector((1,0,0)),Vector((0,0,1)),Vector((0,-1,0))
def tree(n,a=0,w=X):
 ob=objs[n];m=ob.data
 mat=ob.matrix_world@Matrix.Rotation(a,4,w)
 return BVHTree.FromPolygons([mat@v.co for v in m.vertices],[tuple(f.vertices) for f in m.polygons],all_triangles=True)
trees={n:tree(n) for n in objs}
faces=objs['Hand'].data.polygons
crossings=[(a,b) for a,b in trees['Hand'].overlap(trees['Hand']) if a<b and not set(faces[a].vertices).intersection(faces[b].vertices)]
assert not crossings, crossings
joints=[{'Disc','Hub'},{'Base','DripCan'},{'Flywheel','Crank'}]
for a,b in combinations(objs,2):
 if {a,b} not in joints:
  assert not trees[a].overlap(trees[b]),(a,b)
for a,b,w,v,n,m in [('Pulley','GearA',X,Z,16,-16),('GearA','GearB',Z,Z,19,-17),('GearB','Shaft',Z,X,16,-16),('Shaft','Spindle',X,Y,16,16)]:
 # A half-tooth phase error must make each mesh interfere.
 assert trees[a].overlap(tree(b,tau*.5/m,v)),(a,b,'no engagement')
 for i in range(241):
  t=tau*i/240
  assert not tree(a,t/n,w).overlap(tree(b,t/m,v)),(a,b,i)
 print('Passed mesh',a,b,flush=True)
for name,axis in [('Flywheel',X),('Crank',X),('Pulley',X),('GearA',Z),('GearB',Z),('Shaft',X),('Spindle',Y),('Disc',Y),('Hub',Y)]:
 for i in range(72):
  moving=tree(name,tau*i/72,axis)
  for fixed in ['Base','Guard','Belt','DripCan']:
   assert not moving.overlap(trees[fixed]),(name,fixed,i)
 print('Passed static clearances',name,flush=True)
home=objs['Hand'].matrix_world.copy()
axle=objs['Crank'].matrix_world.translation
for i in range(144):
 angle=tau*i/144
 mat=home.copy()
 mat.translation=axle+Matrix.Rotation(angle,3,X)@(home.translation-axle)
 objs['Hand'].matrix_world=mat
 hand=tree('Hand')
 for name in objs:
  if name=='Hand':continue
  other=tree(name,angle) if name in ('Crank','Flywheel') else trees[name]
  assert not hand.overlap(other),('Hand',name,i)
print('Passed hand orbit')
print('DONE')
