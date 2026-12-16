## build time of an Astra specimen (headless):
##   godot --headless --path godot -s res://tests/astra_time.gd -- name=amethyst seeds=1-8
extends SceneTree

func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := String(s).split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var scr := load("res://scripts/astra/%s.gd" % a.get("name", "amethyst")) as GDScript
	var rg := String(a.get("seeds", "1-8")).split("-")
	var worst := 0
	for sd in range(int(rg[0]), int(rg[1]) + 1):
		var t0 := Time.get_ticks_usec()
		var n: Node3D = scr.call("build", sd)
		var ms := (Time.get_ticks_usec() - t0) / 1000
		worst = maxi(worst, ms)
		var tris := 0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh:
				for si in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(si)
					var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
					tris += (idx.size() if idx.size() else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		print("ASTRATIME seed %d: %d ms, %d triangles, genes %s" % [sd, ms, tris, n.get_meta("astra_genes", {}).keys()])
		n.free()
	print("ASTRATIME worst %d ms" % worst)
	quit()
