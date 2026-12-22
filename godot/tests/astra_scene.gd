## (22.12) What her stones really show against what they say: for each built stone — the gene `gene` in astra_genes, in
## `grown` (so a chip), and in the scene (a material of the stone whose shader draws it: uniform `anomaly` >= 0).
## godot --headless --path godot res://tests/astra_scene.tscn -- save=x sp=garnet,gold n=300 [from=1] [ids] [skull]
## ids — seeds as the game gives them (the finds' ids), not 1..n; skull — the skulls with this species' crystals
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(a.get("n", 300))
	var from := int(a.get("from", 1))
	# (old: as it was before the thinning; same: every other gene, the colour and the weight must match the old build)
	var Inc := load("res://scripts/astra/common/inclusions.gd") as GDScript
	Inc.set("thin", not a.has("old"))
	for sp: String in String(a.get("sp", "quartz")).split(","):
		var A := load("res://scripts/astra/%s.gd" % ("skull" if a.has("skull") else sp)) as GDScript
		var gene := 0
		var chip := 0
		var scene := 0
		var odd: Array = []
		var late := 0      # an anomaly past the card's five badges
		var changed: Array = []
		var cut := 0
		var t0 := Time.get_ticks_msec()
		for i in n:
			var sd := from + i
			if a.has("ids"): sd = 100000 + (sd * 48271) % 2147483647
			var r: Node3D = A.call("build", sd, {mineral = sp, integ = 100}) if a.has("skull") else A.call("build", sd)
			var g := (r.get_meta("astra_genes", {}) as Dictionary).has("anomaly")
			var c := g and (r.get_meta("grown", {}) as Dictionary).has("anomaly")
			var s := drawn(r)
			gene += int(g)
			chip += int(c)
			scene += int(s)
			if g != s or c != s: odd.append(sd)
			if g and (r.get_meta("astra_genes") as Dictionary).keys().find("anomaly") >= 5: late += 1
			if a.has("same") and not g and not Inc.call("kept", sd, sp):
				Inc.set("thin", false)
				var o: Node3D = A.call("build", sd)
				Inc.set("thin", true)
				var og: Dictionary = (o.get_meta("astra_genes", {}) as Dictionary).duplicate()
				if og.erase("anomaly"):
					cut += 1
					if str(og) != str(r.get_meta("astra_genes")) or str(o.get_meta("mass")) != str(r.get_meta("mass")): changed.append(sd)
				o.free()
			r.free()
		print("SCENE %s%s: n=%d gene=%.1f%% chip=%.1f%% drawn=%.1f%% mismatch=%s late=%d cut=%d changed=%s  %d s" % [sp, " skull" if a.has("skull") else "", n,
			100.0 * gene / n, 100.0 * chip / n, 100.0 * scene / n, str(odd), late, cut, str(changed), (Time.get_ticks_msec() - t0) / 1000])
	get_tree().quit()

static func drawn(n: Node) -> bool:
	if n is GeometryInstance3D:
		var ms: Array = [(n as GeometryInstance3D).material_override]
		var me: Mesh = (n as MeshInstance3D).mesh if n is MeshInstance3D else (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh else null
		if me:
			for i in me.get_surface_count(): ms.append(me.surface_get_material(i))
		for m in ms:
			if m is ShaderMaterial:
				var v: Variant = (m as ShaderMaterial).get_shader_parameter("anomaly")
				if v != null and float(v) >= 0.0: return true
	for c in n.get_children():
		if drawn(c): return true
	return false
