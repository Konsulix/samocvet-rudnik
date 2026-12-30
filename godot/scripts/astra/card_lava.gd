# A find is its own furnace. A release leaves pressure in the bed and a
# separate piece of hot scale on the card. Only a breach can recast the die.
extends "res://scripts/astra/legend_stage.gd"

const Bed := preload("res://scripts/astra/legend_lava_bed.gd")
const Cast := preload("res://scripts/astra/legend_lava_cast.gd")
const Ash := preload("res://scripts/astra/legend_lava_ash.gd")
const Sound := preload("res://scripts/astra/legend_lava_sound.gd")
const PanelHeat := preload("res://scripts/astra/legend_lava_panel.gd")
const GRAVITY := 1060.0
const SLOTS := 14
const LIFE := 18.8

class Field:
	var metal := ShaderMaterial.new()
	var spill := ShaderMaterial.new()
	var fall := ShaderMaterial.new()
	var ash := ShaderMaterial.new()
	var light := ShaderMaterial.new()
	var basalt: Texture2D

	# All resources are in the loading-screen set. No live scene objects
	# reach the worker, including when a card closes during setup.
	func build(rock: ShaderMaterial) -> void:
		rock.shader = preload("res://shaders/astra_lava_vent.gdshader")
		metal.shader = preload("res://shaders/astra_lava_metal.gdshader")
		spill.shader = preload("res://shaders/astra_lava_spill.gdshader")
		fall.shader = preload("res://shaders/astra_lava_fall.gdshader")
		light.shader = preload("res://shaders/astra_lava_light.gdshader")
		ash.shader = preload("res://shaders/astra_lava_ash.gdshader")
		for m: ShaderMaterial in [rock,metal,spill,fall,ash]:
			m.set_shader_parameter("basalt",basalt)


class Drop:
	var age: float
	var radius: float
	var grow: float
	var side: float
	var vent: Vector3
	var tip: Vector2
	var velocity: Vector2
	var drift: float
	var anchored := false
	var done := true


var _field := Field.new()
var _bed := Bed.new()
var _cast := Cast.new()
var _ash := Ash.new()
var _sound := Sound.new()
var _panel := PanelHeat.new()
var _rng := RandomNumberGenerator.new()
var _drops: Array[Drop] = []
var _roots := PackedVector2Array()
var _tips := PackedVector4Array()
var _marks := PackedVector4Array()
var _blows := PackedVector4Array()
var _slot := 0
var _parcel := 0
var _side := 1.0
var _next := 0.39
var _landed := -21.0
var _vent: Vector3
var _tapped := -10.0
var _boost := 0.0
var _charge := 0.0
var _banked := 0.0
var _breath := 0.0
var _beat := 0.0
var _heat := 0.0
var _glow_case := 0.0
var _mouth: Vector2
var _hearth: Vector2
var _under: Node2D
var _gold: Node2D
var _scale: Node2D
var _light: Node2D
var _pool: Node2D
var _jet: Node2D
var _spray: Node2D
var _rim_node: Control
var _had_rim := false
var _box := Vector4.ZERO
var _stain := Rect2()
var _falling := false
var _number: int
var _placed_y := INF
var _rest_y := 0.0
var _rise_at := 0.0


# Lava lives in host rock. A bare skull, a floater or a nugget has none.
static func has_rock(find: Node3D) -> bool:
	for part: MeshInstance3D in find.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta("base") and part.mesh and part.is_visible_in_tree():
			return true
	return false


static func attach(ctx: Dictionary) -> void:
	if has_rock(ctx.stone):
		load("res://scripts/astra/card_lava.gd").new().start(ctx)


func start(ctx: Dictionary) -> void:
	var number := int(ctx.data.get("astra_seed",ctx.data.get("seed",0)))
	_rng.randomize()
	_number = _rng.randi() ^ number
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("lava_seed="):
			_number = int(arg.get_slice("=",1)) ^ number
	_rng.seed = _number
	_side = 1.0 if _rng.randf()<0.5 else -1.0
	install(ctx,"lava_forge")


