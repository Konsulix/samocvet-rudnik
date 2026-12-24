## (24.12) Do Astra's butterflies come down? Every find with a flock flies for `secs` with no drawing; counted: landings of
## each, and the longest anyone hung waiting over its perch (a wait that never ends: a column of them in the air).
## godot --headless --path godot res://tests/astra_landing.tscn -- save=x sp=quartz,amethyst [n=60] [secs=60]
extends Node
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var Life: GDScript = load("res://scripts/astra/our_life.gd")
	var secs := float(a.get("secs", 60))
	var jump := 0.0
	var wide := 0.0
	var tot := {finds = 0, stuck = 0, flies = 0, never = 0, bare = 0, landed = 0}
	for sid: String in String(a.get("sp", "quartz")).split(","):
		var done := 0
		for sd in range(int(a.get("from", 1)), 4000):
			if done >= int(a.get("n", 12)): break
			if not "flies" in Life.roll(sd): continue
			if String(a.get("many", "1")) == "1" and (load("res://scripts/astra/life_flight.gd") as GDScript).flock(sd).size() < 2: continue
			done += 1
			var st := {id = 700000 + sd, sid = sid, kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 50, area = 0, dl = 1, test = true, integ = 100}
			Stones.astra_mark(st)
			st.astra_seed = sd
			var r := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
			r.process_mode = Node.PROCESS_MODE_DISABLED
			add_child(r)
			var fl: Array = r.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("update_pose") and "_leg" in n)
			var sat: Array[int] = []
			var hung: Array[float] = []
			var worst: Array[float] = []
			var was: Array[int] = []
			for f in fl:
				sat.append(0); hung.append(0.0); worst.append(0.0); was.append(0)
			const DT := 1.0 / 30.0
			for i in int(secs / DT):
				for k in fl.size():
					var p0: Vector3 = fl[k].fly.position
					fl[k].update_pose(DT)
					if i > 0 and p0.distance_to(fl[k].fly.position) > 2.0 * fl[k].wings:
						print("JUMP %s %d fly %d at %.1f s: leg %d, pilot %d at %s, perch %d, %s -> %s (wings %.2f)" % [sid, sd, k, i * DT, fl[k]._leg, fl[k]._guide_state, fl[k]._guide_pos, fl[k].current, p0, fl[k].fly.position, fl[k].wings])
					if i > 0: jump = maxf(jump, p0.distance_to(fl[k].fly.position) / fl[k].wings)
					wide = maxf(wide, Vector2(fl[k].fly.position.x, fl[k].fly.position.z).length() / fl[k].span)
					var leg: int = fl[k]._leg
					if leg == 2 and was[k] != 2: sat[k] += 1
					was[k] = leg
					# (hangs over its perch, its pilot thinks it sits)
					hung[k] = hung[k] + DT if leg == 0 and fl[k]._guide_state == 2 else 0.0
					worst[k] = maxf(worst[k], hung[k])
			if fl.size():
				tot.finds += 1
				tot.flies += fl.size()
				tot.landed += sat.reduce(func(x: int, y: int) -> int: return x + y, 0)
				if (fl[0].sites as Array).is_empty(): tot.bare += 1
				for k in fl.size(): if sat[k] == 0: tot.never += 1
				if worst.max() > 12.0: tot.stuck += 1
				print("FLOCK %s %d perches %d landed %s waited %s %s" % [sid, sd, fl[0].sites.size(), sat, worst.map(func(w: float) -> String: return "%.1f" % w), "STUCK" if worst.max() > 12.0 else ""])
			r.free()
	print("TOTAL %s, longest step in a frame %.2f of its wings, farthest from the middle %.2f of the find" % [tot, jump, wide])
	get_tree().quit()
