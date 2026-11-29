extends Node
## how many stones "Sell duplicates" offers, and how many it holds back for an achievement's gene without the card
## showing why (no green ribbon). godot --headless --path godot res://tests/dupes_check.tscn -- save=<name>
func _ready() -> void:
	var dup := Museum.dupes()
	var best := {}
	for st in Save.d.coll:
		var gid := Stones.atlas_id(st)
		if not best.has(gid) or int(st.value) > int(best[gid].value): best[gid] = st
	var held := 0
	var silent := 0
	for st in Save.d.coll:
		if dup.has(st) or st == best[Stones.atlas_id(st)] or bool(st.get("legend", false)) or String(st.get("cut", "")) != "": continue
		held += 1
		if Awards.last_genes(st).is_empty() and not Save.is_gift(st) and not bool(st.get("gulp", false)): silent += 1
	print("DUPES stones %d, offered %d, held for a gene %d, of them without a ribbon %d" % [Save.d.coll.size(), dup.size(), held, silent])
	get_tree().quit()
