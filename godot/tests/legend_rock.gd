## Which of Astra's species always stand on a rock (her lava grows out of one: Stones.LAVA_BARE).
## godot --headless --path godot res://tests/legend_rock.tscn -- n=24 part=0/3
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(a.get("n", 24))
	var part := String(a.get("part", "0/1")).split("/")
	var i := -1
	for sid: String in AstraSpecies.LIST:
		i += 1
		if i % int(part[1]) != int(part[0]): continue
		var bare: Array = []
		var t0 := Time.get_ticks_msec()
		var done := 0
		for k in n:
			if Time.get_ticks_msec() - t0 > int(a.get("ms", 5000)): break
			var sd := 1 + k * 7919 + k
			var r := SpecimenBuilder.build({seed = sd, sid = sid, astra = String(AstraSpecies.LIST[sid].script)})
			done += 1
			if r == null: continue
			if not r.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.has_meta("base") and m.mesh != null and m.visible):
				bare.append(sd)
			r.free()
		print("ROCK %s: bare %d of %d %s" % [sid, bare.size(), done, bare.slice(0, 4)])
	get_tree().quit()
