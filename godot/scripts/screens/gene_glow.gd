class_name GeneGlow
extends ColorRect
## (23.12, the user: "let the player see that a gene is truly rare — a light, not another colour") the light behind a rare
## gene's badge on the find's card: under the word, over the slate. One a card, the rarest (Reveal). shaders/gene_glow.

const PAD := Vector2(38, 26)
static var look := 1

## chip: the badge (Reveal.chip); big: the rarest of all, its rays longer and turning
static func put(chip: Label, big := false) -> GeneGlow:
	var g := GeneGlow.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gene_glow.gdshader")
	m.set_shader_parameter("look", look)
	m.set_shader_parameter("big", 1.0 if big else 0.0)
	m.set_shader_parameter("seed", float(chip.text.hash() % 97) * 0.13)
	m.set_shader_parameter("shown", 0.0)
	g.material = m
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.show_behind_parent = true
	chip.add_child(g)
	var fit := func() -> void:
		g.position = -PAD
		g.size = chip.size + PAD * 2.0
		m.set_shader_parameter("size", g.size)
		m.set_shader_parameter("half_word", chip.size * 0.5)
		m.set_shader_parameter("bar_y", chip.size.y * 0.5 - 2.5)
	chip.resized.connect(fit)
	fit.call_deferred()
	# it comes with a short flash, then burns quietly
	var tw := g.create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("shown", k), 0.0, 1.0, 0.35)
	tw.parallel().tween_method(func(k: float) -> void: m.set_shader_parameter("flash", sin(k * PI)), 0.0, 1.0, 1.1)
	return g
