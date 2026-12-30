class_name BoardView
extends Control
## The tray: a stone frame round slate tiles (BoardKit), blockers and the stones themselves.
## Knows nothing about rules — it mirrors BoardModel and plays the animations Level asks for.

signal swiped(r1: int, c1: int, r2: int, c2: int)
signal tapped(r: int, c: int)

var R := 9                    # the board's size, the model's (set by layout)
var C := 8

var model: BoardModel
var TS := 46.0
var PAD := 6.0
var nodes := {}               # gem id -> GemNode
var under: Node2D            # mud and rocks: redrawn only when the board changes
var gas_layer: Node2D        # the gas, one shader over all its cells (shaders/gas.gdshader)
var live: Node2D             # gas, geodes, the find: they breathe, pulse and shake, so redrawn every frame while present
var gems: Node2D
var gem_clip: Control   # the stones' clip: from the top of the first row down (_fit_clip)
var over: Node2D             # timber locks sit on top of their stones
var marks: Array = []        # cells the boss is about to hit (LevelBoss)
var minerals
var find_tex: Texture2D       # the sealed specimen, rendered in 3D when available
var find_hit_at := -10.0
var find_done_at := -10.0
var _zone_tex := {}
const ZONE_SCALE := 0.95
var geo_hit_at := {}
var nod_grow := {}            # cell key -> {from, t0}: a nodule growing its next layer
var flower_layer: Node2D      # the Mistress' stone flower: pixel art (art/boss/stone_flower.py), drawn sharp
var flower_at := -10.0        # when it last grew or bloomed: a flash
const NOD_GROW_S := 0.6
## the Kraken's board (Whalebone Cove): the maelstrom's water and his eye lie under the stones, his tentacles, ink and
## the tide over them; all drawn in code. A tentacle is one straight drawing bent along its cells (Bend)
var sea_under: Node2D
var sea_over: Node2D
var ink_layer: Node2D         # the Kraken's ink, one shader over all its cells (shaders/ink.gdshader), like the gas
var tent_at := {}             # tentacle id -> when it reached out (it slides onto the board tip first)
var _arm_tex: Texture2D
var eye_at := -10.0           # when the eye was last hit: it flinches shut
const TENT_IN := 0.55
## the maelstrom: a square hole broken through the board (art/boss/export_kraken.py), its water flowing in a whirlpool
## (shaders/whirl.gdshader) on the boss' 1-pt grid (a PixelLayer); it flows faster for a moment when the ring goes round
## (whirl_kick)
var _whirl: PixelLayer
var _whirl_tex: Texture2D
var _whirl_a := 0.0
var _whirl_kick := -10.0
var _eye_tex := {}            # his drawn eye, open and shut: loaded with the board (a texture first drawn the frame it
                              # loads shows white)
## his eye alive (shaders/kraken_eye.gdshader on its own layer, over the stones): the pupil darts about in jerks -
## now a burst of quick darts, now a roll round the eyeball, now a stare at where the player touched the board -
## grows a little when hit (its shape stays), the lids blink, squint and flinch shut, the whole eye shudders now and then
var eye_layer: Node2D
var _eye_meta := {}
var _look := Vector2.ZERO        # the pupil's offset now, px of the eye picture
var _look_to := Vector2.ZERO
var _look_next := 0.0
var _burst := 0                  # quick darts left in a burst
var _roll_until := -1.0
var _roll_a := 0.0
var _stare_until := -1.0
var _blink_at := 2.0             # the next blink starts then
var _squint_until := -1.0
var _twitch_at := -10.0
var _lid := 0.0
var _slit := Vector2(5.5, 3.5)
var _down := {}
## the gallery's works (BoardMech draws them): carts, kegs and buckets among the stones, the dark over them and its
## lanterns over the dark; the conveyors over the stones (BeltView); what moves them
var belt_view: BeltView
var mech_layer: Node2D
var dark_layer: Node2D
var lamp_layer: Node2D
var cart_bump := {}            # cart index -> when a stone went in
var cart_go_at := {}           # cart index -> when it set off, full
var keg_hit := {}              # cell key -> when a fuse burnt
var bucket_hit := {}           # cell key -> when it tipped
var lit_at := {}               # cell key -> when the dark there was lit
var dark_any := false
var _dark_mask: ImageTexture
## Fire Horizon (its levels and Brontes' board): crucibles and billets (painted pieces, BoardSprites.forge) on their own
## layer, molten metal over its stones (over); his anvil with the thunderbolt on it (pixel pieces,
## art/boss/export_brontes.py; the bolt itself drawn here in code)
var forge_view: ForgeView
var forge_layer: Node2D
var bolt_marks: Array = []    # the columns his thunderbolt will strike next, outlined in violet
var _forge_tex := {}
var anvil_at := -10.0         # when the anvil was struck (a charge knocked off the bolt)
var bolt_flash_at := -10.0    # when the bolt struck
var hammer_over := Vector2(-1, -1)   # his raised hammer's shadow over this point of the grid (r, c), the move before it falls

func _init() -> void:
	clip_contents = true
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	light_mask = 0   # the gallery's lamps light the wall, not the tray
	# the sprites are rendered big and shown small: sample their mipmaps so they stay clean
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	under = _layer(_draw_under)
	gas_layer = _layer(_draw_gas)
	var gm := ShaderMaterial.new()
	gm.shader = preload("res://shaders/gas.gdshader")
	gas_layer.material = gm
	live = _layer(_draw_live)
	flower_layer = _layer(_draw_flower)
	flower_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sea_under = _layer(_draw_sea_under)
	mech_layer = _layer(func(ci: Node2D): if model: BoardMech.draw_mech(self, ci, Time.get_ticks_msec() / 1000.0))
	forge_layer = _layer(_draw_forge)
	forge_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# (20.11) the stones come in from under the frame: they are clipped at the top of the first row, not at the frame's
	# outer edge (they slid in over its top bar). Left, right and bottom as wide as the board
	# (27.11) the clip is the board's own shape (_draw_clip): a column under a hole or a notch gets its new stones
	# from the top of its first cell, not from the top of the whole board (they fell through the notch in view)
	gem_clip = Control.new()
	gem_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	gem_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_clip.draw.connect(_draw_clip)
	add_child(gem_clip)
	gems = Node2D.new()
	gems.light_mask = 0
	gem_clip.add_child(gems)
	_fit_clip()
	resized.connect(_fit_clip)
	belt_view = BeltView.new()
	belt_view.light_mask = 0
	add_child(belt_view)
	# Fire Horizon's crucibles, metal and billets, over the stones (the metal covers them)
	forge_view = ForgeView.new()
	forge_view.light_mask = 0
	add_child(forge_view)
	over = _layer(_draw_over)
	# Timber needs the same explicit shader as gems on iPhone with baked shaders.
	over.material = BoardSprites.plain_material()
	dark_layer = _layer(func(ci: Node2D): if model: BoardMech.draw_dark(self, ci))
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/dark.gdshader")
	dark_layer.material = dm
	lamp_layer = _layer(func(ci: Node2D):
		if model:
			BoardMech.draw_lamps(self, ci, Time.get_ticks_msec() / 1000.0)
			_draw_last(ci))
	ink_layer = _layer(_draw_ink)
	var im := ShaderMaterial.new()
	im.shader = preload("res://shaders/ink.gdshader")
	ink_layer.material = im
	sea_over = _layer(_draw_sea_over)
	sea_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	eye_layer = _layer(func(ci: Node2D): _draw_eye(ci, Time.get_ticks_msec() / 1000.0))
	eye_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var eym := ShaderMaterial.new()
	eym.shader = preload("res://shaders/kraken_eye.gdshader")
	eye_layer.material = eym

