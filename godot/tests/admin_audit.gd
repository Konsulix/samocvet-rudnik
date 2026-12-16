extends Node
## (16.12) what the tester's panel (Admin) offers, against what the game has: every legendary effect, pair, beast's own
## legend and species listed; every one asked for gives a find that has it; every species and effect's find builds.
## godot --headless --path godot res://tests/admin_audit.tscn -- [n=2] [build] [only=fx|pairs|beasts|species]
## Lines: AUDIT ok/MISSING/WRONG …; with `build` each find is built here (a script error shows in the log after its
## BUILD line)

var args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(args.get("n", "2"))
	var only := String(args.get("only", ""))
	var bad := 0
	# --- what is listed
	if only == "" or only == "lists":
		var listed := {}
		for grp: Array in Admin.FX_GROUPS:
			for id: String in grp[1]:
				listed[id] = true
				if not SpecLegend.FX_N.has(id):
					print("AUDIT WRONG listed effect with no name (never shown): ", id)
					bad += 1
		for id: String in SpecLegend.FX_N:
			if id == "ghost" or SpecLegend.SAME.has(id): continue
			if not listed.has(id):
				print("AUDIT MISSING effect not in a group (shows under Other): ", id)
				bad += 1
		for b: String in SpecBeastFx.GHOST_IN:
			if not b in Admin.OWN_BEASTS:
				print("AUDIT MISSING beast with its own legend not offered: ", b, " (", SpecBeastFx.GHOST_IN[b], ")")
				bad += 1
		for b: String in Admin.OWN_BEASTS:
			if not SpecBeastFx.GHOST_IN.has(b):
				print("AUDIT WRONG offered beast has no own legend: ", b)
				bad += 1
		for pid: String in SpecLegend.PAIRS:
			if not Admin.PAIR_BODY.has(pid):
				print("AUDIT MISSING pair with no body: ", pid)
				bad += 1
			if not SpecLegend.PAIR_N.has(pid):
				print("AUDIT MISSING pair with no name: ", pid)
				bad += 1
		var sp_listed := {}
		for grp: Array in Admin.species_groups():
			for id: String in grp[1]: sp_listed[id] = true
		for id: String in Data.SP:
			if not sp_listed.has(id):
				print("AUDIT MISSING species: ", id)
				bad += 1
		for id: String in Admin.SHOWY + Admin.SKULL_SP:
			if not Data.SP.has(id):
				print("AUDIT WRONG species in a list but not in the game: ", id)
				bad += 1
		print("AUDIT lists: %d effects, %d pairs, %d beasts, %d species" % [listed.size(), SpecLegend.PAIRS.size(), Admin.OWN_BEASTS.size(), sp_listed.size()])
	# --- asked for, got
	var asks: Array = []
	if only == "" or only == "fx":
		for grp: Array in Admin.FX_GROUPS:
			for id: String in grp[1]: asks.append(id)
	if only == "" or only == "pairs":
		for pid: String in SpecLegend.PAIRS: asks.append(pid)
	if only == "" or only == "beasts":
		for b: String in Admin.OWN_BEASTS: asks.append("%s@%s" % [SpecBeastFx.GHOST_IN[b], b])
	for fx: String in asks:
		var hit := 0
		var words := []
		for k in n:
			var st := Admin._find(1 + randi() % 999999, "", fx)
			var want := SpecLegend.one(fx.get_slice("@", 0))
			var ok: bool = SpecLegend.one(Admin.fx_of(st)) == want and not st.get("missed", false)
			if "@" in fx and String(st.get("beast", "")) != fx.get_slice("@", 1): ok = false
			if ok: hit += 1
			words.append(Admin._told(st))
			if args.has("build") and k == 0: _build(fx, st)
		if hit < n:
			bad += 1
			print("AUDIT WRONG %-14s %d/%d  %s" % [fx, hit, n, words])
		else:
			print("AUDIT ok    %-14s %d/%d  %s" % [fx, hit, n, words.slice(0, 1)])
	# --- every species, one find each, built
	if only == "species" or (only == "" and args.has("build")):
		for id: String in Data.SP:
			var st := Admin._find(1 + randi() % 999999, id, "")
			if st.sid != id:
				print("AUDIT WRONG species asked ", id, " got ", st.sid)
				bad += 1
			_build(id, st)
	print("AUDIT done, problems: ", bad)
	get_tree().quit()

func _build(what: String, st: Dictionary) -> void:
	print("BUILD ", what, " ", st.get("sid", ""), " ", st.get("form", st.get("kind", "")))
	var t0 := Time.get_ticks_msec()
	var r: Node3D = SpecimenBuilder.build(Spec.of_stone(st))
	var ms := Time.get_ticks_msec() - t0
	if r == null:
		print("AUDIT WRONG build gave nothing: ", what)
	elif ms > 3000:
		print("AUDIT SLOW build %s %d ms" % [what, ms])
	if r: r.free()
