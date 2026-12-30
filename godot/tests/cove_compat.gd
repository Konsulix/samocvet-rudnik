extends Node

const Amber := preload("res://scripts/astra/amber.gd")
const Ammonite := preload("res://scripts/astra/ammonite.gd")
const Trilobite := preload("res://scripts/astra/trilobite.gd")
const Reunion := preload("res://scripts/astra/selenite_reunion.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not ("save=cove_compat" in args or "save=cove_archive" in args):
		get_tree().quit(2)
		return
	if "save=cove_archive" in args:
		Awards.backfill()
		Save.persist()
		print("ARCHIVE ", Save.d.coll.size(), " ", Save.d.genes.size())
		get_tree().quit()
		return
	var cached := {astra_g = {"1": {ammolite = "Ammolite · Violet 40%", living_tide = "Living tide · Sea marrow"}}}
	Save._cove_labels(cached)
	assert(cached.astra_g["1"] == {ammolite = "Ammolite", _fire = "violet", living_tide = "Living tide"})
	for mask in 64:
		var d := {genes = [], gfirst = {}}
		for i in 6:
			if mask & (1 << i):
				var tag := "genus:" + String(Awards.EYES_WAS[i])
				d.genes.append(tag)
				d.gfirst[tag] = {id = i+1}
		Awards.port_eyes(d)
		var once := d.duplicate(true)
		Awards.port_eyes(d)
		assert(d == once)
		for i in 6:
			var key := "trilobite:" + String(Awards.EYES[i])
			assert(d.genes.has(key) == bool(mask & (1 << i)))
			if key in d.genes: assert(d.gfirst[key].id == i+1)
	var n := 0
	for tag: String in Awards.tracked():
		var k := tag.get_slice(":",0)
		if k not in ["bug","sprig"]: continue
		var st := {sid = "amber", id = 100001+n, gi = 0, kind = "fossil", traits = []}
		st[k] = tag.get_slice(":",1)
		assert(Save._port_find(st))
		var plan := Amber.recipe(53, Spec.of_stone(st).astra_opts)
		assert(not plan.opaque and Amber.collection_tag(plan.badges) == tag)
		assert(Awards.collects(st,k,plan.badges[k]))
		st.astra_seed = 53
		var root := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
		assert(root.get_meta("grown").has(k))
		Awards.saw_astra(st,root)
		assert(not Awards.saw_astra(st,root))
		assert(tag in Awards.genes_of(st) and Save.d.genes.count(tag) == 1 and int(Save.d.gfirst[tag].id) == st.id)
		root.free()
		await get_tree().process_frame
		n += 1
	assert(n == 37)
	var silk := {sid = "gypsum", id = 142, gi = 0, traits = ["sel_fall"]}
	assert(Save._port_find(silk))
	var crystal := SpecimenBuilder.build(Spec.of_stone(silk))
	assert(crystal.get_meta("astra_genes").has("sel_fall"))
	crystal.free()
	var fires := {}
	var poses := {}
	for sd in range(1,1501):
		var r := Ammonite.roll(sd)
		if r.cover > 0 and not fires.has(r.fire):
			var stone := {sid = "ammonite", id = sd+200000, gi = 0, astra = "ammonite", astra_seed = sd}
			var shell := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(stone)))
			Awards.saw_astra(stone,shell)
			assert("fire:"+String(r.fire) in Awards.genes_of(stone))
			shell.free()
			fires[r.fire] = true
		var tri := Trilobite.plan(sd)
		for label: String in r.genes.values() + tri.labels.values(): assert(not label.contains(" · "))
		var pose: String = Trilobite.LAYOUT[tri.composition]
		if not poses.has(pose):
			var stone := {sid = "trilobite", id = sd+300000, gi = 0, astra = "trilobite", astra_seed = sd}
			var model := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(stone)))
			Awards.saw_astra(stone,model)
			assert("trilobite:"+pose in Awards.genes_of(stone))
			model.free()
			poses[pose] = true
		if poses.size()==6 and fires.size()==4: break
	assert(poses.size()==6 and fires.size()==4)
	for sd in [2146, 11, 72, 32, 99]:
		var split := Reunion.new()
		split.build(sd,1 if sd%2 else -1,0.2,0.1)
		var ranges := {}
		var data := split.plates.rotations
		for j in range(0,data.size(),4):
			var idx := int(data[j+3])
			var z: float = data[j+2]+split.ribbons[idx].x
			var span: Vector2 = ranges.get(idx,Vector2(INF,-INF))
			ranges[idx] = Vector2(minf(span.x,z),maxf(span.y,z))
		for i in range(1,split.ribbons.size()):
			assert(ranges[i-1].y < ranges[i].x)
			assert(split.ribbons[i-1].y < split.ribbons[i].y)
	print("PASS amber 37, eyes 64, layouts 6, fires 4, Silkfall and Reunion")
	get_tree().quit()
