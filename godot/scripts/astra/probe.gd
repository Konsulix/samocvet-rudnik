## adapter probe (not Astra's): a prism on a slab, one gene
extends RefCounted

const TITLE := "Adapter Probe"

static func build(seed_v: int) -> Node3D:
	var root := Node3D.new()
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 0.3, 1.0)
	slab.mesh = bm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.35, 0.32, 0.3)
	slab.material_override = sm
	root.add_child(slab)
	var c := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.radial_segments = 6
	pm.top_radius = 0.18
	pm.bottom_radius = 0.22
	pm.height = 1.1
	c.mesh = pm
	c.position = Vector3(0, 0.7, 0)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.55, 0.3, 0.85)
	cm.roughness = 0.1
	c.material_override = cm
	root.add_child(c)
	root.set_meta("astra_genes", {"tall": "tall prism"})
	root.set_meta("grown", {"tall": [[Vector3(0, 1.1, 0), Vector3(0, 0, 1)]]})
	return root
