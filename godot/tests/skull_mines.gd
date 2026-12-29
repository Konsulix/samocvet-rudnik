extends Node
## Run headless with -- save=codex_skulls. Exercise the actual drop and appraisal path.
const MINES := {
	2: ["ammonite","trilobite","petrified_wood","gypsum","celestine","opal","amber"],
	3: ["sulphur","aragonite","obsidian","fulgurite","olivine","realgar","hematite","hauyne"],
	4: ["siderite","barite","galena","sphalerite","chalcedony","fern","rhodochrosite"],
}

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("save=codex_skulls"):
		get_tree().quit(2)
		return
	var count := 0
	var damaged := OS.get_cmdline_user_args().has("damaged")
	var expected := 0
	for area: int in MINES:
		if OS.get_cmdline_user_args().has("cove") and area != 2: continue
		expected += MINES[area].size()*3
		var sids: Array = MINES[area]
		var seen := {}
		for i in range(1,10001):
			var st := Stones.roll(area*100000+i+(20000 if damaged else 0),area,0.4,Data.depths(area).size()-1)
			var sid := String(st.sid)
			if not sid in sids or st.legend: continue
			var beast := String(st.get("beast",""))
			var key := sid+"/"+beast
			if seen.has(key): continue
			var script := String(Stones.ASTRA_OF[sid])
			var skull := not beast.is_empty()
			if st.get("astra","") != ("skull" if skull else script): continue
			if damaged: st.integ = 37
			print("BUILD ",key," ",st.id)
			var obj: Node3D = SpecimenBuilder.build(Spec.of_stone(st))
			var genes: Dictionary = obj.get_meta("skull_genes",{})
			if skull and (genes.get("mineral")!=script or genes.get("beast")!=beast):
				push_error("Wrong skull "+key)
				get_tree().quit(1)
				return
			Stones.settle(st,obj)
			Awards.genes_of(st)
			if st.g<=0 or st.value<=0 or obj.get_child_count()==0:
				push_error("Invalid "+key)
				get_tree().quit(1)
				return
			obj.free()
			seen[key]=true
			count+=1
			if seen.size()==sids.size()*3: break
		print("MINE ",area," ",seen.keys())
	print("Checked ",count,"/",expected)
	get_tree().quit(0 if count==expected else 1)