func _layer(fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.light_mask = 0
	n.draw.connect(fn.bind(n))
	add_child(n)
	return n

## fit a rows x cols board into `avail` (pixels) and centre it there
func layout(avail: Vector2, rows: int, cols: int) -> void:
	R = rows
	C = cols
	# room round the cells for the frame, its corner caps and their shadow
	var rim := BoardKit.FW * 0.5 + BoardKit.CAP * 0.5 + 0.04
	TS = floorf(minf(minf((avail.x - 4) / (C + rim * 2.0), (avail.y - 4) / (R + rim * 2.0)), 62.0))
	PAD = ceilf(TS * rim)
	custom_minimum_size = Vector2(C * TS + PAD * 2, R * TS + PAD * 2)
	size = custom_minimum_size
	_fit_clip()

func _fit_clip() -> void:
	if gem_clip == null: return
	gem_clip.position = Vector2.ZERO
	gem_clip.size = size
	gems.position = Vector2.ZERO
	gem_clip.queue_redraw()

## the stones' mask: every cell of the board, widened by the frame's room at the board's outer left, right and bottom
## edges, and a little sideways and downward into holes (a landing or popping stone is not cut flat). Never upward
## into a hole or past the top row: that is where new stones come from
func _draw_clip() -> void:
	if model == null:
		gem_clip.draw_rect(Rect2(0, PAD, size.x, maxf(0.0, size.y - PAD)), Color.WHITE)
		return
	var soft := TS * 0.15
	for r in R:
		for c in C:
			if not model.playable(r, c): continue
			# Keep the stone layer (including shadows) behind occupied cells
			# during drop-in, diagonal falls and refills below an obstacle.
			if model.FIND[r][c] or model.GEOC[r][c] >= 0 or cell("ROCK", r, c): continue
			var x0 := PAD + c * TS
			var y0 := PAD + r * TS
			var x1 := x0 + TS
			var y1 := y0 + TS
			x0 -= PAD if c == 0 else (soft if not model.playable(r, c - 1) else 0.0)
			x1 += PAD if c == C - 1 else (soft if not model.playable(r, c + 1) else 0.0)
			y1 += PAD if r == R - 1 else (soft if not model.playable(r + 1, c) else 0.0)
			gem_clip.draw_rect(Rect2(x0, y0, x1 - x0, y1 - y0), Color.WHITE)

func cell_center(r: float, c: float) -> Vector2:
	return Vector2(PAD + (c + 0.5) * TS, PAD + (r + 0.5) * TS)

func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(int(floor((p.y - PAD) / TS)), int(floor((p.x - PAD) / TS)))

# ---------------------------------------------------------------- building

func rebuild(m: BoardModel) -> void:
	model = m
	if not "classic_field" in OS.get_cmdline_user_args():
		if minerals:
			minerals.grid.queue_free()
			minerals.overlays.queue_free()
			minerals.get_parent().queue_free()
		minerals = preload("mineral/tray.gd").new()
		minerals.mount(self)
	if gem_clip: gem_clip.queue_redraw()
	_eye_tex = {}
	# (the eye's layer is redrawn only while there is an eye: a board without one kept the last eye drawn over it -
	# the Kraken's, white-squared, on the apprentice's next board, 7.12)
	if eye_layer: eye_layer.queue_redraw()
	_whirl_tex = null
	if _whirl:
		_whirl.queue_free()
		_whirl = null
	# (the apprentice fights with what he took: his boards' sea is the Kraken's, his anvil Brontes' - "sea_art", "forge_art")
	var own := String(m.boss.B.get("id", "")) if m.boss_on() else ""
	var dir := "res://assets/boss/%s/" % String(m.boss.B.get("sea_art", own)) if m.boss_on() else ""
	var fdir := "res://assets/boss/%s/" % String(m.boss.B.get("forge_art", own)) if m.boss_on() else ""
	if dir != "" and not m.ring.is_empty() and ResourceLoader.exists(dir + "whirl_hi.png"):
		_whirl_tex = load(dir + "whirl_hi.png")
		_whirl = PixelLayer.make(size, _draw_whirl)
		var wm := ShaderMaterial.new()
		wm.shader = preload("res://shaders/whirl.gdshader")
		_whirl.canvas.material = wm
		add_child(_whirl)
		move_child(_whirl, gems.get_index())
	if dir != "" and not m.eye.is_empty() and ResourceLoader.exists(dir + "eye_open.png"):
		_eye_tex = {open = load(dir + "eye_open.png"), shut = load(dir + "eye_shut.png")}
		if ResourceLoader.exists(dir + "eye_blank.png"):
			_eye_tex.blank = load(dir + "eye_blank.png")
			_eye_meta = JSON.parse_string(FileAccess.get_file_as_string(dir + "eye.json"))
			var em := eye_layer.material as ShaderMaterial
			em.set_shader_parameter("ball", load(dir + "eye_ball.png"))
			em.set_shader_parameter("size", Vector2(_eye_meta.size[0], _eye_meta.size[1]))
			em.set_shader_parameter("ball_c", Vector2(_eye_meta.ball[0], _eye_meta.ball[1]))
			em.set_shader_parameter("ball_h", Vector2(_eye_meta.ball[2], _eye_meta.ball[3]))
			em.set_shader_parameter("tilt", deg_to_rad(float(_eye_meta.get("tilt", 17.0))))
	cart_bump = {}
	cart_go_at = {}
	keg_hit = {}
	bucket_hit = {}
	lit_at = {}
	BoardMech.dark_mask(self, 0.0)
	belt_view.setup(self)
	forge_view.setup(self)
	_has_mech = not m.carts.is_empty()
	for r in m.R:
		for c in m.C:
			if m.playable(r, c) and (m.KEG[r][c] or m.BUCKET[r][c] or m.LAMP[r][c]): _has_mech = true
	_forge_tex = {}
	if fdir != "" and ResourceLoader.exists(fdir + "anvil.png"): _forge_tex.anvil = load(fdir + "anvil.png")
	bolt_marks = []
	for n in gems.get_children(): n.queue_free()
	nodes.clear()
	for r in R:
		for c in C:
			var g: BoardModel.Gem = m.G[r][c]
			if g: _spawn_node(g, r, c)
	_inked = {}
	_ink_gems(0.0, true)
	refresh()

func _spawn_node(g: BoardModel.Gem, r: int, c: int) -> GemNode:
	var n := GemNode.new()
	n.mineral = minerals != null
	n.setup(g, TS)
	n.position = cell_center(r, c)
	gems.add_child(n)
	nodes[g.id] = n
	return n

func refresh() -> void:
	_find_last()
	queue_redraw()
	mech_layer.queue_redraw()
	ink_layer.queue_redraw()
	dark_layer.queue_redraw()
	lamp_layer.queue_redraw()
	redraw_under()
	flower_layer.queue_redraw()
	over.queue_redraw()

## stones fall into the board from above at the start
func drop_in() -> void:
	var tw := create_tween().set_parallel(true)
	for r in R:
		for c in C:
			var g: BoardModel.Gem = model.G[r][c]
			if g == null: continue
			var n: GemNode = nodes[g.id]
			var target := n.position
			n.position.y -= (R + 1 + randf() * 2) * TS
			tw.tween_property(n, "position", target, 0.45 + r * 0.02).set_delay(c * 0.025 + randf() * 0.04).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await tw.finished

## after the model's gravity step: move every stone to its cell, spawning new ones above the tray
func animate_collapse(spawned: Array) -> void:
	if minerals:
		await minerals.collapse(spawned)
		return
	var spawned_ids := {}
	for g in spawned:
		spawned_ids[g.id] = g
	var tw := create_tween().set_parallel(true)
	var any := false
	for r in R:
		for c in C:
			var g: BoardModel.Gem = model.G[r][c]
			if g == null: continue
			var n: GemNode = nodes.get(g.id)
			if n == null:
				n = _spawn_node(g, r, c)
				n.position = cell_center(g.spawn_y, c)
			var target := cell_center(r, c)
			if n.position.distance_to(target) > 0.5:
				var d := n.position.distance_to(target) / TS
				var dur := 0.12 + sqrt(d) * 0.11
				tw.tween_property(n, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				# a stone that fell a cell or more lands with a little squash
				if d >= 0.9: get_tree().create_timer(dur).timeout.connect(_land.bind(n, minf(1.0, d / 4.0)))
				any = true
	if any:
		await tw.finished
	else:
		tw.kill()

func _land(n: GemNode, k: float) -> void:
	if not is_instance_valid(n) or n.is_queued_for_deletion(): return
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2(1.0 + 0.1 * k, 1.0 - 0.13 * k), 0.06).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector2(1.0 - 0.03 * k, 1.0 + 0.04 * k), 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(n, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_SINE)

func animate_swap(a_id: int, b_id: int, back := false) -> void:
	var na: GemNode = nodes.get(a_id)
	var nb: GemNode = nodes.get(b_id)
	if na == null or nb == null: return
	if minerals:
		if not back and na.sp != "" and nb.sp != "": return
		await minerals.exchange(na,nb,back)
		return
	var pa := na.position
	var pb := nb.position
	# the stone moved lifts a little over the other as they pass
	na.z_index = 1
	var tw := create_tween().set_parallel(true)
	tw.tween_property(na, "position", pb, 0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_property(nb, "position", pa, 0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float): na.scale = Vector2.ONE * (1.0 + 0.16 * sin(k * PI)), 0.0, 1.0, 0.15)
	tw.tween_method(func(k: float): nb.scale = Vector2.ONE * (1.0 - 0.08 * sin(k * PI)), 0.0, 1.0, 0.15)
	await tw.finished
	if back:
		# no match: they knock against each other and go back, shaking it off
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(na, "position", pa, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_property(nb, "position", pb, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw2.finished
		var tw3 := create_tween()
		var side := (pb - pa).normalized().orthogonal() * TS * 0.05
		for k in 3:
			tw3.tween_property(na, "position", pa + side * (1 if k % 2 == 0 else -1), 0.035)
		tw3.tween_property(na, "position", pa, 0.035)
		await tw3.finished
	na.z_index = 0

## a stone dies: slides into the new special it helps make, or pops
func pop_gem(id: int, merge_to: Vector2i) -> void:
	var n: GemNode = nodes.get(id)
	if n == null: return
	nodes.erase(id)
	if minerals and merge_to.x >= 0:
		minerals.merge_into(n, cell_center(merge_to.x, merge_to.y))
		return
	if minerals and n.t >= 0 and n.sp == "" and n.item == "":
		var at := cell_at(n.position)
		minerals.fracture(n, clampi(at.x * C + at.y, 0, R*C-1))
		n.create_tween().tween_callback(n.queue_free).set_delay(0.10)
		return
	var tw := create_tween()
	if merge_to.x >= 0:
		tw.set_parallel(true)
		tw.tween_property(n, "position", cell_center(merge_to.x, merge_to.y), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "scale", Vector2(0.6, 0.6), 0.16)
		tw.tween_property(n, "modulate:a", 0.0, 0.16)
	else:
		# it flares bright as it swells, then shrinks away
		tw.set_parallel(true)
		tw.tween_property(n, "scale", Vector2(1.24, 1.24), 0.07).set_trans(Tween.TRANS_SINE)
		tw.tween_property(n, "modulate", Color(1.9, 1.9, 1.9, 1.0), 0.07)
		tw.chain().tween_property(n, "scale", Vector2(0.0, 0.0), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.finished.connect(n.queue_free)

func grow_special(g: BoardModel.Gem, r: int, c: int) -> void:
	var n := _spawn_node(g, r, c)
	n.scale = Vector2(0.2, 0.2)
	create_tween().tween_property(n, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func convert_gem(id: int, sp: String) -> void:
	var n: GemNode = nodes.get(id)
	if n == null: return
	n.become(sp)
	n.scale = Vector2(0.4, 0.4)
	create_tween().tween_property(n, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func remove_node(id: int) -> void:
	var n: GemNode = nodes.get(id)
	if n:
		nodes.erase(id)
		n.queue_free()

## once a turn has settled: the stones on screen are exactly the model's, each in its own cell. A stone dropped from
## the model without its node, or a node left behind by an effect, otherwise stays drawn: two stones in one cell.
## `expected`: nodes the caller knows are gone from the model (gas took the stone) - not worth a warning
func sync(expected := false) -> void:
	var alive := {}
	for r in R:
		for c in C:
			var g: BoardModel.Gem = model.G[r][c]
			if g == null: continue
			alive[g.id] = true
			var n: GemNode = nodes.get(g.id)
			if n == null:
				push_warning("board sync: no node for stone %d at %d,%d" % [g.id, r, c])
				_spawn_node(g, r, c)
			else: n.position = cell_center(r, c)
	for id in nodes.keys():
		if not alive.has(id):
			if not expected: push_warning("board sync: stray node %d (colour %d) at %s" % [id, (nodes[id] as GemNode).t, cell_at((nodes[id] as GemNode).position)])
			remove_node(id)
	# nodes no longer on the books (a pop whose fade never ended): every pop has long finished by the turn's end
	var kept := {}
	for n in nodes.values(): kept[n] = true
	for ch in gems.get_children():
		if ch is GemNode and not kept.has(ch) and not ch.is_queued_for_deletion():
			push_warning("board sync: orphan node %d (colour %d) at %s" % [(ch as GemNode).id, (ch as GemNode).t, cell_at((ch as GemNode).position)])
			ch.queue_free()

## the stones go to their shuffled places; `swirl` (the gold pan): each one is tossed up and carried round the
## board's middle on its way, a little turned, landing with a small bounce, not all at once
func animate_shuffle(swirl := false) -> void:
	var tw := create_tween().set_parallel(true)
	var mid := cell_center((R - 1) / 2.0, (C - 1) / 2.0)
	var dur := 0.0
	for r in R:
		for c in C:
			var g: BoardModel.Gem = model.G[r][c]
			if not g or not nodes.has(g.id): continue
			var n: Node2D = nodes[g.id]
			var to := cell_center(r, c)
			if not swirl:
				tw.tween_property(n, "position", to, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				dur = 0.42
				continue
			var from := n.position
			var turn := randf_range(0.3, 0.5)
			var delay := randf() * 0.12 + from.distance_to(mid) / (TS * 40.0)
			var spin := randf_range(-0.4, 0.4)
			var path := func(t: float):
				var e := t * t * (3.0 - 2.0 * t)
				var p := from.lerp(to, e)
				# carried round the middle: most turn mid-way, none at the ends
				p = mid + (p - mid).rotated(sin(PI * e) * turn)
				n.position = p + Vector2(0, -sin(PI * e) * TS * 0.25)
				n.rotation = sin(PI * e) * spin
				n.scale = Vector2.ONE * (1.0 + sin(PI * e) * 0.18)
			tw.tween_method(path, 0.0, 1.0, 0.62).set_delay(delay)
			dur = maxf(dur, delay + 0.62)
	if dur == 0.0:
		tw.kill()
		return
	await tw.finished

func hint(mv: Array) -> void:
	for k in [0, 2]:
		var g: BoardModel.Gem = model.G[mv[k]][mv[k + 1]]
		if g and nodes.has(g.id):
			var n: GemNode = nodes[g.id]
			var tw := create_tween().set_loops(2)
			tw.tween_property(n, "scale", Vector2(1.14, 1.14), 0.25).set_trans(Tween.TRANS_SINE)
			tw.tween_property(n, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)

# ---------------------------------------------------------------- drawing

## the tray: the mine's stone kit (BoardKit) laid out to the board's shape
func _draw() -> void:
	if model == null: return
	BoardKit.for_area(Save.area()).draw(self, Vector2(PAD, PAD), TS, R, C, model.playable)

## the layers under the stones changed (a rock cracked, mud cleared, a geode or the find was hit)
## the player picked other looks: repaint every stone and the layers, keeping the board as it is
func restyle() -> void:
	for n: GemNode in nodes.values(): n.restyle()
	queue_redraw()
	redraw_under()
	over.queue_redraw()

## (15.11) what a blast changed, shown as it was until its own hit lands: the model settles a whole blast at once
## (run_blast), the show plays its hits over time — a layer redrawn for the first hit drew every later cell already
## broken (sand gone, granite cracked before the drill got there). Level holds the changed cells (hold) and lets each
## go at its hit (release); the layers read the cells through cell()
const HELD := ["ROCK", "MUD", "GAS", "LOCK", "INK", "NOD", "POT", "TUBE"]
var held := {}    # grid -> {cell index: the value shown}

func cell(grid: String, r: int, c: int) -> int:
	if not held.is_empty():
		var h: Dictionary = held.get(grid, {})
		var k := r * model.C + c
		if h.has(k): return int(h[k])
	return int((model.get(grid) as Array)[r][c])

## the grids as they are now (before a blast)
func snap() -> Dictionary:
	var out := {}
	for gname: String in HELD: out[gname] = (model.get(gname) as Array).duplicate(true)
	return out

## every cell the blast changed keeps its old look till release()
func hold(before: Dictionary, more := false) -> void:
	if not more: held = {}
	for gname: String in HELD:
		var now: Array = model.get(gname)
		var was: Array = before[gname]
		var h := {}
		for r in model.R:
			for c in model.C:
				if (now[r] as Array)[c] != (was[r] as Array)[c]: h[r * model.C + c] = (was[r] as Array)[c]
		if h.is_empty(): continue
		# (more: a second blast in the same step — what the first still holds stays held as it was)
		if held.has(gname):
			var old: Dictionary = held[gname]
			for k in h:
				if not old.has(k): old[k] = h[k]
		else: held[gname] = h

func release(r: int, c: int) -> void:
	if held.is_empty(): return
	var k := r * model.C + c
	for gname: String in held.keys():
		(held[gname] as Dictionary).erase(k)

func release_all() -> void:
	held = {}

func redraw_under() -> void:
	if gem_clip: gem_clip.queue_redraw()
	under.queue_redraw()
	gas_layer.queue_redraw()
	live.queue_redraw()
	forge_layer.queue_redraw()

func _draw_under(ci: Node2D) -> void:
	if model == null: return
	var kit := BoardKit.for_area(Save.area())
	for r in R:
		for c in C:
			if not model.playable(r, c): continue
			var p := Vector2(PAD + c * TS, PAD + r * TS)
			ci.draw_set_transform(p, 0, Vector2.ONE)
			var cc := Vector2(TS, TS) * 0.5
			if BoardSprites.gem_style != "":
				if cell("MUD", r, c):
					if kit.light(): _clay(ci, cc, r, c)
					else: BoardSprites.draw(ci, BoardSprites.blocker("mud"), cc, TS)
				if cell("ROCK", r, c):
					var bt := BoardSprites.blocker(_rock_look(r, c))
					# on the light tray a block casts its own silhouette down-right, so light rock still stands off the tiles
					if kit.light(): BoardSprites.draw(ci, bt, cc + Vector2(TS * 0.035, TS * 0.06), TS, Color(0.05, 0.05, 0.07, 0.5))
					BoardSprites.draw(ci, bt, cc, TS)
				continue
			if cell("MUD", r, c): BoardSprites.draw(ci, BoardSprites.tex("mud"), cc, TS)
			if cell("ROCK", r, c): BoardSprites.draw(ci, BoardSprites.tex(ROCKS[mini(2, cell("ROCK", r, c))]), cc, TS)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

const ROCKS := ["rock0", "rock1", "rock2"]

## mud on the new tray: the cell's tile is a tray of wet mud (art/board_look/gen_tiles.sh), edge to edge, so the patch
## shows round the stone standing on it
func _clay(ci: CanvasItem, cc: Vector2, r: int, c: int) -> void:
	var t := clay_tile((r * 7 + c * 5) % 3)
	var tw := TS * (1.0 + BoardKit.MARGIN * 2.0)
	ci.draw_texture_rect(t, Rect2(cc - Vector2(tw, tw) * 0.5, Vector2(tw, tw)), false)

static var _clay_tex: Array[Texture2D] = []
static func clay_tile(i: int) -> Texture2D:
	if _clay_tex.is_empty():
		for k in 3: _clay_tex.append(load("res://assets/board/kit/clay/tile%d.png" % k))
	return _clay_tex[i]

static var _white: Texture2D

## every gas cell as a quad a little larger than the cell, its colour telling the shader which neighbours are gas
## too, so neighbouring pockets join into tunnels (only with the new gem sets; the old ones keep their sprite)
func _draw_gas(ci: Node2D) -> void:
	if model == null or BoardSprites.gem_style == "": return
	if _white == null:
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	var over := 1.3
	(ci.material as ShaderMaterial).set_shader_parameter("cell_px", TS)
	(ci.material as ShaderMaterial).set_shader_parameter("overhang", over)
	var gas := func(r: int, c: int) -> bool: return model.playable(r, c) and cell("GAS", r, c) > 0
	for r in R:
		for c in C:
			if not gas.call(r, c): continue
			var m := (1 if gas.call(r, c - 1) else 0) + (2 if gas.call(r, c + 1) else 0) + (4 if gas.call(r - 1, c) else 0) + (8 if gas.call(r + 1, c) else 0)
			var ctr := cell_center(r, c)
			var half := TS * 0.5 * over
			ci.draw_texture_rect(_white, Rect2(ctr - Vector2(half, half), Vector2(half, half) * 2.0), false, Color(m / 15.0, 0, 0, 1))

## granite (two hits), granite split by the first hit, or sandstone (one hit)
func _rock_look(r: int, c: int) -> String:
	if model.ROCK_MAX[r][c] >= 2:
		return BoardSprites.granite() + ("" if cell("ROCK", r, c) >= 2 else "_cracked")
	return BoardSprites.sand()

func _draw_live(ci: Node2D) -> void:
	if model == null: return
	var now := Time.get_ticks_msec() / 1000.0
	for r in R:
		for c in C:
			if not model.playable(r, c): continue
			var p := Vector2(PAD + c * TS, PAD + r * TS)
			if cell("GAS", r, c) and BoardSprites.gem_style == "":
				var w := 1.0 + sin(now * 2.5 + r + c) * 0.04
				ci.draw_set_transform(p + Vector2(TS, TS) * 0.5 * (1.0 - w), 0, Vector2(w, w))
				BoardSprites.draw(ci, BoardSprites.tex("gas"), Vector2(TS, TS) * 0.5, TS)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for r in R:
		for c in C:
			if model.playable(r, c) and cell("NOD", r, c): _draw_nodule(ci, r, c, now)
	if BoardSprites.zone_style != "classic":
		for gi in model.geos.size():
			var geo: Dictionary = model.geos[gi]
			_draw_zone(ci, "geode", geo, now - geo_hit_at.get(gi, -10.0), now)
		if not model.find.is_empty():
			var since_done := now - find_done_at
			if not model.find.done or since_done < 0.6:
				_draw_zone(ci, "find", model.find, now - find_hit_at, now)
		return
	for gi in model.geos.size():
		var geo: Dictionary = model.geos[gi]
		if not geo.get("done", false): _draw_geode(ci, geo, gi, now)
	if not model.find.is_empty() and not model.find.done:
		_draw_find(ci, now)

## a big block in the rendered look (zone_kit.py): its stage by the hits taken; an opened geode stays as an empty
## shell, a find just taken out shows its emptied nest a moment, fading
func _draw_zone(ci: Node2D, kind: String, b: Dictionary, since_hit: float, now: float) -> void:
	var w: int = b.get("w", 2)
	var h: int = b.get("h", 2)
	var stage := "open" if b.get("done", false) else str(clampi(int(floor(float(b.hp_max - b.hp) / float(b.hp_max) * 8.0)), 0, 7))
	var path := "res://assets/board/zones/%s/%s_%dx%d_%s.png" % [BoardSprites.zone_style, BoardSprites.zone_pic(kind), w, h, stage]
	if not _zone_tex.has(path): _zone_tex[path] = load(path)
	var shake := sin(since_hit * 55.0) * TS * 0.06 if since_hit < 0.22 else 0.0
	var a := 1.0
	if kind == "find" and b.get("done", false): a = clampf(1.0 - (now - find_done_at) / 0.6, 0.0, 1.0)
	# a little smaller than its cells, so the board's grid shows round it, as round the gems
	var size := Vector2(w + 0.24, h + 0.24) * TS * ZONE_SCALE
	var ctr := Vector2(PAD + (b.c + w * 0.5) * TS + shake, PAD + (b.r + h * 0.5) * TS)
	ci.draw_texture_rect(_zone_tex[path], Rect2(ctr - size * 0.5, size), false, Color(1, 1, 1, a))

## a malachite nodule, its stage as drawn; while it grows a layer, the new bubbles blow up behind the old ones and the
## crevices between them fill in (a full one overgrowing goes back to its core at once)
func _draw_nodule(ci: Node2D, r: int, c: int, now: float) -> void:
	var v := BoardSprites.malachite_look(r, c)
	var st: int = cell("NOD", r, c)
	var ctr := cell_center(r, c)
	var g: Dictionary = nod_grow.get(r * C + c, {})
	var t := clampf((now - float(g.t0)) / NOD_GROW_S, 0.0, 1.0) if not g.is_empty() else 1.0
	var from: int = int(g.get("from", st))
	if t >= 1.0 or from >= st:
		BoardSprites.draw(ci, BoardSprites.malachite("nodule_%d_s%d" % [v, st]), ctr, TS)
		return
	var info := BoardSprites.malachite_info("nodule")
	var cen: Array = info.centre[str(v)]
	var shift: Array = info.shift[str(v)]
	var upto := [0, int(info.stages[0]), int(info.stages[1]), cen.size()]
	var w := TS * BoardSprites.SPAN
	var px := float(BoardSprites.malachite("nodule_%d_s1" % v).get_width())
	ci.draw_texture_rect(BoardSprites.malachite("nodule_%d_fill_s%d" % [v, st]), Rect2(ctr - Vector2(w, w) * 0.5, Vector2(w, w)), false, Color(1, 1, 1, t))
	for j in range(upto[st] - 1, upto[from] - 1, -1):
		var k := clampf(t * 1.6 - (j - upto[from]) * 0.15, 0.0, 1.0)
		var s := (k * 1.18 / 0.75 if k < 0.75 else 1.18 - 0.18 * (k - 0.75) / 0.25) if k > 0.0 else 0.0
		if s <= 0.0: continue
		var piv := ctr + Vector2(float(cen[j][0]), float(cen[j][1])) * TS + Vector2(float(shift[0]), float(shift[1])) / px * w
		var r0 := Rect2(ctr - Vector2(w, w) * 0.5, Vector2(w, w))
		ci.draw_texture_rect(BoardSprites.malachite("nodule_%d_%d" % [v, j]), Rect2(piv + (r0.position - piv) * s, r0.size * s), false)
	if from > 0: BoardSprites.draw(ci, BoardSprites.malachite("nodule_%d_s%d" % [v, from]), ctr, TS)

## the stone flower on its 2x2 (BoardModel.flower_turn): the petals still on, one by one (they unfold from the middle as a
## ring opens), the core under them, the moves left on it in its middle, and round it the cells a match takes a petal
## from. The outer ring is the last chance: it burns redder as its last move comes. Its sprite is drawn at the pixel
## frame's scale (1 pt = cell / 42)
const FLOWER_K: Array[float] = [1.35, 1.6, 1.0]    # the bud and the inner ring drawn bigger: on a 2x2 they were lost
var flower_count := true      # the number on it (not in the hardest fight: LevelBoss.tier_of)
func _draw_flower(ci: Node2D) -> void:
	if model == null or model.flower.is_empty(): return
	var F: Dictionary = model.flower
	var st := int(F.st)
	var ctr := Vector2(PAD + (float(F.c) + 1.0) * TS, PAD + (float(F.r) + 1.0) * TS)
	var now := Time.get_ticks_msec() / 1000.0
	var since := now - flower_at
	var hot := 1.0 - clampf(since / 0.5, 0.0, 1.0)
	var last := int(F.left) <= 1
	var pulse := 0.5 + 0.5 * sin(now * (7.0 if last else 3.5))
	if st > 0:
		var glow := Color(1.0, 0.45, 0.25) if last and st == 2 else Color(0.4, 1.0, 0.6)
		GemArt.radial_disc(ci, ctr, TS * 1.3, Color(glow, 0.2 + 0.2 * pulse), Color(glow, 0.1), Color(glow, 0))
		# the cells beside it: from here a match takes a petal
		for d: Vector2i in [Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, 2), Vector2i(1, 2)]:
			var p := Vector2i(int(F.r) + d.x, int(F.c) + d.y)
			if not model.playable(p.x, p.y): continue
			var side := Vector2(-signf(d.y - 0.5) if d.y in [-1, 2] else 0.0, -signf(d.x - 0.5) if d.x in [-1, 2] else 0.0)
			var mid := cell_center(p.x, p.y) + side * TS * 0.44
			var along := Vector2(side.y, side.x) * TS * 0.3
			ci.draw_line(mid - along, mid + along, Color(glow, 0.45 + 0.4 * pulse), maxf(2.0, TS * 0.06), true)
	if hot > 0.0:
		GemArt.radial_disc(ci, ctr, TS * 1.4, Color(0.6, 1.0, 0.7, 0.5 * hot), Color(0.4, 1.0, 0.6, 0.2 * hot), Color(0.4, 1.0, 0.6, 0))
	var k: float = TS / 42.0 * FLOWER_K[st]
	var i := 0
	for nm: String in F.petals:
		var u := clampf((since - 0.03 * i) / 0.4, 0.0, 1.0)
		u = 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
		var pt: Texture2D = BoardSprites.flower("flower_" + nm)
		var ps := Vector2(pt.get_size()) * k * clampf(u, 0.0, 1.1)
		# (a petal's picture is as large as the whole flower, the petal in its own place on it)
		ci.draw_texture_rect(pt, Rect2((ctr - ps * 0.5).round(), ps.round()), false)
		i += 1
	# the core: buds; under the outer ring the whole inner flower
	var tex: Texture2D = BoardSprites.flower("flower_s2" if st == 2 else "flower_s1")
	var swell := 1.0 + (0.06 * sin(now * 5.0) if st == 0 and last else 0.0)
	var sz := Vector2(tex.get_size()) * k * swell
	ci.draw_texture_rect(tex, Rect2((ctr - sz * 0.5).round(), sz.round()), false)
	if st > 0 and flower_count:
		var n := str(int(F.left))
		var fs := roundi(TS * 0.62)
		var w := UI.figure.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := ctr + Vector2(-w * 0.5, fs * 0.36)
		ci.draw_string_outline(UI.figure, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(4, roundi(TS * 0.16)), Color(0.02, 0.08, 0.05, 0.9))
		ci.draw_string(UI.figure, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ff7a5a") if last else Kit.CREAM)

## the nodules that just grew: [{r, c, from, stage}] from BoardModel.nodule_grow
func grow_nodules(list: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for e: Dictionary in list:
		nod_grow[int(e.r) * C + int(e.c)] = {from = int(e.from), t0 = now}
	live.queue_redraw()

func _draw_over(ci: Node2D) -> void:
	if model == null: return
	for r in R:
		for c in C:
			if model.playable(r, c) and cell("LOCK", r, c) == 2 and model.kelp_on() and ResourceLoader.exists("res://assets/board/kelp/kelp_0.png"):
				# the plesiosaur hunt: the same grip drawn as kelp (art/plesio_kelp)
				var kk := 1.0
				if kelp_in.has(r * C + c): kk = clampf((Time.get_ticks_msec() / 1000.0 - float(kelp_in[r * C + c])) / 0.55, 0.0, 1.0)
				if kk <= 0.0: continue
				# lashing round the stone: grows from nothing past its size and back, turning as it ties
				var sc := 1.0 + 2.70158 * pow(kk - 1.0, 3.0) + 1.70158 * pow(kk - 1.0, 2.0)
				var w := TS * BoardSprites.SPAN * sc
				ci.draw_set_transform(cell_center(r, c), (1.0 - kk) * 2.4 * (1.0 if (r + c) % 2 == 0 else -1.0), Vector2.ONE)
				ci.draw_texture_rect(BoardSprites.kelp((r * 5 + c * 3) % 4), Rect2(-Vector2(w, w) * 0.5, Vector2(w, w)), false, Color(1, 1, 1, minf(1.0, kk * 2.0)))
				ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			elif model.playable(r, c) and cell("LOCK", r, c) == 2:
				BoardSprites.draw(ci, BoardSprites.malachite("crust_%d" % BoardSprites.malachite_look(r, c)), cell_center(r, c), TS)
			elif model.playable(r, c) and cell("LOCK", r, c) == 1:
				BoardSprites.draw(ci, BoardSprites.tex("lock"), cell_center(r, c), TS)
			elif model.playable(r, c) and (cell("LOCK", r, c) == 4 or cell("LOCK", r, c) == 5):
				if BoardSprites.gem_style != "":
					# the ice block rendered in Blender (prototype/tools/blender/ice_kit.py): see-through, the stone under it shows
					BoardSprites.draw(ci, BoardSprites.blocker("ice" if cell("LOCK", r, c) == 4 else "ice_cracked"), cell_center(r, c), TS)
				else:
					ice(ci, cell_center(r, c), TS, cell("LOCK", r, c) == 4, r * 31 + c)
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if hammer_over.x >= 0.0:
		# the shadow of his hammer hanging over the cells: a dark blot that swells and shrinks as he weighs the blow
		var hc := cell_center(hammer_over.x, hammer_over.y)
		var sw := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.0)
		var rad := TS * (1.15 + 0.12 * sw)
		ci.draw_set_transform(hc, 0, Vector2(1.0, 0.72))
		GemArt.radial_disc(ci, Vector2.ZERO, rad, Color(0, 0, 0, 0.42 + 0.1 * sw), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0))
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for p: Vector2i in bolt_marks:
		var at := cell_center(p.x, p.y) - Vector2(TS, TS) * 0.46
		ci.draw_rect(Rect2(at, Vector2(TS, TS) * 0.92), Color(0.7, 0.4, 1.0, 0.2))
		ci.draw_rect(Rect2(at, Vector2(TS, TS) * 0.92), Color(0.85, 0.6, 1.0, 0.95), false, maxf(2.0, TS * 0.05))
	for p: Vector2i in marks:
		var at := cell_center(p.x, p.y) - Vector2(TS, TS) * 0.46
		ci.draw_rect(Rect2(at, Vector2(TS, TS) * 0.92), Color(1.0, 0.25, 0.15, 0.22))
		ci.draw_rect(Rect2(at, Vector2(TS, TS) * 0.92), Color(1.0, 0.35, 0.2, 0.95), false, maxf(2.0, TS * 0.06))

## Proval's ice over a frozen stone (BoardModel LOCK 4 thick, 5 cracked), drawn here: a block of clear blue-white ice
## with chamfered edges, the light from the upper left on its top facet and rim, frost in its corners; once hit, cracks
## run through it from a white star
static func ice(ci: CanvasItem, ctr: Vector2, ts: float, thick: bool, seed_v: int) -> void:
	var h := ts * 0.48
	var ch := ts * 0.13
	var poly := PackedVector2Array([ctr + Vector2(-h + ch, -h), ctr + Vector2(h - ch, -h), ctr + Vector2(h, -h + ch),
		ctr + Vector2(h, h - ch), ctr + Vector2(h - ch, h), ctr + Vector2(-h + ch, h), ctr + Vector2(-h, h - ch), ctr + Vector2(-h, -h + ch)])
	ci.draw_colored_polygon(poly, Color(0.62, 0.82, 1.0, 0.46 if thick else 0.3))
	# the lit top-left facet and the shaded lower right
	ci.draw_colored_polygon(PackedVector2Array([poly[0], poly[1], ctr + Vector2(h * 0.35, -h * 0.55), ctr + Vector2(-h * 0.55, h * 0.35), poly[6], poly[7]]),
		Color(0.92, 0.97, 1.0, 0.26 if thick else 0.16))
	ci.draw_colored_polygon(PackedVector2Array([poly[3], poly[4], poly[5], ctr + Vector2(-h * 0.2, h * 0.62), ctr + Vector2(h * 0.62, -h * 0.2), poly[2]]),
		Color(0.18, 0.36, 0.62, 0.22))
	poly.append(poly[0])
	ci.draw_polyline(poly, Color(0.06, 0.12, 0.22, 0.75), maxf(2.0, ts * 0.06), true)
	ci.draw_polyline(poly, Color(0.85, 0.95, 1.0, 0.9 if thick else 0.6), maxf(1.0, ts * 0.025), true)
	# a glint
	ci.draw_line(ctr + Vector2(-h * 0.62, -h * 0.25), ctr + Vector2(-h * 0.25, -h * 0.62), Color(1, 1, 1, 0.85), maxf(1.5, ts * 0.05))
	ci.draw_line(ctr + Vector2(-h * 0.5, 0.0), ctr + Vector2(0.0, -h * 0.5), Color(1, 1, 1, 0.45), maxf(1.0, ts * 0.025))
	# frost in the corners
	for k in 4:
		var d := Vector2(-1 if k % 2 == 0 else 1, -1 if k < 2 else 1)
		var cn := ctr + d * h * 0.78
		for j in 3:
			var a := d.angle() + PI + (j - 1) * 0.55
			ci.draw_line(cn, cn + Vector2.from_angle(a) * ts * 0.1, Color(0.95, 0.98, 1.0, 0.7), maxf(1.0, ts * 0.02))
	if not thick:
		var k := ts / 100.0
		for line: PackedVector2Array in crack_paths(seed_v, 4):
			var pts := PackedVector2Array()
			for p in line: pts.append(ctr + (p - Vector2(50, 50)) * k * 0.95)
			ci.draw_polyline(pts, Color(0.1, 0.2, 0.35, 0.6), maxf(1.6, ts * 0.04))
			ci.draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.9), maxf(1.0, ts * 0.018))

static func crack_paths(seed_v: int, count: int) -> Array:
	var rand := Rng32.new(seed_v)
	var out := []
	for k in count:
		var p := Vector2(50 + (rand.next() - 0.5) * 10, 50 + (rand.next() - 0.5) * 10)
		var a0 := rand.next() * TAU
		var line := PackedVector2Array([p])
		for s in 5:
			var a := a0 + (rand.next() - 0.5) * 1.1
			p += Vector2(cos(a), sin(a)) * (5 + rand.next() * 6)
			line.append(p)
		out.append(line)
	return out

func _draw_geode(ci: Node2D, geo: Dictionary, gi: int, now: float) -> void:
	var shake := 0.0
	var since: float = now - geo_hit_at.get(gi, -10.0)
	if since < 0.22: shake = sin(since * 55.0) * 3.0
	var ctr := Vector2(PAD + (geo.c + 1) * TS + shake, PAD + (geo.r + 1) * TS)
	GemArt.radial_disc(ci, ctr, TS * 1.1, Color(0.78, 0.59, 1, 0.15 + (4 - geo.hp) * 0.08), Color(0.78, 0.59, 1, 0.08), Color(0.78, 0.59, 1, 0))
	BoardSprites.draw(ci, BoardSprites.tex("geode"), ctr, TS * 2.0)
	if geo.hp < 4:
		for line in crack_paths(geo.r * 31 + geo.c, (4 - geo.hp) * 2):
			var pts := PackedVector2Array()
			for q in line: pts.append(ctr - Vector2(TS, TS) * 0.84 + q * TS * 1.68 / 100.0)
			ci.draw_polyline(pts, Color(1, 0.9, 0.66, 0.9), 2.2, true)

func _draw_find(ci: Node2D, now: float) -> void:
	var F: Dictionary = model.find
	var shake := 0.0
	if now - find_hit_at < 0.22: shake = sin((now - find_hit_at) * 55.0) * 3.0
	var p := Vector2(PAD + F.c * TS + shake, PAD + F.r * TS)
	var k: float = float(F.hp) / F.hp_max
	var col := Data.rarity_color(F.stone.tier)
	var box := GemArt.rrect(p + Vector2(2, 2), Vector2(TS * 2 - 4, TS * 2 - 4), TS * 0.3)
	# a dark slate niche with a gold rim, like the goals panel
	ci.draw_colored_polygon(box, Color("#202326"))
	ci.draw_polyline(GemArt.closed(box), Color("#c9a35a"), 2.0, true)
	var pulse := 0.25 + 0.15 * sin(now * 2.0)
	GemArt.radial_disc(ci, p + Vector2(TS, TS), TS * 1.05, Color(col, pulse * (1.2 - k)), Color(col, pulse * 0.4), Color(col, 0))
	var a := 0.55 + (1.0 - k) * 0.45
	if find_tex:
		ci.draw_texture_rect(find_tex, Rect2(p + Vector2(TS, TS) * 0.05, Vector2(TS, TS) * 1.9), false, Color(1, 1, 1, a))
	else:
		ci.draw_set_transform(p + Vector2(TS * 0.2, TS * 0.15), 0, Vector2(1.6, 1.6) * TS / 46.0)
		GemArt.find_icon(ci, 46.0, col)
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# rock matrix that thins with every layer peeled
	ci.draw_set_transform(p, 0, Vector2(2, 2))
	var rock_a := 0.15 + k * 0.55
	var body := GemArt.rrect(Vector2(1, 1), Vector2(TS - 2, TS - 2), TS * 0.15)
	GemArt.grad_poly(ci, body, Vector2(0, 0), Vector2(0, TS), Color(0.66, 0.69, 0.73, rock_a), Color(0.52, 0.55, 0.59, rock_a), Color(0.35, 0.38, 0.42, rock_a))
	ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if F.integ < 100:
		for line in crack_paths(F.r * 13 + F.c, int(ceil((100 - F.integ) / 12.0))):
			var pts := PackedVector2Array()
			for q in line: pts.append(p + q * TS * 2.0 / 100.0)
			ci.draw_polyline(pts, Color(1, 0.69, 0.56), 1.8, true)
	ci.draw_polyline(GemArt.closed(box), Color(col, 0.5 + 0.3 * sin(now * 2.5)), 2.0, true)
	# layers left as dots
	var dots_w := TS * 0.9
	ci.draw_rect(Rect2(p + Vector2(TS - dots_w / 2, TS * 1.62), Vector2(dots_w, TS * 0.26)), Color(0, 0, 0, 0.6))
	for i in F.hp:
		var x: float = p.x + TS - dots_w / 2 + dots_w * (i + 0.5) / F.hp_max
		ci.draw_circle(Vector2(x, p.y + TS * 1.75), TS * 0.045, Color.WHITE)

## a white texel, stretched by the layers whose shader draws everything
func white() -> Texture2D:
	if _white == null:
		var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	return _white

## a cell of the dark being lit: its dark fades out (BoardMech.LIGHT_S)
func light_cell(r: int, c: int) -> void:
	lit_at[r * C + c] = Time.get_ticks_msec() / 1000.0


## the last few cells a goal still wants (LAST_FEW or fewer): they pulse, so the last one in the dark or a speck of mud
## left in a corner is not hunted for (Royal Match does the same)
const LAST_FEW := 4
var last_cells: Array[Vector2i] = []

func _find_last() -> void:
	last_cells.clear()
	if model == null or model.boss_on(): return
	var of := {dark = func(r: int, c: int) -> bool: return bool(model.DARK[r][c]),
		mud = func(r: int, c: int) -> bool: return cell("MUD", r, c) > 0,
		rock = func(r: int, c: int) -> bool: return cell("ROCK", r, c) > 0,
		gas = func(r: int, c: int) -> bool: return cell("GAS", r, c) > 0,
		lock = func(r: int, c: int) -> bool: return cell("LOCK", r, c) == 1,
		crust = func(r: int, c: int) -> bool: return cell("LOCK", r, c) == 2,
		ice = func(r: int, c: int) -> bool: return cell("LOCK", r, c) == 4 or cell("LOCK", r, c) == 5}
	var few := 0   # off: on the board the rings read as gold coins (user, 4.11); `-- last=N` still shows them
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("last="): few = int(arg.get_slice("=", 1))   # testing: `-- last=99` lights them all
	for g in model.goals:
		var k: String = g.k
		if not of.has(k) or int(g.left) <= 0 or int(g.left) > few: continue
		var f: Callable = of[k]
		for r in R:
			for c in C:
				if model.playable(r, c) and bool(f.call(r, c)) and not Vector2i(r, c) in last_cells: last_cells.append(Vector2i(r, c))

## a soft ring breathing round each of the last cells, with a faint fill: easy to see even under the dark
func _draw_last(ci: CanvasItem) -> void:
	if last_cells.is_empty(): return
	var t := Time.get_ticks_msec() / 1000.0
	var p := 0.5 + 0.5 * sin(t * 4.2)
	for q: Vector2i in last_cells:
		var ctr := cell_center(q.x, q.y)
		ci.draw_circle(ctr, TS * 0.44, Color(1.0, 0.86, 0.5, 0.08 + 0.1 * p))
		ci.draw_arc(ctr, TS * (0.4 + 0.05 * p), 0.0, TAU, 32, Color(0.08, 0.05, 0.02, 0.45), maxf(2.0, TS * 0.06) * 2.2, true)
		ci.draw_arc(ctr, TS * (0.4 + 0.05 * p), 0.0, TAU, 32, Color(1.0, 0.88, 0.55, 0.5 + 0.45 * p), maxf(2.0, TS * 0.06), true)

var _has_mech := false         # carts, kegs, buckets or lanterns on this board: their layers are live
var _dark_live := false
func _process(dt: float) -> void:
	if model and _has_mech:
		mech_layer.queue_redraw()
		lamp_layer.queue_redraw()
	elif not last_cells.is_empty():
		lamp_layer.queue_redraw()
	if model and (dark_any or _dark_live):
		_dark_live = BoardMech.dark_mask(self, Time.get_ticks_msec() / 1000.0)
		dark_layer.queue_redraw()
	# gas breathes, specimens pulse, shaken blocks settle
	if model and (not model.find.is_empty() and (not model.find.done or Time.get_ticks_msec() / 1000.0 - find_done_at < 0.7) or _has_gas() or not geo_hit_at.is_empty() or not nod_grow.is_empty()):
		live.queue_redraw()
	if model and not model.flower.is_empty():
		flower_layer.queue_redraw()
	if model and not kelp_in.is_empty():
		over.queue_redraw()
		var now_k := Time.get_ticks_msec() / 1000.0
		for k: int in kelp_in.keys():
			if now_k - float(kelp_in[k]) > 0.8: kelp_in.erase(k)
	if model and not tide_in.is_empty():
		var now_t := Time.get_ticks_msec() / 1000.0
		for k: int in tide_in.keys():
			if now_t - float(tide_in[k]) > 0.9: tide_in.erase(k)
	if model and not model.boss_on() and (not model.tentacles.is_empty() or not model.tide.is_empty() or not model.gulp.is_empty()):
		sea_over.queue_redraw()   # the cove's tentacles writhe and its tide laps on its own levels too
	if model: _ink_gems(dt)
	if model and model.boss_on():
		forge_layer.queue_redraw()
		if hammer_over.x >= 0.0: over.queue_redraw()
		sea_under.queue_redraw()
		sea_over.queue_redraw()
		ink_layer.queue_redraw()
		if not model.eye.is_empty():
			_eye_live(dt)
			eye_layer.queue_redraw()
	if _whirl:
		var kick := clampf(1.0 - (Time.get_ticks_msec() / 1000.0 - _whirl_kick) / 0.8, 0.0, 1.0)
		_whirl_a += dt * (1.0 + 3.0 * kick)
		(_whirl.canvas.material as ShaderMaterial).set_shader_parameter("flow", _whirl_a)
		_whirl.redraw()
	# a grown nodule stays drawn as its new stage
	var now := Time.get_ticks_msec() / 1000.0
	for key in nod_grow.keys():
		if now - float(nod_grow[key].t0) > NOD_GROW_S + 0.1: nod_grow.erase(key)

func _has_gas() -> bool:
	for r in R:
		for c in C:
			if cell("GAS", r, c): return true
	return false

# ---------------------------------------------------------------- input

func _gui_input(e: InputEvent) -> void:
	var press: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
	if press and e.pressed:
		var cell := cell_at(e.position)
		if model and model.playable(cell.x, cell.y):
			_down = {cell = cell, pos = e.position, moved = false}
			eye_watch(cell.x, cell.y)
	elif press and not e.pressed:
		if not _down.is_empty() and not _down.moved:
			tapped.emit(_down.cell.x, _down.cell.y)
		_down = {}
	elif e is InputEventMouseMotion and not _down.is_empty() and not _down.moved:
		var d: Vector2 = e.position - _down.pos
		if minerals: _down.drag = (d / TS).limit_length(0.37)
		# (half a cell: a finger's tap on a touch screen jitters more than a third of one, and it made swaps)
		if d.length() >= TS * 0.5:
			_down.moved = true
			var step := Vector2i(0, signi(int(d.x))) if absf(d.x) > absf(d.y) else Vector2i(signi(int(d.y)), 0)
			swiped.emit(_down.cell.x, _down.cell.y, _down.cell.x + step.x, _down.cell.y + step.y)

# ---------------------------------------------------------------- the Kraken's board

## the middle of the block of SEA cells of kind k (the maelstrom's 3x3, his eye's 2x2), or (-1, -1)
func _sea_mid(k: int) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for r in R:
		for c in C:
			if model.SEA[r][c] == k:
				sum += cell_center(r, c)
				n += 1
	return sum / n if n else Vector2(-1, -1)

## the maelstrom's water turning in the middle of its ring
func _draw_sea_under(ci: Node2D) -> void:
	if model == null: return
	var now := Time.get_ticks_msec() / 1000.0
	var w := _sea_mid(1)
	# the deep's light spills out of the maelstrom onto the cells round it, under their stones (breathing as in its shader)
	if w.x >= 0.0 and _whirl_tex != null:
		var breath := 0.75 + 0.25 * sin(_whirl_a * 1.3) + 0.08 * sin(_whirl_a * 3.7)
		GemArt.radial_disc(ci, w, TS * 2.6, Color(0.5, 0.88, 1.0, 0.5 * breath), Color(0.45, 0.85, 1.0, 0.3 * breath), Color(0.45, 0.85, 1.0, 0), 0.62)
	if w.x >= 0.0 and _whirl_tex == null:
		var rad := TS * 1.45
		ci.draw_circle(w, rad, Color("#0b2233"))
		ci.draw_circle(w, rad * 0.62, Color("#071722"))
		ci.draw_circle(w, rad * 0.22, Color("#02080d"))
		for arm in 5:
			var pts := PackedVector2Array()
			for i in 24:
				var q := i / 23.0
				var a := now * 1.6 + arm * TAU / 5.0 + q * 4.2
				pts.append(w + Vector2(cos(a), sin(a)) * rad * (0.95 - q * 0.75))
			ci.draw_polyline(pts, Color(0.62, 0.82, 0.88, 0.5), maxf(1.5, TS * 0.05), true)

## the middle of the maelstrom's water
func whirl_mid() -> Vector2:
	return _sea_mid(1)

## the ring went round: the water spins faster a moment
func whirl_kick() -> void:
	_whirl_kick = Time.get_ticks_msec() / 1000.0

func _draw_whirl(ci: Node2D) -> void:
	var w := _sea_mid(1)
	if w.x < 0.0 or _whirl_tex == null: return
	var sz := Vector2(_whirl_tex.get_size()) / 3.0 * TS / 37.0
	ci.draw_texture_rect(_whirl_tex, Rect2((w - sz * 0.5).round(), sz.round()), false)

## his eye (2x2, art/boss/export_kraken.py, on the boss' 1-pt grid): drawn over the stones - it bulges up out of the
## board, its torn edge over the cells round it, its shadow on them; open (watching the board) or shut after a hit
## how much of his eye is up (LevelBoss._eye_swim: it sinks to 0, moves, comes up to 1)
var eye_show := 1.0
func _draw_eye(ci: Node2D, now: float) -> void:
	var e := _sea_mid(2)
	if e.x < 0.0 or model == null or model.eye.is_empty() or _eye_tex.is_empty() or eye_show <= 0.01: return
	var live: bool = _eye_tex.has("blank")
	var shut := int(model.eye.shut) > 0
	var tx: Texture2D = _eye_tex.blank if live else (_eye_tex.shut if shut else _eye_tex.open)
	var glow := 0.55 + 0.25 * sin(now * 2.2)
	if _lid < 0.8:
		GemArt.radial_disc(ci, e, TS * 1.3, Color(0.5, 0.9, 1.0, 0.25 * glow * (1.0 - _lid)), Color(0.4, 0.85, 1.0, 0.08), Color(0.4, 0.85, 1.0, 0))
	var k := TS / 37.0 * (1.0 + 0.018 * sin(now * 1.7)) * (0.35 + 0.65 * eye_show)
	var sz := (Vector2(tx.get_size()) * k).round()
	# a shudder now and then, a hard one when hit
	var since := now - eye_at
	var shake := Vector2.ZERO
	var tw := now - _twitch_at
	if tw < 0.25: shake = Vector2(sin(tw * 90.0), cos(tw * 70.0)) * 1.5 * k
	if since < 0.35: shake += Vector2(sin(since * 80.0), cos(since * 65.0)) * 3.0 * k * (1.0 - since / 0.35)
	var at := (e - sz * 0.5 + shake).round()
	if live:
		var em := ci.material as ShaderMaterial
		em.set_shader_parameter("look", _look.round())
		em.set_shader_parameter("slit", _slit)
		em.set_shader_parameter("lid", _lid)
		em.set_shader_parameter("glow", 0.95 + 0.12 * sin(now * 3.1))
	# its own shape as a shadow cast down-right
	var fade := Color(1, 1, 1, eye_show)
	ci.draw_texture_rect(tx, Rect2(at + (Vector2(6, 8) * k).round(), sz), false, Color(0, 0, 0, 0.28 * eye_show))
	ci.draw_texture_rect(tx, Rect2(at + (Vector2(3, 4) * k).round(), sz), false, Color(0, 0, 0, 0.45 * eye_show))
	ci.draw_texture_rect(tx, Rect2(at, sz), false, fade)
	if since < 0.4:
		ci.draw_circle(e, TS * (1.0 + since), Color(1.0, 0.95, 0.8, 0.5 * (1.0 - since / 0.4)), false, 3.0)

## the player touched the board at (r, c): he stares there a moment
func eye_watch(r: int, c: int) -> void:
	if _eye_meta.is_empty(): return
	var d := (cell_center(r, c) - _sea_mid(2)).rotated(-deg_to_rad(float(_eye_meta.get("tilt", 17.0))))
	var half := Vector2(_eye_meta.ball[2], _eye_meta.ball[3])
	_look_to = _clamp_look(d.normalized() * half * minf(1.0, d.length() / (TS * 2.0)))
	_stare_until = Time.get_ticks_msec() / 1000.0 + randf_range(0.6, 1.1)
	_roll_until = -1.0
	_burst = 0

## where the pupil may go: its slit stays inside the eyeball
func _clamp_look(v: Vector2) -> Vector2:
	var hx := float(_eye_meta.ball[2]) - _slit.x - 3.0
	var hy := float(_eye_meta.ball[3]) - _slit.x - 3.0
	var q := Vector2(v.x / maxf(hx, 1.0), v.y / maxf(hy, 1.0))
	if q.length() > 1.0: q = q.normalized()
	return Vector2(q.x * hx, q.y * hy)

## the eye's restless life, a frame at a time
func _eye_live(dt: float) -> void:
	if _eye_meta.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	var hit := now - eye_at
	var half := Vector2(_eye_meta.ball[2], _eye_meta.ball[3])
	# where the pupil goes next: jerky darts, bursts of quick ones, a roll round the eyeball; a stare holds it
	if now >= _roll_until and now >= _stare_until and now >= _look_next:
		var pick := randf()
		if _burst > 0:
			_burst -= 1
			_look_next = now + randf_range(0.07, 0.16)
		elif pick < 0.12:
			_roll_until = now + randf_range(0.7, 1.3)
			_roll_a = randf() * TAU
			_look_next = _roll_until
		elif pick < 0.38:
			_burst = randi_range(2, 4)
			_look_next = now + 0.1
		else:
			_look_next = now + randf_range(0.25, 1.3)
		_look_to = _clamp_look(Vector2(randf_range(-1, 1), randf_range(-0.8, 0.8)) * half)
	if now < _roll_until:
		_roll_a += dt * 9.0
		_look_to = _clamp_look(Vector2(cos(_roll_a), sin(_roll_a)) * half)
	# a dart is fast, then it holds still
	_look = _look.lerp(_look_to, 1.0 - exp(-dt * 28.0))
	# the pupil keeps its round shape; hit, it widens a little and settles back
	var want := Vector2(5.5 * (1.0 + 0.35 * clampf(1.0 - hit / 1.2, 0.0, 1.0)), 3.5)
	_slit = _slit.lerp(want, 1.0 - exp(-dt * 14.0))
	# the lids: shut while he is hurt, a blink every few seconds (now and then a double one), a suspicious squint
	if now >= _blink_at + 0.18:
		_blink_at = now + (0.25 if randf() < 0.2 else randf_range(1.6, 4.5))
	if now >= _squint_until + 3.0 and randf() < dt * 0.2:
		_squint_until = now + randf_range(0.6, 1.4)
	if now >= _twitch_at + 1.0 and randf() < dt * 0.35:
		_twitch_at = now
	var to := 0.0
	if int(model.eye.shut) > 0: to = 1.0
	elif now < _squint_until: to = 0.5
	var b := now - _blink_at
	if b >= 0.0 and b < 0.18: to = maxf(to, 1.0 - absf(b - 0.08) / 0.1)
	_lid = lerpf(_lid, to, 1.0 - exp(-dt * (40.0 if to > _lid else 14.0)))

## the ink as one cloud over the grid (shaders/ink.gdshader): the board's ink goes in as a small mask, a texel a cell
## with a cell of margin (1 just spilled, 0.55 on its last move), and the shader smooths and frays it into one blot
var _ink_mask: ImageTexture
func _draw_ink(ci: Node2D) -> void:
	if model == null: return
	var any := false
	var img := Image.create(C + 2, R + 2, false, Image.FORMAT_L8)
	for r in R:
		for c in C:
			if model.playable(r, c) and (cell("INK", r, c) > 0 or cell("LOCK", r, c) == 7):
				any = true
				# the cove's ink (LOCK 7) stays put till a special washes it off: always thick
				var v := 1.0 if int(cell("INK", r, c)) > 1 or cell("LOCK", r, c) == 7 else 0.55
				img.set_pixel(c + 1, r + 1, Color(v, v, v))
	if not any: return
	if _ink_mask == null or _ink_mask.get_width() != C + 2 or _ink_mask.get_height() != R + 2:
		_ink_mask = ImageTexture.create_from_image(img)
	else:
		_ink_mask.update(img)
	var sm := ci.material as ShaderMaterial
	sm.set_shader_parameter("mask", _ink_mask)
	sm.set_shader_parameter("cells", Vector2(C + 2, R + 2))
	if _white == null:
		var wi := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		wi.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(wi)
	ci.draw_texture_rect(_white, Rect2(Vector2(PAD - TS, PAD - TS), Vector2(C + 2, R + 2) * TS), false)

## the tide over the bottom rows, the tentacles gripping their stones
## the plesiosaur hunt: cells the water has just come over (idx -> when): it fills them from the bottom up
var tide_in := {}
func tide_rise(cells: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for p: Vector2i in cells: tide_in[p.x * C + p.y] = now + (C - 1 - p.y) * 0.0 + randf() * 0.08
	sea_over.queue_redraw()

## the plesiosaur hunt: kelp that has just gripped a stone (idx -> when): it lashes round it, growing and turning
var kelp_in := {}
func kelp_grow(cells: Array) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var i := 0
	for p: Vector2i in cells:
		kelp_in[p.x * C + p.y] = now + i * 0.12
		i += 1
	over.queue_redraw()

func _draw_sea_over(ci: Node2D) -> void:
	if model == null: return
	var now := Time.get_ticks_msec() / 1000.0
	# the tentacles first: where the tide is in, they lie under its water like everything else
	for tn: Dictionary in model.tentacles: _draw_tentacle(ci, tn, now)
	for r in R:
		for c in C:
			if not model.playable(r, c): continue
			var p := Vector2(PAD + c * TS, PAD + r * TS)
			if model.TIDE[r][c]:
				var fill := 1.0
				if tide_in.has(r * C + c): fill = clampf((now - float(tide_in[r * C + c])) / 0.7, 0.0, 1.0)
				fill = 1.0 - pow(1.0 - fill, 2.0)
				if fill <= 0.0: continue
				p.y += TS * (1.0 - fill)
				ci.draw_rect(Rect2(p, Vector2(TS, TS * fill)), Color(0.08, 0.3, 0.42, 0.62))
				if r == 0 or not model.TIDE[r - 1][c] or fill < 1.0:
					var wave := PackedVector2Array()
					for i in 9:
						var x := i / 8.0
						wave.append(p + Vector2(x * TS, sin(now * 3.0 + (c + x) * 2.4) * TS * 0.05))
					ci.draw_polyline(wave, Color(0.7, 0.9, 0.95, 0.85), maxf(1.5, TS * 0.05), true)
	# the cove's tide about to come in (the move after this one): the water creeps up over the bottom rows, a pale
	# lapping line along its top
	if not model.tide.is_empty() and int(model.tide.get("wait", 9)) == 1:
		var top := {}
		for p: Vector2i in model.tide_cells():
			if model.TIDE[p.x][p.y]: continue
			var q := Vector2(PAD + p.y * TS, PAD + p.x * TS)
			var lap := 0.5 + 0.5 * sin(now * 2.6 + p.y * 0.9)
			ci.draw_rect(Rect2(q, Vector2(TS, TS)), Color(0.12, 0.42, 0.55, 0.12 + 0.1 * lap))
			top[p.y] = mini(int(top.get(p.y, 99)), p.x)
		for c: int in top:
			var q := Vector2(PAD + c * TS, PAD + int(top[c]) * TS)
			var wave := PackedVector2Array()
			for i in 9:
				var x := i / 8.0
				wave.append(q + Vector2(x * TS, TS * 0.12 + sin(now * 3.4 + (c + x) * 2.4) * TS * 0.05))
			ci.draw_polyline(wave, Color(0.75, 0.92, 0.98, 0.55), maxf(1.2, TS * 0.04), true)

## the stones under the cove's ink (LOCK 7) and Fire Horizon's metal (LOCK 6, once it has landed) are hidden outright -
## a roof tile, not a cloud; Royal Match's honey - and come back as it is washed or cracked off (the held grid keeps
## them till the blow lands)
var _inked := {}   # stone id -> true while it is (or was just) under the ink
func _ink_gems(dt: float, at_once := false) -> void:
	for r in R:
		for c in C:
			if not model.playable(r, c): continue
			var g: BoardModel.Gem = model.G[r][c]
			if g == null: continue
			var under := cell("LOCK", r, c) == 7 or forge_view.covers(r, c)
			if not under and not _inked.has(g.id): continue
			var n: GemNode = nodes.get(g.id)
			if n == null: continue
			var a := 0.0 if under else (1.0 if at_once else move_toward(n.modulate.a, 1.0, dt * 2.5))
			n.modulate.a = a
			if under: _inked[g.id] = true
			elif a >= 1.0: _inked.erase(g.id)

## where a tentacle comes over the rim: in a fight a cell's length out from its first cell, its cut end under the
## boss frame's bar; on the cove's own levels (no frame of his) at the board's edge, so it doesn't lie across the frame
func tentacle_root(tn: Dictionary) -> Vector2:
	var b: Vector2i = tn.cells[0] if not tn.cells.is_empty() else Vector2i.ZERO
	var into := Vector2i(1, 0)
	for d: Vector2i in BoardModel.DIRS4:
		if not model.playable(b.x - d.x, b.y - d.y):
			into = d
			break
	return cell_center(b.x, b.y) - Vector2(into.y, into.x) * TS * (1.1 if model.boss_on() else 0.42)

## one tentacle: from beyond the rim through its cells' middles to its tip, swaying a little; it slides in tip first
func _draw_tentacle(ci: Node2D, tn: Dictionary, now: float) -> void:
	var cells: Array = tn.cells
	if cells.is_empty(): return
	var ctrl := PackedVector2Array([tentacle_root(tn)])
	var live := not model.boss_on()
	var ph := float(int(tn.id)) * 1.7
	for i in cells.size():
		var p: Vector2i = cells[i]
		if not live:
			var sway := sin(now * 2.1 + i * 1.3 + int(tn.id)) * TS * 0.07 * (i + 1) / cells.size()
			ctrl.append(cell_center(p.x, p.y) + Vector2(sway, -sway * 0.6))
			continue
		# a wave running down it from the rim: across the way it lies, stronger towards the tip
		var a: Vector2 = cell_center(p.x, p.y)
		var prev: Vector2 = ctrl[ctrl.size() - 1]
		var side := (a - prev).normalized().orthogonal()
		var w := sin(now * 2.3 - i * 1.1 + ph) * TS * 0.18 * float(i + 1) / cells.size()
		ctrl.append(a + side * w)
	if live and ctrl.size() >= 2:
		# the tip curls round and lets go again, never quite in step with the wave
		var tip: Vector2 = ctrl[ctrl.size() - 1]
		var d := (tip - ctrl[ctrl.size() - 2]).normalized()
		var curl := (0.8 + 0.7 * sin(now * 1.4 + ph)) * (1.0 if int(tn.id) % 2 == 0 else -1.0)
		var d1 := d.rotated(curl)
		var d2 := d.rotated(curl * 2.1)
		ctrl.append(tip + d1 * TS * 0.22)
		ctrl.append(tip + d1 * TS * 0.22 + d2 * TS * 0.14)
	var line := Bend.smooth(ctrl, 8)
	var L := Bend.length(line)
	var k := clampf((now - float(tent_at.get(int(tn.id), -10.0))) / TENT_IN, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	# it slides in tip first: the part out on the board is the end of the whole arm
	var pts := Bend.sample(line, 0.0, L * maxf(k, 0.02), 40)
	# his arm's own drawing, laid on the grid at this size (art/boss/export_kraken.py: arm_s); the part on the board is
	# its tip end, its cut root end under the frame's bar
	if _arm_tex == null: _arm_tex = load("res://assets/boss/kraken/arm_s.png")
	var hw := float(_arm_tex.get_height()) * 0.65 * TS / 37.0
	if model.boss_on():
		Bend.draw(ci, pts, func(_q: float) -> float: return hw, _arm_tex, 1.0 - maxf(k, 0.02), 1.0)
		return
	# the cove's own levels: a little slimmer, rising out of the dark at the board's edge (no frame bar of his over it),
	# thinning to the curled tip and swelling a little as it breathes
	hw *= 0.82
	var span := Bend.length(pts)
	var rise := minf(0.25, TS * 0.45 / maxf(span, 1.0))
	var t0 := now
	Bend.draw(ci, pts, func(q: float) -> float: return hw * (1.0 - 0.45 * q * q) * (1.0 + 0.07 * sin(t0 * 3.1 - q * 7.0)), _arm_tex, 1.0 - maxf(k, 0.02), 1.0, false,
		func(q: float) -> Color:
			var a := smoothstep(0.0, rise, q)
			return Color(lerpf(0.25, 1.0, a), lerpf(0.25, 1.0, a), lerpf(0.3, 1.0, a), smoothstep(0.0, rise * 0.6, q)))


# ---------------------------------------------------------------- Brontes' board

## the anvil and the thunderbolt on it (Brontes' last board)
func _draw_forge(ci: Node2D) -> void:
	if model == null or not model.boss_on(): return
	var now := Time.get_ticks_msec() / 1000.0
	var k := TS / 37.0
	if model.bolt.is_empty(): return
	var B: Dictionary = model.bolt
	var mid := Vector2(PAD + (float(B.c) + 1.0) * TS, PAD + (float(B.r) + 1.0) * TS)
	var TA: Dictionary = model.boss.B.act.get("bolt", {})
	var mx := int(TA.get("max", 6))
	var ch := int(B.ch)
	var dazed := int(B.daze) > 0
	var full := clampf(float(ch) / float(mx - 1), 0.0, 1.0)
	var hit := clampf(1.0 - (now - anvil_at) / 0.35, 0.0, 1.0)
	# the anvil's own glow under it, violet as the bolt charges
	GemArt.radial_disc(ci, mid, TS * 1.35, Color(0.7, 0.45, 1.0, 0.12 + 0.3 * full * (0.8 + 0.2 * sin(now * 7.0))), Color(0.6, 0.35, 1.0, 0.1 * full), Color(0.6, 0.35, 1.0, 0))
	var at: Texture2D = _forge_tex.get("anvil")
	var shake := Vector2(sin(now * 70.0), cos(now * 53.0)) * TS * 0.04 * hit
	if at:
		var sz := (Vector2(at.get_size()) * k).round()
		# a soot-black floor under it fills its 2 x 2, the anvil standing on it low in the square
		ci.draw_set_transform(mid + Vector2(0, TS * 0.5), 0, Vector2(1.0, 0.45))
		GemArt.radial_disc(ci, Vector2.ZERO, TS * 1.1, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.3), Color(0, 0, 0, 0))
		ci.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		ci.draw_texture_rect(at, Rect2((mid - sz * 0.5 + shake + Vector2(0, TS * 0.22)).round(), sz), false)
	else:
		var top := Rect2(mid + Vector2(-TS * 0.95, -TS * 0.25), Vector2(TS * 1.9, TS * 0.4))
		ci.draw_rect(top, Color(0.2, 0.2, 0.22))
		ci.draw_rect(Rect2(mid + Vector2(-TS * 0.45, TS * 0.15), Vector2(TS * 0.9, TS * 0.65)), Color(0.12, 0.12, 0.13))
	# the thunderbolt laid on its face: a jagged line of violet-white light, wilder and brighter the fuller its charge;
	# dazed, it lies dark and fizzles
	var seed_t := floorf(now * (6.0 + 14.0 * full))
	var pts := PackedVector2Array()
	var n := 7
	for i in n:
		var q := float(i) / float(n - 1)
		var x := lerpf(-TS * 0.85, TS * 0.85, q)
		var y := (-1.0 if i % 2 == 0 else 1.0) * TS * 0.12 + (fmod(sin(seed_t * 12.9898 + i * 78.233) * 43758.5453, 1.0) - 0.5) * TS * 0.16 * (0.4 + full)
		pts.append(mid + Vector2(x, y - TS * 0.42) + shake)
	if dazed:
		ci.draw_polyline(pts, Color(0.3, 0.22, 0.38), maxf(2.0, TS * 0.09))
		# stars round it: he is seeing them
		for i in 3:
			var a := now * 3.0 + i * TAU / 3.0
			var sp := mid + Vector2(cos(a) * TS * 0.9, sin(a) * TS * 0.3 - TS * 0.75)
			_star(ci, sp, TS * 0.11, Color(1.0, 0.92, 0.5))
	else:
		var glow := Color(0.72, 0.45, 1.0, 0.25 + 0.45 * full)
		ci.draw_polyline(pts, glow, maxf(4.0, TS * (0.14 + 0.12 * full)))
		ci.draw_polyline(pts, Color(0.85, 0.7, 1.0, 0.6 + 0.4 * full), maxf(2.0, TS * 0.07))
		ci.draw_polyline(pts, Color(1, 1, 1, 0.5 + 0.5 * full), maxf(1.0, TS * 0.03))
	# its charge: a pip per step under the anvil, lit violet; the last one red - when it lights, he throws it
	var pw := TS * 0.24
	var x0 := mid.x - (mx - 1) * pw * 0.5
	for i in mx - 1:
		var on := i < ch
		var pc := Vector2(x0 + i * pw, mid.y + TS * 0.9)
		var last := i == mx - 2
		ci.draw_circle(pc, pw * 0.36, Color(0.05, 0.04, 0.06, 0.9))
		if on: ci.draw_circle(pc, pw * 0.26, Color(1.0, 0.35, 0.3) if last else Color(0.8, 0.6, 1.0))

static func _star(ci: Node2D, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, col)
