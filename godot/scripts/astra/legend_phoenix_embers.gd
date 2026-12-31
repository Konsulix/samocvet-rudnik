# A single 2D batch. Write each birth once; heat, drag and gravity move
# it on the GPU. Wing fragments use the skeleton in a separate 3D batch.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Skull := preload("res://scripts/astra/legend_phoenix_skull.gd")
const LIMIT := 640
var _rng := RandomNumberGenerator.new()
var _batch := MultiMesh.new()
var _cinders := ShaderMaterial.new()
var _air := ShaderMaterial.new()
var _layer: MultiMeshInstance2D
var _cursor := 0
var _points := 0.
var _quills := 0.
var _brush := Vector2.ZERO
var _last := -20.
var _smoke := Vector4.ZERO
var _flame := Vector4.ZERO
var _light := Vector4.ZERO


func build(field: Texture3D, number: int) -> void:
	_rng.seed = number^0x411d
	_cinders.shader = preload("res://shaders/astra_pyre_spark.gdshader")
	_air.shader = preload("res://shaders/astra_pyre_air.gdshader")
	_air.set_shader_parameter("coals",field)
	var leaf := QuadMesh.new()
	leaf.size = Vector2.ONE*2.
	_batch.mesh = leaf
	_batch.transform_format = MultiMesh.TRANSFORM_2D
	_batch.use_custom_data = true
	_batch.use_colors = true
	_batch.instance_count = LIMIT
	_batch.visible_instance_count = 0
	_batch.custom_aabb = AABB(Vector3(-300.,-360.,-.5),Vector3(950.,1340.,1.))


func prepare(stage: Stage) -> void:
	_layer = MultiMeshInstance2D.new()
	_layer.material = _cinders
	_layer.multimesh = _batch
	stage.add_child(_layer)
	stage.material = _air


func _drop(at: Vector2, v: Vector2, seconds: float, power: float, ash := false) -> void:
	var size := _rng.randf()
	var life := _rng.randf_range(.52,1.63) if ash else _rng.randf_range(.44,1.48)
	var data := Color(_rng.randf(),size*size,power,1. if ash else .25)
	_batch.set_instance_transform_2d(_cursor,Transform2D(0.,at))
	_batch.set_instance_custom_data(_cursor,Color(v.x,v.y,seconds,life))
	_batch.set_instance_color(_cursor,data)
	if _cursor>=_batch.visible_instance_count:
		_batch.visible_instance_count = _cursor+1
	_cursor = (_cursor+1)%LIMIT


func kindle(p: Vector2, seconds: float) -> void:
	var count := 8 if seconds-_last>.21 else 2
	_last = seconds
	_brush = p
	for i in count:
		var v := Vector2(_rng.randf_range(-69.,69.),_rng.randf_range(-169.,-40.))
		_drop(p+Vector2(_rng.randf_range(-7.,7.),0.),v,seconds,.84)


func _on_feathers(stage: Stage) -> Vector2:
	var f := _rng.randf()
	var x := _rng.randf_range(3.,stage.width-3.)
	if f<.17:
		return Vector2(x,6.)
	if f<.39:
		return Vector2(x,stage.rim-4.)
	if f<.62:
		return Vector2(x,_rng.randf_range(stage.rim,stage.card.size.y))
	return Vector2(5. if _rng.randf()<.5 else stage.width-5.,_rng.randf_range(4.,stage.card.size.y))


func advance(stage: Stage, head: Skull, front: Vector4, rhythm: Vector4, heat: Vector4, dt: float) -> void:
	var now := rhythm.x
	var t := rhythm.y
	var awake := 1.-Stage.pulse(t,-.01,1.4,6.52,8.76)
	var fresh := Stage.pulse(t,.0,.22,.79,1.56)
	var flicker := Stage.pulse(t,6.72,7.27,7.53,8.58)
	var glow := 1.-smoothstep(.0,.85,now-_last)
	var hot := maxf(fresh,flicker*.56)
	_quills += dt*(2.3+(15.+13.*rhythm.z)*awake+126.*hot)
	while _quills>=1.:
		_quills -= 1.
		var p := head.neck
		if _rng.randf()<.48*awake*(1.-hot):
			p = _on_feathers(stage)
		else:
			var base := head.orbit
			var lift := Vector3(_rng.randf_range(-.133,.133),_rng.randf_range(-.09,.16),_rng.randf_range(-.37,.029))
			p = head.project(stage,Vector3(0.,base.y,base.z)+lift)
			if not Rect2(4.,44.,stage.width-8.,stage.rim-38.).has_point(p):
				continue
		var ash := _rng.randf()<.41*fresh
		var v := Vector2(_rng.randf_range(-28.,28.),_rng.randf_range(-81.,-36.))
		v += Vector2(_rng.randf_range(-167.,167.),_rng.randf_range(-138.,57.))*hot
		_drop(p,v,now,.33+.63*hot,ash)
	if front.z>1. and (t<2.66 or t>5.):
		var radius := front.z
		_points += dt*minf(1080.,4.15*radius)
		var origin := Vector2(front.x,front.y)
		var area := Rect2(Vector2.ZERO,stage.card.size).grow(3.)
		var outward := t<3.
		while _points>=1.:
			_points -= 1.
			var dir := Vector2.from_angle(_rng.randf()*TAU)
			var pos := origin+dir*(radius+_rng.randf_range(-14.,14.))
			if not area.has_point(pos):
				continue
			var ash := _rng.randf()<(.28 if outward else .11)
			var v := dir*_rng.randf_range(8.,128.)*(1. if outward else -.94)
			v += Vector2(_rng.randf_range(-37.,37.),_rng.randf_range(-155.,-41.))
			_drop(pos,v,now,_rng.randf_range(.46,1.),ash)
	_cinders.set_shader_parameter("now",now)
	var centre := head.centre
	var span := clampf(head.scale_pt/188.,.79,1.86)
	_smoke = Vector4(head.brow.x,head.brow.y,span,Stage.pulse(t,.47,1.73,3.54,4.76))
	_flame = Vector4(_brush.x,_brush.y,now-_last,glow)
	_light = Vector4(centre.x,centre.y,span,.46*heat.y+.109*rhythm.w)
	if _smoke.w+_flame.w+_light.w>0.:
		_air.set_shader_parameter("rhythm",rhythm)
		_air.set_shader_parameter("smoke",_smoke)
		_air.set_shader_parameter("brush",_flame)
		_air.set_shader_parameter("rim",stage.rim)
		_air.set_shader_parameter("light",_light)


func paint(stage: Stage) -> void:
	if _smoke.w>0.:
		var p := Vector2(_smoke.x,_smoke.y)
		stage.draw_rect(Rect2(p-Vector2(74.,167.)*_smoke.z,Vector2(148.,189.)*_smoke.z),Color.RED)
	if _light.w>0.:
		var p := Vector2(_light.x,_light.y)
		stage.draw_rect(Rect2(p-Vector2.ONE*115.*_light.z,Vector2.ONE*230.*_light.z),Color.GREEN)
	if _flame.w>0.:
		stage.draw_rect(Rect2(_brush-Vector2(38.,64.),Vector2(76.,88.)),Color.BLUE)