func setup_job() -> Callable:
	_field.basalt = Keep.res("res://assets/astra/legend_basalt.png")
	return _field.build.bind(_bed.shader)


func _layer(parent: Node, mat: Material, draw_it: Callable, at := -1) -> Node2D:
	var layer := Node2D.new()
	layer.visible = false
	layer.material = mat
	layer.draw.connect(draw_it)
	parent.add_child(layer)
	if at >= 0:
		parent.move_child(layer,at)
	return layer


func prepare(step: int) -> void:
	match step:
		1:
			_bed.select(stone,bounds,reach)
			_bed.bind_parts(inner,0,1)
			_vent = _bed.bed.get_center()
			_ash.setup(_number)
			_cast.setup(_number)
		2:
			_bed.bind_parts(inner,1,4)
			material = _field.metal
			var metal := String(card.get_meta("metal","temper"))
			_field.metal.set_shader_parameter("steel",Kit.tex("find/%s/frame"%metal))
			_field.metal.set_shader_parameter("band",Kit.tex("find/%s/divider"%metal))
			_field.metal.set_shader_parameter("window_tex",cam.get_viewport().get_texture())
			_rim_node = card.get_node_or_null("InfoRim")
			# Below the lettering, above the slate. Node2D stays out of
			# container layout, input dispatch and all button states.
			_under = _layer(info,_field.spill,_underlay,1)
			_gold = _layer(info,_field.fall,_golden_drops,2)
			_scale = _layer(info,_field.ash,_chips,3)
			_light = _layer(self,_field.light,_reflected_light)
			_pool = _layer(self,_field.spill,_surface)
			_jet = _layer(self,_field.fall,_fall)
			_spray = _layer(self,_field.ash,_sparks)
			for i in 4:
				_drops.append(Drop.new())
			_roots.resize(4)
			_tips.resize(4)
			_marks.resize(SLOTS)
			_blows.resize(3)
		3:
			_bed.bind_parts(inner,4,9)
			_panel.setup(self)
			_sound.prepare(self,_number)


func touch() -> void:
	_boost = 1.0
	if _cast.active:
		_banked = minf(0.42,_banked+0.096)
	else:
		_charge = minf(1.0,_charge+0.133)
		_next = minf(_next,seconds+0.067)
	if seconds-_tapped < 0.36:
		return
	_tapped = seconds
	var p := project(_bed.bed.get_center())
	if view is SpecView and view._press != Vector2.ZERO:
		var pressed := point(view,view._press/view.size)
		p += (pressed-p).limit_length(0.19*width)
	_ash.splash(p,1.26,true)
	_sound.listen(_audible())
	_sound.strike("yaga_sizzle",-10.0,1.36)
	_sound.strike("heart_dub",-18.0,0.93+_charge*0.42)


func _audible() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion()


func _spawn(i: int, r: float, side: float, delay: float, drift: float) -> void:
	var d := _drops[i]
	d.done = false
	d.anchored = false
	d.side = clampf(side,-0.79,0.79)
	d.age = -delay
	d.radius = r
	d.grow = 0.18+0.057*r+0.0026*r*r+_rng.randf_range(-0.038,0.067)
	d.drift = drift
	d.velocity = Vector2.ZERO


