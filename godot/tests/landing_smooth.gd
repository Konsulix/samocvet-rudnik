extends Node
## How evenly Astra's butterflies come down (25.12): stones built, their pilots stepped by hand at 60 frames a second, and from the
## hang over the perch to a second and a half after the feet touch, the hardest frame of each landing — the body's jolt (change of
## its step, in wings), its turn, the wings' step: godot --headless --path godot res://tests/landing_smooth.tscn -- save=x [sid=calcite] [seeds=8] [secs=90] [verbose]
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var all := {}
	var n_st := 0
	var sd := int(a.get("from", "1"))
	while n_st < int(a.get("seeds", "6")) and sd < 200:
		sd += 1
		var st := {id = 700000 + sd, sid = String(a.get("sid", "calcite")), kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 50, area = 1, dl = 1, test = true, integ = 100}
		Stones.astra_mark(st)
		st.astra_seed = sd
		var g := SpecimenBuilder.build(Spec.of_stone(st))
		add_child(g)
		var fl: Array = g.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("update_pose") and "_leg" in n)
		if fl.is_empty():
			g.free()
			continue
		n_st += 1
		for f in fl: f.set_process(false)
		run(fl, float(a.get("secs", "90")), all, a.has("verbose"), sd)
		g.free()
	for k in all:
		var r: Array = all[k]
		var mean := func(i: int) -> float: return r.reduce(func(s: float, x: Array) -> float: return s + x[i], 0.0) / r.size()
		var mx := func(i: int) -> float: return r.reduce(func(s: float, x: Array) -> float: return maxf(s, x[i]), 0.0)
		print("LAND %-12s %3d landings  jolt %.3f (max %.3f)  turn %.1f° (%.1f°)  wings %.2f (%.2f)  bobs %.1f  | near the spot: jolt %.3f (%.3f)  bobs %.1f" % [k, r.size(), mean.call(0), mx.call(0), mean.call(1), mx.call(1), mean.call(2), mx.call(2), mean.call(3), mean.call(4), mx.call(4), mean.call(5)])
	get_tree().quit()

func run(fl: Array, secs: float, all: Dictionary, verbose: bool, sd: int) -> void:
	var st := {}
	for t in int(secs * 60):
		for f in fl:
			f.update_pose(1.0 / 60.0)
			var fly: Object = f.fly
			var body: Vector3 = fly.position + fly.basis * (fly.get_child(0) as Node3D).position
			var q: Quaternion = fly.basis.get_rotation_quaternion()
			var ap: AnimationPlayer = fly.ap
			var wing: float = fly.pose_a if not fly.full else ap.current_animation_position
			var clip := String(ap.current_animation)
			if not st.has(f): st[f] = {p = body, v = Vector3.ZERO, q = q, w = wing, on = false, worst = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0], at = ["", "", ""], path = [], after = 0.0, clip = clip, vy = 0.0}
			var s: Dictionary = st[f]
			var v: Vector3 = body - s.p
			var jolt: float = (v - s.v).length() / f.wings
			var turn := rad_to_deg(q.angle_to(s.q))
			var ws: float = absf(wing - s.w) if clip == s.clip else 9.0
			if fly.full and ws < 9.0 and ws > 0.5 * ap.current_animation_length: ws = absf(ws - ap.current_animation_length)
			if f._leg == 1 and not s.on:
				s.on = true
				s.worst = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
				s.path = []
				s.after = 0.0
			elif s.on:
				var where := "leg %d s %.2f touch %.2f hover %.2f" % [f._leg, f._s / fly.size, f._touch, f._hover]
				for i in 3:
					var x: float = [jolt, turn, ws][i]
					if x > s.worst[i]:
						s.worst[i] = x
						s.at[i] = where
				if signf(v.y) != signf(s.vy) and absf(v.y) > 0.002 * f.wings: s.worst[3] += 1
				# the last of it: from three body lengths over the spot
				if f._s < 3.0 * fly.size or f._leg == 2:
					s.worst[4] = maxf(s.worst[4], jolt)
					if signf(v.y) != signf(s.vy) and absf(v.y) > 0.002 * f.wings: s.worst[5] += 1
				s.path.append(snappedf(body.y / f.wings, 0.001))
				if f._leg == 2: s.after += 1.0 / 60.0
				if s.after > 1.5 or f._leg in [0, 3]:
					if not all.has(fly.kind): all[fly.kind] = []
					all[fly.kind].append(s.worst.duplicate())
					if verbose: print("PATH ", fly.kind, " ", s.path)
					if verbose: print("  ", sd, " ", fly.kind, " ", s.worst.map(func(x: float) -> float: return snappedf(x, 0.001)), " ", s.at)
					s.on = false
			s.p = body
			s.v = v
			s.q = q
			s.w = wing
			s.clip = clip
			if absf(v.y) > 0.002 * f.wings: s.vy = v.y
