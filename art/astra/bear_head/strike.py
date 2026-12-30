"""Two projections of the animal for the 2D layers.

-P strike.py -- <directory> --views shadow --coat .23 --res 448 --samples 5
-P strike.py -- <directory> --views paw --res 368 --samples 18
ffmpeg -i shadow%02d.png -vf alphaextract,tile=4x4 -frames:v 1 shadow.png
ffmpeg -i paw%02d.png -vf tile=4x4 -frames:v 1 strike.png
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from spelaeus import (geo, sc, opts, grid, vec, col, lin, sin, cos, pi, L, knots,
                      wave, mix, clamp, fade, xyz, unit, coat, blender, pose, FUR,
                      ENAMEL, build_body)
from render import material, add_mesh, rig, light
import bpy
import numpy as np
from mathutils import Vector
from math import radians
from bpy_extras.object_utils import world_to_camera_view


def paw():
    # A weight-bearing forepaw. The five metacarpals converge towards
    # the wrist and the claws rake back towards the pads at the tip.
    for i in range(-2,3):
        q = i*.234
        off = .044*i*i-.022*i
        u,v = grid(28,30,True)
        a = 2*pi*u
        rad = knots(v,[(0,.008),(.18,.126),(.43,.146),(.75,.127),(.898,.107),(1,.006)])[...,0]
        y = .394-.833*v+off
        x = q*(.79+.237*v)-.013*sin(pi*v)
        z = .022+.186*sin(v*.84*pi)
        p = vec(x+rad*sin(a),y,z+rad*1.17*cos(a))
        p += vec(.004,.003,.006)*col(wave(p*15))
        pigment = mix(L(.083,.041,.022),L(.259,.172,.095),.29+.17*wave(p*4)+.11*wave(p*12))
        geo.patch('Knuckle',p,pigment,FUR,wrap=True,outward=vec(x,y,z),groom='paw')
        geo.ball('Digital pad',L(q,-.287+off,-.017),L(.116,.175,.094),L(.082,.045,.036),2)
        # Horn: strong ridge, compressed towards the inside of the curve,
        # palest along worn cutting edges, no emissive claws.
        u,v = grid(38,28,True)
        a = 2*pi*u
        z = .219+.043*sin(pi*v)-.357*v**2
        y = -.275 - (.584-.012*i*i)*v + off + .154*v**3
        x = q*(.97+.16*v)-.033*v-.025*v*v
        path = vec(x,y,z)
        bend = unit(np.gradient(path,axis=0))
        side = unit(np.cross(bend,vec(0.,0.,1.)))
        ridge = unit(np.cross(bend,side))
        rad = knots(v,[(0,.045),(.17,.080),(.31,.075),(.64,.049),(.93,.014),(1,.00072)])[...,0]
        rad *= 1+.067*sin(5*a+2.42*v)+.02*sin(11*a+.3*i)
        p = path+side*col(sin(a)*rad*.812)+ridge*col(cos(a)*rad*1.25)
        pigment = mix(L(.131,.087,.042),L(.878,.739,.493),
                      clamp(.065+fade(.091,.924,v)*.74+.067*sin(19*a+.612*v)+.089*cos(a*3)))
        pigment *= col(.936+.058*wave(p*36)+.039*wave(p*94))
        geo.patch('Horn',p,pigment,ENAMEL,wrap=True,outward=path)
    u,v = grid(34,58,True)
    a = 2*pi*u
    y,rx,rz,z = xyz(knots(v,[(0,-.339,.013,.012,.08),(.153,-.18,.412,.192,.086),
                      (.287,.068,.554,.277,.054),(.46,.382,.529,.349,-.005),
                      (.682,.72,.477,.438,-.112),(.95,1.399,.609,.657,-.496),
                      (1.,1.671,.629,.681,-.664)]))
    p = vec(rx*sin(a)+.11*v,y,z+rz*cos(a))
    c = mix(L(.116,.064,.043),L(.291,.192,.106),.32+.177*wave(p*5)+.163*wave(p*9))
    geo.patch('Wrist',p,c,FUR,wrap=True,outward=vec(0,y,z),groom='paw')
    geo.ball('Heel',L(.017,.107,-.187),L(.416,.291,.11),L(.083,.046,.033),2)


def realize():
    from spelaeus import ROUGH
    root = bpy.data.objects.new('Pose', None)
    bpy.context.collection.objects.link(root)
    for name,p,f,n,c,kind,weights,uv in geo.parts:
        if kind not in geo.mats:
            geo.mats[kind] = material(kind,ROUGH[kind])
        target = pose(p, weights, opts.jaw, opts.snarl)
        add_mesh(name,blender(target),f,lin(c),geo.mats[kind]).parent = root
    if opts.coat:
        coat()
    for obj in bpy.context.scene.objects:
        if obj.type=='CURVES':
            obj.parent = root
    return root


def cast():
    build_body()
    # Turn at the atlas joint: on rearing, the nape runs back into the
    # shoulders below the head. The ear on the torch side pricks up.
    for name,p,_,_,_,_,_,_ in geo.parts:
        p[:,1] -= .80*np.maximum(0.,-p[:,2]-.27)**1.48
        if name=='Notched pinna':
            p[:,1] += (.317 if p[0,0]<0 else -.048)*fade(.63,1.044,p[:,1])
            p[:,2] += .29*(p[:,2]+.135)-.047
    # Chest and forelimbs continue below the silhouette of the actual
    # head. The paw is clear of the jaws in profile even at phone size.
    geo.ball('Chest',L(.15,-2.16,-.87),L(1.09,1.977,1.066),L(.11,.08,.063),FUR,res=29)
    arc = np.linspace(0,1,39)
    line = vec(-.661-.137*arc,-2.502+.601*arc,-.96+1.963*arc)
    geo.tube('Raised arm',line,.457-.197*arc,L(.113,.079,.049),FUR,sides=23)
    geo.ball('Raised paw',L(-.814,-1.947,1.026),L(.39,.271,.372),L(.08,.063,.029),FUR)
    for i in range(5):
        line = vec(-.583-i*.117-.04*arc,-2.146+.088*i-.26*arc**2,1.2+.445*arc-.017*(i-2)**2)
        geo.tube('Nail',line,.047*(1.025-arc),L(.65,.5,.32),ENAMEL,axes=(1,0,0))
    cam = rig(sc,opts)
    mat = bpy.data.materials.new('Occlusion')
    nodes = mat.node_tree.nodes
    emit = nodes.new('ShaderNodeEmission')
    emit.inputs[0].default_value = (.001,.001,.001,1.)
    mat.node_tree.links.new(emit.outputs[0],nodes['Material Output'].inputs[0])
    sc.view_layers[0].material_override = mat
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 5.45
    center = Vector((0,.181,-1.045))
    cam.location = center+Vector((-11,-3.45,0))
    cam.rotation_euler = (center-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.film_transparent = True
    # The silhouette is a real side projection. The bear rears, the foreleg
    # swings from the shoulder and the jaw gapes through the same hinge as
    # in the card. Only the alpha channel is needed on stone.
    joint = Vector((0,.96,-2.502))
    for i in range(16):
        t = i/15.
        opts.jaw = .035+.965*fade(.086,.95,t)
        opts.snarl = .13+.87*fade(.043,.702,t)
        root = realize()
        arm = bpy.data.objects.new('Shoulder',None)
        bpy.context.collection.objects.link(arm)
        arm.parent = root
        arm.location = joint
        for obj in root.children:
            if obj.name.startswith(('Raised','Nail')):
                obj.parent = arm
                obj.location = -joint
        arm.rotation_euler[0] = .76-.618*fade(.01,.917,t)
        arm.rotation_euler[2] = .12*(1.-t)
        root.rotation_euler[0] = -.053-.438*t
        root.rotation_euler[2] = .194*(1.-t)
        root.location.z = -.107*(1.-t)
        sc.render.filepath = str(opts.out/('shadow%02d.png'%i))
        bpy.ops.render.render(write_still=True)
        for obj in list(root.children_recursive)+[root]:
            data = obj.data
            bpy.data.objects.remove(obj,do_unlink=True)
            if data and not data.users:
                if isinstance(data,bpy.types.Mesh):
                    bpy.data.meshes.remove(data)
                elif isinstance(data,bpy.types.Curves):
                    bpy.data.hair_curves.remove(data)


def strike():
    paw()
    root = realize()
    cam = rig(sc,opts)
    for obj in sc.objects:
        if obj.type=='LIGHT':
            obj.data.energy *= .15
    light('Fire',(-1.88,-1.31,-.46),134,1.59,(1.,.51,.205))
    light('Nail glint',(1.13,-1.81,-.44),108,.79,(1.,.881,.648))
    light('Top edge',(-.811,1.292,.615),95,1.17,(1.,.456,.117))
    sc.render.film_transparent = True
    sc.render.resolution_y = int(opts.res*1.42)
    sc.render.resolution_x = opts.res
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 2.45
    cam.location = (0,-8,.281)
    cam.rotation_euler = (radians(90),0,0)
    nails = [obj for obj in sc.objects if obj.name.startswith('Horn')]
    for i in range(16):
        t = i/15.
        root.rotation_euler[0] = -.814*fade(.401,0.,t)+.669*fade(.65,1.,t)
        root.rotation_euler[2] = .371+.49*fade(.46,0.,t)-.592*fade(.694,1.,t)
        root.rotation_euler[1] = .232*fade(.51,0.,t)-.197*fade(.64,1.,t)
        bpy.context.view_layer.update()
        coords = [world_to_camera_view(sc,cam,n.matrix_world @ n.data.vertices[-1].co) for n in nails]
        print('Claws',i,' '.join('%.3f %.3f'%(p.x,1-p.y) for p in coords),flush=True)
        sc.render.filepath = str(opts.out/('paw%02d.png'%i))
        bpy.ops.render.render(write_still=True)


if opts.views=='shadow':
    cast()
else:
    strike()