func _feed() -> void:
	# Leave room for one conspicuously slow, heavy release. A shower has
	# several independent necks. A split pendant returns to the same scar.
	_side = -_side if _parcel != 3 else _side
	var side := _side*_rng.randf_range(0.24,0.67)
	if _parcel == 1 or (_parcel >= 5 and _rng.randf()<0.43):
		var count := _rng.randi_range(2,4)
		for j in count:
			var dir := side if j!=2 else -0.65*side
			_spawn(j,_rng.randf_range(2.8,5.6),dir+_rng.randf_range(-0.29,0.29),
				j*_rng.randf_range(0.089,0.186),_rng.randf_range(-51,51))
	elif _parcel==4:
		_spawn(0,_rng.randf_range(11.9,14.4),side*0.84,0.0,side*76.0)
	elif _parcel==3:
		_spawn(0,_rng.randf_range(5.5,8.3),side,0.0,-side*18.0)
		if _rng.randf()<0.71:
			_spawn(1,_rng.randf_range(3.2,4.6),side*0.86,0.56,side*43.0)
	else:
		_spawn(0,_rng.randf_range(7.7,10.1),side,0.0,side*_rng.randf_range(24.0,62.0))
	_parcel += 1
	_next = INF


func _outlet(p: Vector3) -> Vector2:
	var here := project(p)
	here.x = clampf(here.x,42.0,width-42.0)
	here.y = clampf(here.y,50.0,rim-34.0)
	return here


func _land(d: Drop) -> void:
	var x := clampf(d.tip.x,38.0,width-38.0)
	var k := _rng.randf_range(0.58,1.0) if d.radius>11.0 else _rng.randf()
	var hit := Vector4(x,seconds,d.radius,k)
	_marks[_slot] = hit
	_slot = (_slot+1)%SLOTS
	_blows[2] = _blows[1]
	_blows[1] = _blows[0]
	_blows[0] = hit
	_landed = seconds
	_charge = minf(1.0,_charge+0.029+0.0061*d.radius)
	_bed.echo(d.vent,seconds,d.radius)
	_ash.splash(Vector2(x,rim),d.radius/10.4)
	_sound.splash(seconds,d.radius)
	d.done = true


func _pendants(dt: float, axes: Basis) -> float:
	var feed := 0.0
	_falling = false
	if seconds>=_next and _charge<1.0:
		_feed()
	var pending := false
	for i in _drops.size():
		var d := _drops[i]
		_tips[i] = Vector4.ZERO
		if d.done:
			continue
		var prev := d.age
		d.age += dt*(1.0+1.12*_boost if prev<d.grow else 1.0)
		if d.age<0.0:
			pending = true
			continue
		if not d.anchored:
			d.vent = _bed.outlet(d.side,axes)
			_roots[i] = _outlet(d.vent)
			d.anchored = true
			_sound.forming(seconds,d.radius)
		var u := clampf(d.age/d.grow,0.0,1.0)
		if prev<d.grow:
			var mouth := _outlet(d.vent)
			var speed := (mouth.x-_roots[i].x)/maxf(0.001,dt)
			_roots[i] = mouth
			var length := minf(2.48*d.radius,rim-mouth.y-1.92*d.radius)
			d.tip = mouth+Vector2(d.drift*0.061*u*u,length*(0.43*u+0.57*u*u*u))
			d.velocity = Vector2(clampf(speed+d.drift,-84.0,84.0),2.14*length/d.grow)
			var strength := pulse(u,0.0,0.63,0.87,1.12)
			if strength >= feed:
				_vent = d.vent
				feed = strength
		if d.age>=d.grow:
			var step := minf(dt,d.age-d.grow)
			d.tip += (d.velocity+Vector2.DOWN*GRAVITY*step*0.5)*step
			d.velocity.y += GRAVITY*step
			if d.tip.y+1.29*d.radius>=rim:
				_land(d)
				continue
		pending = true
		_falling = true
		_tips[i] = Vector4(d.tip.x,d.tip.y,d.radius*smoothstep(0.0,0.70,u),d.age-d.grow)
	if not pending:
		if _charge>=1.0:
			_cast.vent = _bed.outlet(_cast.start(width),axes)
			_vent = _cast.vent
		elif _next == INF:
			_next = seconds+_rng.randf_range(0.61,1.34)*(1.0-0.64*_boost)
	return feed


func _reset() -> void:
	_cast.reset()
	_charge = _banked
	_banked = 0.0
	_marks.fill(Vector4.ZERO)
	_blows.fill(Vector4.ZERO)
	_parcel = 0
	_rise_at = seconds+0.35
	_next = seconds+_rng.randf_range(1.16,1.91)
	_landed = -21.0


