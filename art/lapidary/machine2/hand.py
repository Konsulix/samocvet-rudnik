# Sculpt in thousandths of a lap radius. Cross sections follow each digit.

grip=q-X*.38
start('Hand',O)
def sweep(sections,n=16):
 prev=None
 for i,(x,y,z,w,h) in enumerate(sections):
  p=V((x,y,z))
  d=unit(V(sections[min(i+1,len(sections)-1)][:3])-V(sections[max(0,i-1)][:3]))
  v=unit(d.cross(X));u=v.cross(d)
  row=[vert(p+w*u*cos(t*tau/n)+h*v*sin(t*tau/n)) for t in range(n)]
  if prev:join(prev,row,'ghost')
  else:face(row[::-1],'ghost')
  prev=row
 face(prev,'ghost')
# Rotate the grip round the wood, bringing the wrist above the knuckles.
def digit(rows):
 a=radians(55);c=cos(a);s=sin(a)
 sweep([(1.29*x,1.22*(c*y+s*z),1.22*(c*z-s*y),1.15*w,1.22*h) for x,y,z,w,h in rows])
digit([(-7,166,224,79,63),(-13,142,188,82,60),(-9,128,160,87,61),(-6,111,125,94,66),(-5,93,85,110,66),(-3,87,45,119,53),(0,82,2,122,41),(0,76,-36,116,34),(0,71,-57,100,23)])
for i,(x,w,R,stop) in enumerate([(-91,30,89,293),(-29,30,82,309),(33,28,75,305),(91,24,70,276)]):
 sec=[(x*.77,96,60,w+5,31),(x,87-i*6,2,w+2,35)]
 for ang,f in [(31,1.08),(51,1.04),(76,.96),(101,1),(128,.9),(155,.91),(182,.86),(208,.8),(232,.79),(stop-22,.77),(stop-10,.64),(stop,.31)]:
  a=radians(ang);r=R+(5 if ang in (31,101,155) else 1)
  sec.append((x+(1.5-i)*max(0,ang-170)*.044,r*cos(a),-r*sin(a),w*f*.86,w*f*.93))
 digit(sec)
# Opposed thumb crosses the curled index on the near side.
digit([(-46,104,121,48,44),(-78,72,103,50,45),(-109,32,89,42,38),(-126,-7,79,35,34),(-128,-49,66,33,33),(-115,-82,45,31,32),(-91,-107,17,30,29),(-69,-118,-7,26,25),(-55,-118,-20,13,14)])
# Wrist, flexor mass, projecting olecranon and upper arm.
arm=[(-10,211,-30,93,75),(-7,271,-29,96,79),(2,338,-14,89,73),
 (21,465,17,100,86),(48,633,63,131,112),(63,738,88,135,118),
 (76,823,112,112,100),(84,879,120,105,104),(93,940,77,102,102),
 (103,1040,5,121,124),(110,1160,-83,145,136),(115,1280,-155,137,123),
 (120,1390,-218,127,116),(122,1460,-252,123,110)]
prev=None
n=36
for i,(x,y,z,w,h) in enumerate(arm):
 p=V((-x,y,z))
 d=unit(V(arm[min(i+1,len(arm)-1)][:3])-V(arm[max(i-1,0)][:3]))
 d.x=-d.x
 v=unit(d.cross(X));u=v.cross(d)
 row=[]
 for j in range(n):
  t=j*tau/n
  ridge=1+.043*cos(3*t+y*.003)+.023*sin(5*t-y*.004)
  row.append(vert(p+ridge*(u*w*cos(t)+v*h*sin(t))))
 if prev:join(prev,row,'ghost')
 else:face(row[::-1],'ghost')
 prev=row
for scale,offset,amp in [(1,54,1),(.72,44,.88),(.53,-29,.2),(.27,-54,0)]:
 row=[]
 for j in range(n):
  t=j*tau/n
  tear=85*max(0,cos(7*t+.4))**3+31*sin(4*t)+19*cos(11*t)-20
  row.append(vert(p+scale*(u*w*cos(t)+v*h*sin(t))+d*(offset+amp*tear)))
 join(prev,row,'ghost');prev=row
face(prev,'ghost')
ghost=bpy.data.materials.new('Spirit');mats['ghost']=ghost
ghost.use_nodes=True
spirit=ghost.node_tree.nodes.get('Principled BSDF')
spirit.inputs['Base Color'].default_value=(.48,.78,.76,1)
spirit.inputs['Roughness'].default_value=.55
end()
hand=objs['Hand']
bpy.context.view_layer.objects.active=hand;hand.select_set(True)
hand.data.remesh_voxel_size=3.0
bpy.ops.object.voxel_remesh()
def apply_mod(kind,**opts):
 mod=hand.modifiers.new(kind,kind)
 for k,v in opts.items():setattr(mod,k,v)
 bpy.ops.object.modifier_apply(modifier=mod.name)
import bmesh
bm=bmesh.new();bm.from_mesh(hand.data)
seed=min(bm.verts,key=lambda v:v.co.z)
keep={seed};stack=[seed]
while stack:
 v=stack.pop()
 for e in v.link_edges:
  w=e.other_vert(v)
  if w not in keep:keep.add(w);stack.append(w)
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v not in keep],context='VERTS')
bm.to_mesh(hand.data);bm.free()
apply_mod('SMOOTH',factor=.85,iterations=7)
apply_mod('DECIMATE',ratio=3470/sum(len(f.vertices)-2 for f in hand.data.polygons),use_collapse_triangulate=True)
for v in hand.data.vertices:
 x,z,y=v.co
 t=.38-x*.001
 radius=max(.036,.036+.026*(t-.309)/.181) if t<.49 else .064
 if t<.278:radius=.052
 r=hypot(y,z)
 # Ease the curled digits onto the taper, fading out before the wrist.
 k=max(1-.128*min(1,max(0,(245-r)/95)),(radius+.007)*1000/max(.001,r))
 v.co=(-x*.001,-z*k*.001,y*k*.001)
hand.location=xyz(grip);hand.rotation_euler.z=pi
for e in hand.data.edges:e.use_edge_sharp=False
for f in hand.data.polygons:f.use_smooth=True
hand.data.update()
print('Grip',grip,'Hand triangles',len(hand.data.polygons))

anchor=bpy.data.objects.new('ArmTop',None)
sc.collection.objects.link(anchor);anchor.parent=hand
anchor.location=xyz((.122,1.505,.274))
