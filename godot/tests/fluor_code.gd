## the secret way of a fluorescent legend on Astra's stone, played whole: its plan's swipes on a level of its depth, the board
## won, the geode owed and the stone spent. Runs the game itself:
## godot --headless --path godot res://tests/fluor_code.tscn -- save=fluorcode quiet level=1 gen depth=0
extends Node

func _ready() -> void:
	var st := {}
	for i in 60000:
		var s := Stones.roll(1 + i * 7919, 0, 0.9, 0, true)
		if String(s.get("astra_fx", "")) == "fluor": st = s; break
	st.area = 0
	st.dl = 0
	Save.d.coll = [st]
	Save.d.owed = []
	print("STONE ", st.sid, " way ", Stones.code_of(st))
	add_child((load("res://scenes/main.tscn") as PackedScene).instantiate())
	var lv: Level = null
	for i in 1200:
		await get_tree().process_frame
		lv = get_tree().get_first_node_in_group("level") as Level
		if lv and lv.model and not lv._resolving: break
	if lv == null: print("FLUOR_CODE no level"); get_tree().quit(1); return
	print("LEVEL depth ", lv.model.depth, " ways ", Stones.codes_for(lv.model.depth).size())
	for d: Vector2i in Stones.code_of(st): lv._code_step(d)
	print("WON ", lv._code_won == int(st.id), " geodes on the board ", lv.model.bonus.size())
	lv._win()
	await get_tree().create_timer(0.5).timeout
	var kept: Dictionary = Save.d.coll[0]
	print("FLUOR_CODE done ", kept.get("code_done", false), " owed ", (Save.d.owed as Array).size(), " again ", Stones.codes_for(0).size())
	get_tree().quit()