# A little buoyancy opens a gap under low mandibles. SpecView writes its
# own bob first. Keep that value, including on a still or paused frame.
func _float_stone() -> void:
	if stone.position.y != _placed_y:
		_rest_y = stone.position.y
	var support := 0.110 if _bed.jaw else 0.013
	var rise := 0.019*_charge + 0.042*_cast.rupture + 0.005*_beat
	var buoyancy := smoothstep(0.0,0.84,seconds-_rise_at)
	if _cast.active:
		buoyancy *= 1.0-smoothstep(2.07,4.01,_cast.surge.x-_cast.surge.y)
	stone.position.y = _rest_y+reach*(support+rise)*buoyancy
	_placed_y = stone.position.y


func advance(dt: float) -> void:
	rim -= Reveal.CARD_PAD*0.5
	if is_instance_valid(_rim_node) and not _had_rim and _rim_node.visible:
		_had_rim = true
		_rim_node.visible = false
	_sound.listen(_audible())
	_boost = move_toward(_boost,0.0,dt*1.14)
	_float_stone()
	var local := stone.global_transform.affine_inverse()
	var axes := local.basis*cam.global_basis
	var feed := 0.0
	if not _cast.active:
		_charge = minf(1.0,_charge+dt*0.047)
		feed = _pendants(dt,axes)
	if _cast.active:
		_mouth = _outlet(_cast.vent)-Vector2(0,7)
		_cast.step(self,dt,_mouth,_panel,_ash,_sound)
		var t := _cast.surge.x
		feed = _cast.rupture
		_charge = 1.0-smoothstep(0.19,_cast.surge.y+0.89,t)
		if t-_cast.surge.y>=Cast.FINISH:
			_reset()
	_breath += dt*(0.49+0.78*_charge*_charge)
	if _breath>=1.0:
		_breath -= 1.0
		if _charge>0.42 and not _cast.active:
			_sound.strike("heart_lub",-30.0+11.0*_charge,0.42+0.25*_charge)
	_beat = pulse(_breath,0.0,0.17,0.22,0.74)*_charge
	var light := 0.36+0.34*_charge+0.15*_beat+0.19*feed+0.36*_boost+0.31*_cast.rupture
	_heat = minf(1.0,light+0.057*sin(2.54*seconds))*smoothstep(0.0,0.57,seconds)
	_bed.fire(local,_vent,seconds,_heat,maxf(feed,_boost),_charge,_beat,_cast.rupture)
	_sound.bed(_heat,_charge,_cast.rupture)
	_hearth = project(_bed.bed.get_center())
	_ash.step(dt,_hearth,width*0.19,_heat,rim)
	var response := smoothstep(0.12,0.65,_charge)
	var title := minf(1.0,(0.18*_charge+0.29*_beat)*response+0.54*_boost+0.81*_cast.rupture)
	_panel.respond(self,_blows,_cast.surge,_cast.course,title)
	# The case stays red-hot for as long as the card is open, more so as the
	# pressure climbs. A new casting comes out of the mould at half its heat.
	var fresh := _cast.active and _cast.surge.x-_cast.surge.y>1.6
	var target := 0.50 if fresh else 0.80+0.20*_charge
	_glow_case = move_toward(_glow_case,target,dt*(0.62 if fresh or seconds<2.0 else 0.17))
	_update_layers()


func _show(layer: Node2D, shown: bool) -> void:
	layer.visible = shown
	if shown:
		layer.queue_redraw()


