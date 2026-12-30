"""Blender presentation rig. All coordinates and paint come from spelaeus.py."""
import bpy
import numpy as np
from mathutils import Vector
from math import radians, sin, cos


def material(kind, rough, hair=False):
    m = bpy.data.materials.new(name='Shaft' if hair else 'Hide %02d' % kind)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    wire = m.node_tree.links.new
    bs = nodes.get('Principled BSDF')
    color = nodes.new('ShaderNodeAttribute')
    color.attribute_name = 'pigment'
    color.location = (-750,360)
    wire(color.outputs['Color'], bs.inputs['Base Color'])
    bs.inputs['Roughness'].default_value = rough
    bs.inputs['Specular IOR Level'].default_value = .18 if kind in (0,9) else .298
    if kind in (1,2,3,5,6,7,8):
        bs.inputs['Coat Weight'].default_value = .26 if kind in (5,6,7) else (.127 if kind==1 else .151)
        bs.inputs['Coat Roughness'].default_value = .142 if kind in (5,6,7) else .224
    if kind==12:
        bs.inputs['IOR'].default_value = 1.334
        bs.inputs['Specular IOR Level'].default_value = .51
        bs.inputs['Transmission Weight'].default_value = .67
        bs.inputs['Coat Weight'].default_value = .19
    if kind in (0,9):
        bs.inputs['Sheen Weight'].default_value = .219
    if kind in (3,4,8):
        bs.inputs['Subsurface Weight'].default_value = .068
        bs.inputs['Subsurface Scale'].default_value = .04
    if kind in (0,1,2,3,4,8,11):
        coord = nodes.new('ShaderNodeTexCoord')
        coord.location = (-1120,0)
        noise = nodes.new('ShaderNodeTexNoise')
        noise.location = (-880,0)
        noise.inputs['Scale'].default_value = 109. if kind!=8 else 86.
        noise.inputs['Detail'].default_value = 3.1
        noise.inputs['Roughness'].default_value = .66
        wire(coord.outputs['Object'],noise.inputs['Vector'])
        bump = nodes.new('ShaderNodeBump')
        bump.location = (-380,0)
        bump.inputs['Strength'].default_value = .42 if kind!=4 else .21
        bump.inputs['Distance'].default_value = .009 if kind==1 else (.012 if kind in (2,3) else .006)
        wire(noise.outputs['Fac'],bump.inputs['Height'])
        if kind==1:
            pores = nodes.new('ShaderNodeTexVoronoi')
            pores.location = (-850,-410)
            pores.feature = 'DISTANCE_TO_EDGE'
            pores.inputs['Scale'].default_value = 113.
            wire(coord.outputs['Object'],pores.inputs['Vector'])
            b = nodes.new('ShaderNodeBump')
            b.location = (-610,-325)
            b.inputs['Strength'].default_value = .73
            b.inputs['Distance'].default_value = .008
            wire(pores.outputs['Distance'],b.inputs['Height'])
            wire(b.outputs['Normal'],bump.inputs['Normal'])
        wire(bump.outputs['Normal'],bs.inputs['Normal'])
    return m


def add_mesh(name, p, f, c, material, normals=None):
    data = bpy.data.meshes.new(name)
    data.vertices.add(len(p))
    data.vertices.foreach_set('co',p.astype('f').ravel())
    data.loops.add(3*len(f))
    data.loops.foreach_set('vertex_index',f.astype('i').ravel())
    data.polygons.add(len(f))
    data.polygons.foreach_set('loop_start',np.arange(0,len(f)*3,3,dtype='i'))
    data.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
    data.update()
    paint = data.color_attributes.new(name='pigment',domain='POINT',type='FLOAT_COLOR')
    paint.data.foreach_set('color',np.column_stack((c,np.ones(len(c)))).astype('f').ravel())
    if normals is not None:
        data.normals_split_custom_set_from_vertices(normals.tolist())
    data.materials.append(material)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def light(name, at, power, size, tint, target=Vector((0,0,0))):
    data = bpy.data.lights.new(name,'AREA')
    data.energy = power
    data.shape = 'DISK'
    data.size = size
    data.color = tint
    lamp = bpy.data.objects.new(name,data)
    lamp.location = at
    lamp.rotation_euler = (target-Vector(at)).to_track_quat('-Z','Y').to_euler()
    bpy.context.collection.objects.link(lamp)


def rig(sc, opts):
    sc.render.engine = 'CYCLES'
    if not opts.cpu:
        try:
            cycles = bpy.context.preferences.addons['cycles'].preferences
            cycles.compute_device_type = 'OPTIX'
            cycles.refresh_devices()
            found = False
            for device in cycles.devices:
                device.use = device.type=='OPTIX'
                if device.use:
                    print(device.name, flush=True)
                    found = True
            if found:
                sc.cycles.device = 'GPU'
        except Exception as exc:
            print('CPU fallback:',exc)
    sc.cycles.samples = opts.samples
    sc.cycles.max_bounces = 4
    sc.cycles.diffuse_bounces = 2
    sc.cycles.use_denoising = True
    sc.cycles.use_adaptive_sampling = True
    sc.render.resolution_percentage = 100
    sc.render.resolution_x = opts.res
    sc.render.resolution_y = opts.res
    sc.render.image_settings.file_format = 'PNG'
    sc.render.use_persistent_data = True
    sc.render.film_transparent = False
    sc.world = bpy.data.worlds.new('Slate')
    sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes.get('Background')
    bg.inputs['Color'].default_value = (.101,.122,.157,1.)
    bg.inputs['Strength'].default_value = .52
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.view_settings.exposure = .27
    light('Winter sun',(-3.85,-4.72,4.12),735,3.54,(1,.858,.72))
    light('Sky',(3.7,-3.63,2.),390,3.43,(.68,.81,1))
    light('Guard hair',(-2.87,2.84,2.70),505,1.56,(1,.82,.59))
    light('Slate rim',(3.4,2.81,.38),248,1.34,(.61,.71,1))
    light('Bounce',(-.05,-3.53,-2.62),98,3.14,(1,.79,.69))
    camera = bpy.data.objects.new('Turntable',bpy.data.cameras.new('Portrait'))
    bpy.context.collection.objects.link(camera)
    sc.camera = camera
    camera.data.lens = 86.
    return camera


def frame(camera, name):
    az,el,span,offset = {
        'front':(0,-7,3.62,.14), 'three':(-39,-1.5,3.85,.29),
        'side':(-89,0,4.79,-.275), 'back':(126,10,4.99,-.623),
        'right':(56,-4,4.01,.22), 'below':(-24,-23,3.76,.18),
        'detail':(-22,1,2.36,.74), 'close':(0,0,1.79,1.02)
    }[name]
    a,b = radians(az),radians(el)
    height = {'front':-.303,'three':-.172,'side':-.078,'back':-.194}.get(name,-.057)
    center = Vector((0,-offset,height))
    d = (camera.data.lens/camera.data.sensor_width)*span
    camera.location = center + Vector((sin(a)*cos(b),-cos(a)*cos(b),sin(b)))*d
    camera.rotation_euler = (center-camera.location).to_track_quat('-Z','Y').to_euler()
