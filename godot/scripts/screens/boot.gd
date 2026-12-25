class_name Boot
extends Control
## The loading screen at launch: the game's name, a specimen (24.12, the owner's pick: Astra's amethyst crescent in
## banded agate, with ferns) floating over its own glow, and a bar.
## Behind it the specimen shaders compile (Spec) and everything the first screens need loads on
## background threads: board sprites, the level backdrop, music and sounds. What was loaded is kept
## (cache), so entering a level never reads from the disk mid-frame. Emits done when it has faded out.

signal done

const MIN_TIME := 1.3
## loaded on background threads while the bar fills, and kept in memory for the whole session
const EXTRA := ["res://assets/audio/music/home_adit.ogg", "res://assets/audio/music/home_copper.ogg", "res://assets/audio/music/home_cove.ogg", "res://assets/audio/music/home.ogg", "res://assets/audio/music/level1.ogg",
	"res://assets/audio/music/level2.ogg",
	# (the animated monarch: ~2 s to load the first time a find has one)
	"res://assets/specimen/butterflies/monarch.glb"]

static var cache := []
## the stone on show is a pre-rendered turn (main.gd bake_boot), not a live 3D view: a live one needs
## its shaders compiled at the very moment the loading screen should be moving
const SHEET := "res://assets/ui/boot_stone.png"
const CELL := 512
const FRAMES := 48
const FPS := 16.0
## the stone on show; boot_seed=N picks another for screenshots
static var seed_v := 374
const STONE := {sid = "amethyst", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, astra = "amethyst2", integ = 100}
## its glow
const GLOW := Color(0.52, 0.34, 1.0)

## the turn at frame i: slower past its face and its back, quicker past its edges, where only the rock shows
static func yaw_at(i: int) -> float:
	var a := float(i) / FRAMES * TAU
	return a - 0.2 * sin(2.0 * a)

