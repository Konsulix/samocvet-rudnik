## Measures the butterflies' models for Astra's flight (scripts/astra/life_flight.gd: FEET, TOES, the phase of the raised wings and of
## the bottom of the stroke), on the skinned mesh, wingspan 1. godot --headless --path godot res://tests/astra_fly_fit.tscn -- save=x
extends Node3D

func _ready() -> void:
	for kind: String in SpecButterfly.KINDS:
		var f := SpecButterfly.put_model(self, Rng32.new(1), kind, "glide", 1.0, true, Vector3.ZERO, Vector3.UP, [])
		f.set_process(false)
		f.position = Vector3.ZERO
		f.basis = Basis.IDENTITY
		f.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var L: float = f.ap.get_animation(f.anim.fly).length
		var hs: PackedStringArray = []
		var up := 0
		var down := 0
		var tops: Array = []
		for i in 24:
			var pts := _points(f, String(f.anim.fly), L * i / 24.0)
			var hi := -INF
			var wide := 0.0
			for p: Vector3 in pts:
				if absf(p.z) > 0.25 * 1.0: hi = maxf(hi, p.y)
				wide = maxf(wide, absf(p.z))
			var top := 0.0
			for p: Vector3 in pts: top = maxf(top, p.y)
			tops.append(top)
			if top > float(tops[up]): up = i
			if top < float(tops[down]): down = i
			hs.append("%.2f" % top)
		for clip: String in (["fly", "sit"] if f.anim.has("sit") else ["fly"]):
			var at := L * up / 24.0 if clip == "fly" else 0.0
			var pts := _points(f, String(f.anim[clip]), at)
			var lo := Vector3(0, INF, 0)
			for p: Vector3 in pts:
				if p.y < lo.y: lo = p
			print("FIT %-12s %s feet %.4f toes (%.4f, 0, %.4f)  raised %.3f lowest %.3f  clip %.2f s  child %s" % [kind, clip, -lo.y, lo.x, lo.z, up / 24.0, down / 24.0, L, str(f.get_child(0).position)])
		print("   tops ", " ".join(hs))
		f.free()
	get_tree().quit()

func _points(f: Node3D, clip: String, at: float) -> PackedVector3Array:
	if f.ap.current_animation != clip: f.ap.play(clip, 0.0)
	f.ap.seek(at, true)
	var out := PackedVector3Array()
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible: continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var to := SpecUtil.rel_xform(mi, f)
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			if sk == null or mi.skin == null or ar[Mesh.ARRAY_BONES] == null:
				for i in range(0, v.size(), 2): out.append(to * v[i])
				continue
			var ts: Array[Transform3D] = []
			var sx := SpecUtil.rel_xform(sk, f)
			for b in mi.skin.get_bind_count():
				var bi := mi.skin.get_bind_bone(b)
				if bi < 0: bi = sk.find_bone(mi.skin.get_bind_name(b))
				ts.append(sx * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
			var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
			var per := bo.size() / v.size()
			for i in range(0, v.size(), 2):
				var p := Vector3.ZERO
				for k in per:
					var w := we[i * per + k]
					if w > 0.0: p += (ts[bo[i * per + k]] * v[i]) * w
				out.append(p)
	return out
