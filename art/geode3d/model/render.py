S.render.engine='CYCLES';S.cycles.samples=12;S.cycles.max_bounces=3;S.cycles.use_denoising=True
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type='OPTIX';prefs.refresh_devices()
    for device in prefs.devices:device.use=device.type=='OPTIX'
    if any(d.use for d in prefs.devices):S.cycles.device='GPU'
except Exception as err:print(err)
S.render.resolution_x=S.render.resolution_y=900;S.render.resolution_percentage=100
S.world=bpy.data.worlds.new('Umber');S.world.use_nodes=True
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.013,.008,.006,1)
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast'
def aim(o):o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-6,.12));cam=S.camera=bpy.context.object
cam.data.type='ORTHO';cam.data.ortho_scale=2.46;aim(cam)
def light(pos,color,power,size):
    bpy.ops.object.light_add(type='AREA',location=pos)
    o=bpy.context.object;o.data.energy=power;o.data.color=color;o.data.shape='DISK';o.data.size=size;aim(o)
light((-3,-3,4),(1,.89,.79),465,1.65)
light((3,-3,.9),(.73,.82,1),146,3.8)
light((2,2,3),(1,.77,.56),380,1.9)
light((0,-3,-2),(1,.7,.5),34,3)
def render(label):
    S.render.filepath=os.path.abspath('preview_'+label+'.png')
    bpy.ops.render.render(write_still=True)
for o in chunks:o.hide_render=True
render('front')
cam.location=(3.9,-5,1.65);aim(cam);render('34')
cam.location=(0,-6,.12);aim(cam)
mask=bpy.data.materials.new('Mask');mask.use_nodes=True
nodes=mask.node_tree.nodes;link=mask.node_tree.links.new
tex=nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(os.path.abspath('geode_mask.png'));tex.image.colorspace_settings.name='Non-Color'
em=nodes.new('ShaderNodeEmission');link(tex.outputs[0],em.inputs[0]);link(em.outputs[0],nodes.get('Material Output').inputs[0])
whole.data.materials[0]=mask
S.view_settings.look='None';S.view_settings.view_transform='Standard';render('mask')
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast'
whole.hide_render=True
for i,o in enumerate(chunks):
    o.hide_render=False
    a=math.radians([223,317,270,0,137,43,180,90][i])
    x,z=[(-1.41,-1.15),(1.24,-1.03),(0,-1.21),(1.71,-.025),(-1.19,1.14),(1.18,1.08),(-1.83,-.17),(.03,1.25)][i]
    o.location=Vector((x,.12 if i&2 else -.12,z))
    o.rotation_euler=(.48*math.sin(a),.18*math.cos(a),-.48*math.cos(a))
S.render.resolution_x=1100;S.render.resolution_y=900;cam.data.ortho_scale=5.04;cam.location=(.18,-6,.36);aim(cam);render('exploded')

