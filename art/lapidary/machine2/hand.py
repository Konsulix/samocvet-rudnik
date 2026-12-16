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
sweep([(-55,295,457,108,90),(-54,290,449,109,91),(-39,227,340,97,77),(-22,167,238,84,65),(-13,142,188,82,60),(-9,128,160,87,61),(-6,111,125,94,66),(-5,93,85,110,66),(-3,87,45,119,53),(0,82,2,122,41),(0,76,-36,116,34),(0,71,-57,100,23)])
for i,(x,w,R,stop) in enumerate([(-91,30,89,293),(-29,30,82,309),(33,28,75,305),(91,24,70,276)]):
 sec=[(x*.77,96,60,w+5,31),(x,87-i*6,2,w+2,35)]
 for ang,f in [(31,1.08),(51,1.04),(76,.96),(101,1),(128,.9),(155,.91),(182,.86),(208,.8),(232,.79),(stop-22,.77),(stop-10,.64),(stop,.31)]:
  a=radians(ang);r=R+(5 if ang in (31,101,155) else 1)
  sec.append((x+(1.5-i)*max(0,ang-170)*.044,r*cos(a),-r*sin(a),w*f*.9,w*f))
 sweep(sec)
# Opposed thumb crosses the curled index on the near side.
sweep([(-46,104,121,48,44),(-78,72,103,50,45),(-109,32,89,42,38),(-126,-7,79,35,34),(-128,-49,66,33,33),(-115,-82,45,31,32),(-91,-107,17,30,29),(-69,-118,-7,26,25),(-55,-118,-20,13,14)])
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
apply_mod('SMOOTH',factor=.85,iterations=7)
apply_mod('DECIMATE',ratio=2400/sum(len(f.vertices)-2 for f in hand.data.polygons),use_collapse_triangulate=True)
for v in hand.data.vertices:
 x,z,y=v.co
 t=.38-x*.001
 radius=max(.036,.036+.026*(t-.309)/.181) if t<.49 else .064
 if t<.278:radius=.052
 k=max(1,(radius+.0085)*1000/max(.001,hypot(y,z)))
 v.co=(-x*.001,-z*k*.001,y*k*.001)
hand.location=xyz(grip);hand.rotation_euler.z=pi
for e in hand.data.edges:e.use_edge_sharp=False
for f in hand.data.polygons:f.use_smooth=True
hand.data.update()
print('Grip',grip,'Hand triangles',len(hand.data.polygons))
