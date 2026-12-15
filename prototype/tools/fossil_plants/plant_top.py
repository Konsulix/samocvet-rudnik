# Fossil plant prints from scans of slabs (Digital Atlas of Ancient Life, CC0): each scan is laid face up and seen from
# straight above, twice — its colour (unlit) and its height — so the game can take the plant's shape and relief.
#   blender -b -P plant_top.py -- <folder with the .glb> <out folder> [names] [px]
# Writes <name>_col.png, <name>_hgt.png (16 bit), and for both sides of the slab <name>_side<0|1>_col.png to choose by eye
# when the side is unclear (the scanned face is the one with the picture).
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
# names, each with the side its plant is on when it is known (name:0 or name:1, from the <name>_side<0|1>_col.png pair)
NAMES = argv[2].split(",") if len(argv) > 2 and argv[2] != "-" else [f[:-4] for f in sorted(os.listdir(SRC)) if f.endswith(".glb")]
SIDE = {}
for i, n in enumerate(NAMES):
	if ":" in n:
		NAMES[i], SIDE[n.split(":")[0]] = n.split(":")[0], int(n.split(":")[1])
PX = int(argv[3]) if len(argv) > 3 else 2048
os.makedirs(OUT, exist_ok=True)


def clear():
	for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
	for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)


def coords(o):
	me = o.data
	co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co)
	co = co.reshape(-1, 3)
	m = np.array(o.matrix_world)
	return co @ m[:3, :3].T + m[:3, 3]


def emit_mat(name, color_socket_fn):
	mat = bpy.data.materials.new(name); mat.use_nodes = True
	nt = mat.node_tree; nt.nodes.clear()
	out = nt.nodes.new("ShaderNodeOutputMaterial")
	em = nt.nodes.new("ShaderNodeEmission")
	color_socket_fn(nt, em.inputs[0])
	nt.links.new(em.outputs[0], out.inputs[0])
	return mat


def render(path, bit16):
	sc = bpy.context.scene
	sc.render.image_settings.file_format = "PNG"
	sc.render.image_settings.color_depth = "16" if bit16 else "8"
	sc.render.image_settings.color_mode = "RGBA"
	sc.render.filepath = path
	bpy.ops.render.render(write_still=True)


sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
sc.render.film_transparent = True
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "None"

for name in NAMES:
	clear()
	bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name + ".glb"))
	ms = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	for o in bpy.context.scene.objects: o.select_set(o in ms)
	bpy.context.view_layer.objects.active = ms[0]
	if len(ms) > 1: bpy.ops.object.join()
	o = bpy.context.view_layer.objects.active
	bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	co = coords(o)
	c = co.mean(axis=0)
	w, v = np.linalg.eigh(np.cov((co - c).T))
	# axes: longest along X, shortest (the slab's normal) along Z
	ax = v[:, 2]; ay = v[:, 1]; az = np.cross(ax, ay)
	# the scanned face: most of the faces' area looks that way (a slab scanned from above is open underneath)
	me = o.data
	nrm = np.empty(len(me.polygons) * 3); me.polygons.foreach_get("normal", nrm); nrm = nrm.reshape(-1, 3)
	area = np.empty(len(me.polygons)); me.polygons.foreach_get("area", area)
	side = float(np.sum((nrm @ az) * area))
	R = np.array([ax, ay, az])
	o.matrix_world = Matrix(np.block([[R, (-R @ c)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]]).tolist())
	bpy.context.view_layer.update()
	co = coords(o)
	lo, hi = co.min(axis=0), co.max(axis=0)
	ext = hi - lo
	# the colour: whatever image the scan's material had, unlit
	img = None
	for m in me.materials:
		if m and m.use_nodes:
			for n in m.node_tree.nodes:
				if n.type == "TEX_IMAGE" and n.image and img is None: img = n.image
	def col_fn(nt, sock):
		t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
		nt.links.new(t.outputs[0], sock)
	def hgt_fn(nt, sock):
		g = nt.nodes.new("ShaderNodeNewGeometry")
		sp = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(g.outputs["Position"], sp.inputs[0])
		mr = nt.nodes.new("ShaderNodeMapRange")
		mr.inputs[1].default_value = float(lo[2]); mr.inputs[2].default_value = float(hi[2])
		nt.links.new(sp.outputs[2], mr.inputs[0])
		nt.links.new(mr.outputs[0], sock)
	mc = emit_mat("col", col_fn); mh = emit_mat("hgt", hgt_fn)
	cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"
	cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
	cd.ortho_scale = float(ext[0]) * 1.02
	cd.clip_end = 100.0
	sc.render.resolution_x = PX
	sc.render.resolution_y = max(16, int(PX * ext[1] / ext[0] * 1.0 + 0.5))
	cd.sensor_fit = "HORIZONTAL"
	cmid = (lo + hi) * 0.5
	for s in (0, 1):
		up = 1.0 if s == 0 else -1.0
		cam.location = Vector((float(cmid[0]), float(cmid[1]), float(cmid[2] + up * (ext[2] + 5.0))))
		cam.rotation_euler = (0.0, 0.0, 0.0) if s == 0 else (math.pi, 0.0, 0.0)
		o.data.materials.clear(); o.data.materials.append(mc)
		face = SIDE.get(name, 0 if side >= 0 else 1)
		tag = "" if s == face else "_back"
		if name in SIDE and tag != "": continue
		if not name in SIDE: render(os.path.join(OUT, f"{name}_side{s}_col.png"), False)
		if tag == "":
			o.data.materials.clear(); o.data.materials.append(mh)
			# from below the height reads upside down: flip so 1 is always the face's top
			if s == 1: mh.node_tree.nodes["Map Range"].inputs[1].default_value, mh.node_tree.nodes["Map Range"].inputs[2].default_value = float(hi[2]), float(lo[2])
			render(os.path.join(OUT, f"{name}_hgt.png"), True)
			o.data.materials.clear(); o.data.materials.append(mc)
			render(os.path.join(OUT, f"{name}_col.png"), False)
	print("TOP", name, "ext", tuple(round(float(e), 4) for e in ext), "faces", len(me.polygons), "img", img.name if img else None, img.size[:] if img else None, "side", round(side, 4))