func _update_layers() -> void:
	var frame := Vector4(width,card.size.y,rim,Reveal.CARD_R)
	if _box != frame:
		_box = frame
		var tl := point(view,Vector2.ZERO)
		_field.metal.set_shader_parameter("window_box",Vector4(tl.x,tl.y,view.size.x,view.size.y))
		for mat: ShaderMaterial in [_field.metal,_field.spill,_field.fall]:
			mat.set_shader_parameter("frame",frame)
	_field.metal.set_shader_parameter("glow",_glow_case)
	var t := _cast.surge.x
	var wet := seconds-_landed<LIFE or t>=0.0
	var stream := _cast.active and t>Cast.OPEN and t<_cast.surge.y+0.53
	for mat: ShaderMaterial in [_field.metal,_field.spill,_field.fall]:
		mat.set_shader_parameter("phase",seconds)
		mat.set_shader_parameter("surge",_cast.surge)
		mat.set_shader_parameter("course",_cast.course)
		mat.set_shader_parameter("blows",_blows)
	if _falling:
		_field.fall.set_shader_parameter("drops",_tips)
		_field.fall.set_shader_parameter("roots",_roots)
	if stream:
		_field.fall.set_shader_parameter("nozzle",_cast.nozzle)
		_field.fall.set_shader_parameter("split",_cast.split)
	var beads := _cast.beads
	var gold := beads[0].z>0.0 or beads[1].z>0.0
	var edge := beads[2].z>0.0 or beads[3].z>0.0
	if gold or edge:
		_field.fall.set_shader_parameter("hinges",_cast.hinges)
		_field.fall.set_shader_parameter("beads",beads)
	if wet or gold or _ash.fallen>0:
		var xform := info.get_global_transform().affine_inverse()*get_global_transform()
		_under.transform = xform
		_gold.transform = xform
		_scale.transform = xform
	if wet:
		_field.spill.set_shader_parameter("scars",_marks)
		var left := width
		var right := 0.0
		var depth := 22.0
		for mark in _marks:
			if mark.z<0.1 or seconds-mark.y>LIFE:
				continue
			var w := mark.z*5.25+15.0
			left = minf(left,mark.x-w)
			right = maxf(right,mark.x+w)
			depth = maxf(depth,mark.z*6.51+17.0)
		if t>=0.0:
			left = -10.0
			right = width+10.0
			depth = 126.0
		_stain = Rect2(left,rim,right-left,depth)
	_show(_under,wet)
	_show(_pool,wet)
	_show(_gold,gold)
	_show(_jet,_falling or stream or edge)
	_show(_light,_heat>0.01)
	_show(_spray,_ash.airborne())
	_show(_scale,_ash.fallen>0)


# These are the same rectangle draws Spec._warm_cards makes on the splash.
# Pass the small selector in a spare colour channel to avoid a new graphics
# pipeline on the first frame and on the first splash.
func paint() -> void:
	var h := card.size.y
	if _heat>0.34:
		var air := Rect2(_hearth-Vector2(127,122),Vector2(254,165))
		var strength := smoothstep(0.34,1.0,_heat)
		draw_rect(air,Color(strength,_cast.rupture,1))
	draw_rect(Rect2(-24,-14,width+48,41),Color.BLACK)
	draw_rect(Rect2(-24,h-27,width+48,61),Color.BLACK)
	draw_rect(Rect2(-24,27,51,h-54),Color.BLACK)
	draw_rect(Rect2(width-27,27,51,h-54),Color.BLACK)
	draw_rect(Rect2(27,rim-18,width-54,64),Color.BLACK)
	for item in _panel.keys:
		if item.light<0.02 or not is_instance_valid(item.node):
			continue
		var b := item.node
		draw_set_transform(point(b),b.rotation,b.scale)
		var side := 0.62 if item.at.x<width*0.5 else 0.38
		draw_rect(Rect2(-81,-30,162,60),Color(item.light,item.sweep,side))
		draw_set_transform(Vector2.ZERO)


func _underlay() -> void:
	_under.draw_rect(Rect2(_stain.position+Vector2(0,2.5),_stain.size),Color.WHITE)


