# A young shoot for the spring's card's sprouts (CardSpring): one shoot of the western bracken scan (ffish.asia /
# floraZia, CC0), stood up and rendered from the side into a transparent picture.
#   blender -b -P fern_sprite.py -- <folder with the downloads> <out.png>
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "flowers", "flower_prep.py"), encoding="utf-8").read()
_src = _src.split("\nos.makedirs(OUT, exist_ok=True)")[0]
_argv = sys.argv[sys.argv.index("--") + 1:]
OUT_PNG = _argv[1]
sys.argv = sys.argv[:sys.argv.index("--") + 1] + [_argv[0], os.path.dirname(OUT_PNG), "-"]
exec(_src)

hi = load(os.path.join(SRC, "cc0__western_bracken_fern.glb"))
ps = parts(hi, 12, 0.004)
shoot = ps[1]
for o in ps:
	if o != shoot: bpy.data.objects.remove(o, do_unlink=True)
stand(shoot, "pca", 0.0, None)
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
sc.render.film_transparent = True
sc.render.resolution_x = 256
sc.render.resolution_y = 512
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("w"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.55, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
sc.world = w
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 3.0
sun.rotation_euler = (math.radians(50), 0, math.radians(-40)); sc.collection.objects.link(sun)
bpy.context.view_layer.update()
_c = coords(shoot)
dims = Vector(tuple(_c.max(axis=0) - _c.min(axis=0)))
cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = max(dims.z, dims.x * 2.0) * 1.04
cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
# (its side that shows the crook of its head best)
best = None
for a in range(0, 360, 30):
	d = Vector((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0.0))
	co = coords(shoot)
	spread = float(np.ptp(co @ np.array([d.y * -1.0, d.x, 0.0])))
	if best is None or spread > best[0]: best = (spread, d)
d = best[1]
box_c = Vector((0, 0, dims.z * 0.5))
cam.location = box_c + d * 5.0
cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = OUT_PNG
bpy.ops.render.render(write_still=True)
co = coords(shoot)
print("SPRITE done", tuple(dims), co.min(axis=0), co.max(axis=0), tuple(shoot.location), tuple(shoot.scale), tuple(cam.location), cd.ortho_scale)
