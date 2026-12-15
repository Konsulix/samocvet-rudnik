extends Node
## (15.12) The prints for the spring's card (CardSpring, card_spring.gdshader): the generator's own plant films
## (SpecFern._plant) rendered flat from above, once, into pictures — the panel's prints the same plants, the same film,
## the same relief as the leaf on the stone. A pale film (silver) so its relief reads as light and shade; the card
## tints it carbon or green. Transparent round the plant.
##   godot --path godot res://tests/fern_prints.tscn -- [out=res://assets/specimen/fern3d]
## Out: print_<plant>.png (512 × 1024, the plant's length up the picture); the card takes them side by side, each
## 384 × 768, in assets/specimen/fern3d/prints.png (in the order of PLANTS).

const PLANTS := ["fern", "horsetail", "annularia", "lepido", "redwood", "ginkgo"]
const W := 512
const H := 1024

func _ready() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	await get_tree().process_frame
	for i in PLANTS.size():
		await _one(PLANTS[i], 1000 + i * 17, out)
	print("PRINTS done")
	get_tree().quit()

func _one(plant: String, seed_v: int, out: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.6)
	env.ambient_light_energy = 0.5
	we.environment = env
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-1.0, -0.7, 0.0)
	key.light_energy = 1.2
	vp.add_child(key)
	var f := {seed = seed_v, plant = plant, film = 2}
	var made: Dictionary = SpecFern._plant(f, 0.5, 1.0, false)
	var g: Geo = made.g
	var mi := MeshInstance3D.new()
	mi.mesh = g.to_mesh()
	mi.material_override = SpecFern.film_mat(f, false, false, Color(0.3, 0.3, 0.3))
	vp.add_child(mi)
	# the plant's box: the camera straight down on it, its length (z) up the picture
	var bx := g.aabb()
	var c := bx.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(bx.size.z, bx.size.x * float(H) / W) * 1.06
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(c.x, 5.0, c.z))
	cam.near = 0.1
	cam.far = 20.0
	vp.add_child(cam)
	cam.current = true
	for k in 4: await get_tree().process_frame
	var img := vp.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("%s/print_%s.png" % [out, plant]))
	print("PRINT ", plant, " box ", bx.size)
	vp.queue_free()
	await get_tree().process_frame