func _surface() -> void:
	var surge := _cast.surge.x>=0.0
	var low := 34.0 if surge else 12.0
	var high := 53.0 if surge or seconds-_landed<0.52 else 27.0
	_pool.draw_rect(Rect2(_stain.position.x,rim-high,_stain.size.x,high+low),Color.BLACK)


func _strand(layer: Node2D, kind: int, pin: Vector2, d: Vector4) -> void:
	if d.z<0.05:
		return
	var end := Vector2(d.x,d.y)
	var start := pin if d.w<0.16 else end
	var rect := Rect2(start,Vector2.ZERO).expand(end)
	var box_2d := rect.grow_individual(19.0+d.z,19.0+1.6*d.z,19.0+d.z,19.0+1.68*d.z)
	layer.draw_rect(box_2d,Color(kind*0.1,1,1))


func _golden_drops() -> void:
	for i in 2:
		_strand(_gold,5+i,_cast.hinges[i],_cast.beads[i])


func _fall() -> void:
	if _falling:
		for i in _drops.size():
			_strand(_jet,i,_roots[i],_tips[i])
	if _cast.active:
		if _cast.nozzle.z>0.0 and _cast.nozzle.w<1.0:
			var start := minf(_mouth.x,_cast.course.y)
			var end := maxf(_mouth.x,_cast.course.y)
			var pour := Rect2(start-71.0,_mouth.y-42,end-start+142.0,rim-_mouth.y+73.0)
			_jet.draw_rect(pour,Color(0.4,1,1))
		for i in range(2,4):
			_strand(_jet,5+i,_cast.hinges[i],_cast.beads[i])


func _glow(p: Vector2, extent: Vector2, energy: float, gold := 0.0) -> void:
	if energy>0.004:
		_light.draw_rect(Rect2(p-extent,2.0*extent),Color(1,gold,0,energy))


func _reflected_light() -> void:
	var bed := _hearth
	_glow(bed,Vector2(166,125),_heat*(0.107+0.12*_beat))
	if _boost>0.01:
		_glow(bed,Vector2(137,105),_boost*0.27,0.42)
	if _falling:
		for d in _drops:
			if d.done or d.age<0.0:
				continue
			var amount := smoothstep(0.0,d.grow*0.51,d.age)*d.radius/11.0
			_glow(d.tip,Vector2(45,42),amount*0.31)
			var reflected := 1.0-smoothstep(0.0,66.0,rim-d.tip.y)
			_glow(Vector2(d.tip.x,rim),Vector2(46,15),amount*0.52*reflected)
	for mark in _blows:
		if mark.z<=0.0 or seconds-mark.y>2.76:
			continue
		var t := seconds-mark.y
		var k := mark.z/11.0
		var p := Vector2(mark.x,rim)
		_glow(p,Vector2(104,48),k*0.32*(1.0-smoothstep(0.0,1.56,t)))
		_glow(p,Vector2(57,16),k*0.35*(1.0-smoothstep(0.04,2.76,t)))
	if _cast.active:
		var t := _cast.surge.x
		var sun := _cast.rupture
		var origin := Vector2(_cast.course.y,rim)
		_glow(_mouth,Vector2(123,103),0.23*sun)
		_glow(origin,Vector2(187,79),0.29*sun*smoothstep(-0.4,0.17,t))
		_glow(origin,Vector2(166,46),0.74*pulse(t,-0.05,0.09,0.15,0.57),0.52)
		for i in 4:
			var drop := _cast.beads[i]
			if drop.z>0.0:
				_glow(Vector2(drop.x,drop.y),Vector2(28,27),0.29,1.0)


func _sparks() -> void:
	_ash.draw(_spray)


func _chips() -> void:
	_ash.draw(_scale,true)


func _exit_tree() -> void:
	if is_instance_valid(stone) and stone.position.y == _placed_y:
		stone.position.y = _rest_y
	_sound.listen(false)
	for layer in [_gold,_under,_scale]:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
	if _had_rim and is_instance_valid(_rim_node):
		_rim_node.visible = true
	super._exit_tree()