var _paths := []
var _t := 0.0
var _shown := 0.0
var _gem: TextureRect
var _frame: AtlasTexture
var _halo: Control
var _bar: Control
var _bar_w := 236.0
const BAR_H := 14.0
var _tube := {}
var _leaving := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("#0d121b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_halo = Control.new()
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_halo.draw.connect(_draw_halo)
	add_child(_halo)
	_frame = AtlasTexture.new()
	_frame.atlas = load(SHEET)
	_frame.region = Rect2(0, 0, CELL, CELL)
	_gem = TextureRect.new()
	_gem.texture = _frame
	_gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gem.size = Vector2(250, 250)
	_gem.pivot_offset = _gem.size / 2
	_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gem)
	var title := UI.label("GEMCORE", 34, UI.display, Color("#f3e3bd"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 0)
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.name = "Title"
	add_child(title)
	# on the first launch of a build the phone prepares its graphics; say so if it takes a while. (15.11: "only this
	# once" was said at every slow start — after a long break iOS may clear its compiled-shader cache and the
	# warm-up is slow again: then it is plain "Preparing graphics")
	_first = _first_of_build()
	var note := UI.label("Preparing graphics for your device — only this once" if _first else "Preparing graphics…", 12, UI.body, Kit.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.name = "Note"
	note.modulate.a = 0.0
	add_child(note)
	# (25.12, the user: the flat bar was the old design) the kit's glass tube, as the bosses' health, with the light of the
	# stone above in it instead of ruby: ruby is a fight's
	for k: String in ["bar", "load_bed", "load_fill"]: _tube[k] = Kit.box(k, 0.0)
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	# + the pictures of the mine on the home screen, and the scripts of the other mines' screens (compiling them
	# when the home screen is built held the frame the loading screen leaves on)
	# + this mine's board backgrounds
	_paths = BoardSprites.paths() + BoardKit.paths() + EXTRA + MineView.pictures(Save.area()) + [Home.COPPER_VIEW, Home.SEA_VIEW, Home.FIRE_VIEW, Home.WEB_VIEW, Home.BARROW_VIEW, Home.SEAM_VIEW]
	for i in Level.BG_N: _paths.append(Level.bg_path(Save.area(), i))
	for f in ResourceLoader.list_directory("res://assets/thumbs/"):
		if f.ends_with(".png"): _paths.append("res://assets/thumbs/" + f)
	for p in _paths:
		ResourceLoader.load_threaded_request(p)
	# on its own canvas layer there is no parent to fill: take the screen's size
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	resized.connect(_layout)
	_layout()

## this build's first launch on this phone: its stamp (res://build_stamp.gd, written by the iOS build) is not yet the
## one kept in user://boot_stamp.txt (kept once the loading screen is done). No stamp (editor, tests): never first
var _first := false
const BOOT_STAMP := "user://boot_stamp.txt"
static func _build_id() -> String:
	if not ResourceLoader.exists("res://build_stamp.gd"): return ""
	return str((load("res://build_stamp.gd") as GDScript).get_script_constant_map().get("ID", ""))

static func _first_of_build() -> bool:
	var id := _build_id()
	if id == "": return false
	return not FileAccess.file_exists(BOOT_STAMP) or FileAccess.get_file_as_string(BOOT_STAMP).strip_edges() != id

func _layout() -> void:
	var c := size / 2
	_gem.position = c - _gem.size / 2 + Vector2(0, -50)
	var title: Label = get_node("Title")
	title.position = Vector2(0, c.y + 110)
	title.size.x = size.x
	_bar.size = Vector2(_bar_w, BAR_H)
	_bar.position = Vector2(c.x - _bar_w / 2, c.y + 168)
	var note: Label = get_node("Note")
	note.position = Vector2(0, c.y + 192)
	note.size.x = size.x

func _loaded_fraction() -> float:
	var sum := 0.0
	for p in _paths:
		var prog := []
		var st := ResourceLoader.load_threaded_get_status(p, prog)
		if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st == ResourceLoader.THREAD_LOAD_FAILED:
			sum += 1.0
		elif prog.size():
			sum += float(prog[0])
	return sum / maxf(1.0, _paths.size())

func _process(dt: float) -> void:
	_t += dt
	# the gem floats, rocks gently and breathes; its glow swells as it rises
	var lift := sin(_t * 2.2)
	_gem.position.y = size.y / 2 - _gem.size.y / 2 - 50 - lift * 12.0
	_gem.scale = Vector2.ONE * (1.0 + 0.02 * sin(_t * 2.2 + 0.6))
	var f := int(_t * FPS) % FRAMES
	_frame.region = Rect2((f % 8) * CELL, (f / 8) * CELL, CELL, CELL)
	_halo.queue_redraw()
	if _leaving:
		return
	if _t > 2.5 and not Spec.warm_done:
		var note: Label = get_node("Note")
		note.modulate.a = minf(1.0, note.modulate.a + dt * 2.0)
	var want := 0.55 * Spec.warm_progress + 0.45 * _loaded_fraction()
	_shown = move_toward(_shown, want, dt * 1.6)
	_bar.queue_redraw()
	if Spec.warm_done and want >= 0.999 and _shown >= 0.999 and _t >= MIN_TIME and not has_meta("hold"):
		_finish()

func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	var ci := _bar.get_canvas_item()
	var w := maxf(r.size.y, r.size.x * _shown)
	# its light on the dark round it
	GemArt.radial_disc(_bar, Vector2(w, r.size.y / 2), 26.0, Color(GLOW, 0.26), Color(GLOW, 0.08), Color(GLOW, 0.0))
	(_tube.load_bed as KitBox).draw(ci, r)
	(_tube.load_fill as KitBox).draw(ci, Rect2(Vector2.ZERO, Vector2(w, r.size.y)))
	# a slow gleam along it, so a long wait does not look stuck
	var x := fposmod(_t / 1.9, 1.0) * (w + 80.0) - 40.0
	var a := maxf(x - 34.0, 5.0)
	var b := minf(x + 34.0, w - 5.0)
	if b > a:
		var pf := FxLayer.puff()
		var sz := pf.get_size()
		_bar.draw_texture_rect_region(pf, Rect2(a, 3.0, b - a, r.size.y - 6.0), Rect2((a - x + 34.0) / 68.0 * sz.x, sz.y * 0.3, (b - a) / 68.0 * sz.x, sz.y * 0.4), Color(0.95, 0.88, 1.0, 0.5))
	(_tube.bar as KitBox).draw(ci, r)

func _draw_halo() -> void:
	var c := size / 2 + Vector2(0, -40 - sin(_t * 2.2) * 12.0)
	var k := 0.5 + 0.5 * sin(_t * 2.2)
	var col := GLOW
	GemArt.radial_disc(_halo, c + Vector2(0, -10), 150 + 14 * k, Color(col, 0.3 + 0.1 * k), Color(col, 0.1), Color(col, 0.0))
	# its shadow on the ground below: smaller and fainter the higher it floats
	var g := size / 2 + Vector2(0, 92)
	var sw := 46.0 - 8.0 * k
	_halo.draw_set_transform(g, 0, Vector2(1.0, 0.22))
	GemArt.radial_disc(_halo, Vector2.ZERO, sw, Color(0, 0, 0, 0.55 - 0.2 * k), Color(0, 0, 0, 0.25), Color(0, 0, 0, 0))
	_halo.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func _finish() -> void:
	_leaving = true
	# the journal (♪ held): how long the start took and whether it was this build's first — a slow start that is not the
	# first is the phone having cleared its shader cache
	Diag.note("loading screen %.1f s, shader warm-up %.1f s, %s" % [_t, Spec.warm_secs, "first launch of this build" if _first else "not the first launch"])
	var id := _build_id()
	if id != "":
		var f := FileAccess.open(BOOT_STAMP, FileAccess.WRITE)
		if f: f.store_string(id)
	for p in _paths:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			cache.append(ResourceLoader.load_threaded_get(p))
	done.emit()
	# let the first screen build behind us before fading, so its first frames are not seen
	for i in 3:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.tween_callback(queue_free)
