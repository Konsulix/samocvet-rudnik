class_name BossMedal
extends Control
## the boss's medallion in the window before its fight (Home._boss_panel): its sign as the atlas draws it once beaten
## (AtlasBoard._emblem), three sockets round it, a ruby in each difficulty beaten (AtlasBoard.rubies), the empty
## ones flaring red now and then — a ruby still to be won (as AtlasPages.Medallion); before the first win, the sign alone

const SIGNS := {0: "poloz", 1: "mistress", 2: "kraken", 3: "brontes", 4: "apprentice", 7: "shubin"}
const FLASH_EVERY := 5.0
var a: int
var t := 0.0
## (25.12) the window after a replay: how many rubies sit in it already (-1: as the save says), and the one just won on its
## way to the next socket (land)
var shown := -1
var _fly := -1.0
var _burst := -1.0

func _init(area: int) -> void:
	a = area
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## the ruby just won drops into the next socket: from close to the eye, a turn slower and slower, a flash as it sits
func land() -> void:
	if shown < 0 or shown >= 3: return
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _fly = k, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_fly = -1.0
		shown += 1
		Sfx.play("reveal_4")
		Sfx.buzz(30)
		pivot_offset = size / 2.0)
	tw.tween_method(func(k: float) -> void: _burst = k, 0.0, 1.0, 0.9)
	tw.parallel().tween_property(self, "scale", Vector2.ONE * 1.05, 0.08)
	tw.chain().tween_callback(func() -> void: _burst = -1.0)
	var back := create_tween()
	back.tween_interval(0.66)
	back.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := Vector2((size.x - s) / 2.0, (size.y - s) / 2.0)
	var sign: String = SIGNS.get(a, "empty")
	if not ResourceLoader.exists("res://assets/atlas/emblem_%s.png" % sign) and not ResourceLoader.exists("res://assets/atlas/board/emblem_%s.png" % sign):
		sign = "empty"
	draw_texture_rect(AtlasBoard._emblem(sign), Rect2(o, Vector2(s, s)), false)
	# (no sockets before the first win: AtlasBoard.sockets)
	if shown < 0 and not AtlasBoard.sockets(a): return
	var sg := s / 2.0
	var n := AtlasBoard.rubies(a) if shown < 0 else shown
	var h := sg * AtlasBoard.RUBY_S
	for i in 3:
		var an := -PI / 2.0 + TAU * i / 3.0
		var c := o + Vector2(sg, sg) + Vector2(cos(an), sin(an)) * sg * AtlasBoard.RUBY_R
<<<<<<< HEAD
		var tex := "res://assets/atlas/board/ruby_%d.png" % AtlasBoard.RUBY_CUT if i < n else "res://assets/atlas/board/socket.png"
		draw_texture_rect(AtlasBoard._pic(tex, 96), Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false)
		if i >= n and shown < 0:
=======
		var tex := AtlasBoard.RUBY if i < n else AtlasBoard.SOCKET
		draw_texture_rect(AtlasBoard._pic(tex, 66), Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false)
		if i >= n:
>>>>>>> claude/mine-atlas-rethink-099dfd
			var ft := fposmod(t + float(i) * 1.9 + 0.6, FLASH_EVERY)
			var f := smoothstep(0.0, 0.18, ft) * (1.0 - smoothstep(0.18, 1.1, ft))
			if f > 0.001:
				var pf := FxLayer.puff()
				var r1 := h * 2.2
				draw_texture_rect(pf, Rect2(c - Vector2(r1, r1), Vector2(r1, r1) * 2.0), false, Color(0.95, 0.12, 0.1, 0.55 * f))
				var r2 := h * 0.9
				draw_texture_rect(pf, Rect2(c - Vector2(r2, r2), Vector2(r2, r2) * 2.0), false, Color(1.0, 0.45, 0.4, 0.75 * f))
	if _burst >= 0.0 and n > 0:
		var pb := FxLayer.puff()
		var cb := _socket(n - 1, o, sg)
		var k := 1.0 - _burst
		var rb := h * (2.0 + 5.0 * _burst)
		draw_texture_rect(pb, Rect2(cb - Vector2(rb, rb), Vector2(rb, rb) * 2.0), false, Color(1.0, 0.25, 0.18, 0.8 * k * k))
		rb = h * (1.1 + 0.5 * _burst)
		draw_texture_rect(pb, Rect2(cb - Vector2(rb, rb), Vector2(rb, rb) * 2.0), false, Color(1.0, 0.9, 0.8, k * k))
	if _fly >= 0.0 and n < 3:
		var hf := h * lerpf(3.4, 1.0, _fly)
		var cf := _socket(n, o, sg) + Vector2(0, 26.0 * (1.0 - _fly))
		draw_texture_rect(AtlasBoard._pic("res://assets/atlas/board/ruby_%d.png" % AtlasBoard.RUBY_CUT, 96), Rect2(cf - Vector2(hf, hf), Vector2(hf, hf) * 2.0), false, Color(1, 1, 1, smoothstep(0.0, 0.35, _fly)))

func _socket(i: int, o: Vector2, sg: float) -> Vector2:
	var an := -PI / 2.0 + TAU * i / 3.0
	return o + Vector2(sg, sg) + Vector2(cos(an), sin(an)) * sg * AtlasBoard.RUBY_R
