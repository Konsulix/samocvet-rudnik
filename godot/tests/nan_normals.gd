extends Node
## Meshes of a find with NaN / zero / inf normals (they draw garbage on a phone: Metal strips isnan in shaders).
##   "$G" --headless --path godot res://tests/nan_normals.tscn -- [sid=trilobite] [kind=fossil] [area=2] [n=40]
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var n := int(args.get("n", "40"))
	var bad_total := 0
	for i in n:
		var st := Stones.roll(90000 + i * 37, int(args.get("area", "2")), 1.2, 3)
		st.sid = String(args.get("sid", "trilobite"))
		st.kind = String(args.get("kind", "fossil"))
		var r := SpecimenBuilder.build(Spec.of_stone(st))
		for m in r.find_children("*", "MeshInstance3D", true, false):
			var mesh := (m as MeshInstance3D).mesh
			if mesh == null: continue
			for s in mesh.get_surface_count():
				var arr := mesh.surface_get_arrays(s)
				var nr = arr[Mesh.ARRAY_NORMAL]
				var vx = arr[Mesh.ARRAY_VERTEX]
				var bad := 0
				var zero := 0
				if nr != null:
					for v: Vector3 in nr:
						if is_nan(v.x) or is_nan(v.y) or is_nan(v.z) or is_inf(v.x): bad += 1
						elif v.length_squared() < 1e-10: zero += 1
				var vb := 0
				if vx != null:
					for v: Vector3 in vx:
						if is_nan(v.x) or is_nan(v.y) or is_nan(v.z): vb += 1
				if bad + zero + vb > 0:
					bad_total += 1
					print("BAD seed %d %s %s: nan %d zero %d nanvert %d of %d" % [90000 + i * 37, m.name, str(m.get_parent().name), bad, zero, vb, (nr as PackedVector3Array).size() if nr != null else 0])
		r.free()
	print("NANDONE ", bad_total)
	get_tree().quit()
