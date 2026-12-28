extends Control
## The name plates of the study: each comes up when its wall is faced, and only the plate opens its place (the user,
## 27.12: the furniture itself is for playing with, CabinetLife).

## id: [the anchor in the house, the plate's middle in the anchor's own axes, the plate's word]
const PLACES := {
	stones = ["place_stones", Vector3(0, 2.13, -.30), "Stones"],
	awards = ["place_fire", Vector3(.23, 2.27, .10), "Awards"],
	jewels = ["place_jewels", Vector3(0, 2.76, -.05), "Jewellery"],
	workshop = ["place_bench", Vector3(-.40, .69, -.42), "Workshop"],
	artifacts = ["place_niche_1", Vector3(.72, 1.02, -.20), "Artifacts"],
}
const REACH := 16.0     # a finger this far off the plate still means it

const SMALL := .8

var camera: Camera3D
var anchors := {}
var plates := {}


func setup(house: Node3D, cam: Camera3D) -> void:
	camera = cam
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for id: String in PLACES:
		anchors[id] = house.get_node(String(PLACES[id][0])) as Node3D
		var word := String(PLACES[id][2])
		var waiting := Awards.waiting() if id == "awards" else 0
		if waiting > 0: word += " · %d" % waiting
		var p := Kit.plaque(word, "", UI.TEXT, UI.display)
		# As on the sky, let a Node2D carry the plate between whole UI points.
		var holder := Node2D.new()
		add_child(holder)
		holder.add_child(p)
		p.reset_size()
		p.pivot_offset = p.size * .5
		p.scale = Vector2.ONE * SMALL
		plates[id] = p
		if waiting > 0:
			# an award to be taken: its plate breathes
			var tw := p.create_tween().set_loops()
			tw.tween_property(p, "self_modulate", Color(1.7, 1.45, 1.05), .9).set_trans(Tween.TRANS_SINE)
			tw.tween_property(p, "self_modulate", Color.WHITE, .9).set_trans(Tween.TRANS_SINE)


## The plates go with the furniture; away from the middle of the screen they fade.
func follow() -> void:
	for id: String in plates:
		var p := plates[id] as Control
		var at := (anchors[id] as Node3D).to_global(PLACES[id][1] as Vector3)
		p.visible = not camera.is_position_behind(at)
		if not p.visible: continue
		var s := camera.unproject_position(at)
		p.modulate.a = 1.0 - smoothstep(.2, .42, absf(s.x / maxf(1.0, size.x) - .5))
		p.visible = p.modulate.a > .01
		(p.get_parent() as Node2D).position = s - p.size * .5


## The plate under the finger, "" - none.
func hit(at: Vector2) -> String:
	for id: String in plates:
		var p := plates[id] as Control
		if visible and p.visible and p.modulate.a > .4 and p.get_global_rect().grow(REACH).has_point(at): return id
	return ""


func press(id: String) -> void:
	var p := plates.get(id) as Control
	if p:
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector2.ONE * SMALL * 1.1, .08)
		tw.tween_property(p, "scale", Vector2.ONE * SMALL, .16)
