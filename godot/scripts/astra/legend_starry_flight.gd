# The discharge has a single path. Heat, ejected mass, the point light
# and the moving stellar ribbon all use this clock in card coordinates.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Lights := preload("res://scripts/astra/legend_starry_lights.gd")
const CREST := .658
const BANK := 1.476
const DIVE := 2.292
const TRAIL := .576
const STATIONS := 48
const ACROSS := 9
const SPARKS := 224
var _seed: int
var _plasma: Texture2D
var _spine := PackedVector4Array()
var _emissions := PackedVector4Array()
var _spalls := PackedVector4Array()
var _stream := ShaderMaterial.new()
var _ore := ShaderMaterial.new()
var _glints := ShaderMaterial.new()
var _wake: MeshInstance2D
var _cloud: MeshInstance2D
var _stones: Node2D
var _ribbon: ArrayMesh
var _batch: ArrayMesh
var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _side := 1.
var _lift := Vector2.ZERO
var _rising := Vector2.ZERO
var _crest := Vector2.ZERO
var _peak := Vector2.ZERO
var _falling := Vector2.ZERO
var _bank := Vector2.ZERO
var _plunge := Vector2.ZERO
var _through := Vector2.ZERO
var _time := -10.
var _size := .0
var _turn := .0
var _at := Vector2.ZERO
var _impact := Vector2.ZERO
var _origins := PackedVector4Array()


func read(number: int) -> void:
	_seed = number
	_plasma = Keep.res("res://assets/astra/starry/plasma.png")


func _mesh(points: PackedVector2Array, uv: PackedVector2Array, indices: PackedInt32Array,
		inks := PackedColorArray()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	if not inks.is_empty():
		arrays[Mesh.ARRAY_COLOR] = inks
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


func _tail() -> ArrayMesh:
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	_spine.resize(STATIONS)
	for i in STATIONS:
		var s := float(i)/(STATIONS-1)
		for k in ACROSS:
			var q := float(k)/(ACROSS-1)
			xy.append(Vector2(350.*s,515.*q))
			uv.append(Vector2(s,2.*q-1.))
			if i<STATIONS-1 and k<ACROSS-1:
				var j := i*ACROSS+k
				index.append_array([j,j+1,j+ACROSS,j+ACROSS,j+1,j+ACROSS+1])
	return _mesh(xy,uv,index)


func _dust(rng: RandomNumberGenerator) -> ArrayMesh:
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var colors := PackedColorArray()
	for i in SPARKS:
		var t := rng.randf_range(.032,DIVE-.01)
		var lifetime := rng.randf_range(.24,.74)
		var angle := rng.randf_range(-1.,1.)
		var speed := rng.randf_range(41.,213.)
		if i<28:
			t = rng.randf_range(.0,.096)
			speed = rng.randf_range(89.,369.)
		elif i>=SPARKS-49:
			t = DIVE+rng.randf_range(.0,.13)
			speed = rng.randf_range(69.,447.)
			lifetime *= 1.29
		var strength := rng.randf()
		var heat := rng.randf()
		_emissions.append(Vector4(t,speed,angle,strength))
		var ink := Color(.25*t,lifetime,strength,heat)
		var j := xy.size()
		for q: Vector2 in [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,1)]:
			uv.append(Vector2(i*2.+q.x,q.y))
			xy.append(Vector2(q.x*350.,250.+q.y*258.))
			colors.append(ink)
		index.append_array([j,j+1,j+2,j,j+2,j+3])
	return _mesh(xy,uv,index,colors)


func build() -> void:
	_stream.shader = preload("res://shaders/astra_night_tail.gdshader")
	_ore.shader = preload("res://shaders/astra_night_rock.gdshader")
	_glints.shader = preload("res://shaders/astra_night_sparks.gdshader")
	_ore.set_shader_parameter("plasma",_plasma)
	_stream.set_shader_parameter("plasma",_plasma)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed^0x26dcc
	var facets := PackedVector4Array()
	for i in 22:
		var z := (i+.5)/11.-1.
		var r := sqrt(maxf(.0,1.-z*z))
		var edge := Vector2.from_angle(2.399963*i)*r
		facets.append(Vector4(edge.x,edge.y,z,rng.randf_range(.69,.972)))
	_ore.set_shader_parameter("facets",facets)
	_ribbon = _tail()
	_batch = _dust(rng)
	for i in 22:
		var t := .173+i*.146 if i<15 else DIVE+(i-15)*.01
		var sign_x := -1. if i%2 else 1.
		_spalls.append(Vector4(t,rng.randf_range(.55,1.),rng.randf_range(.198,.417),
			sign_x*rng.randf_range(66.,153.)))


func _effect(parent: Node, mesh: ArrayMesh, mat: Material) -> MeshInstance2D:
	var layer := MeshInstance2D.new()
	layer.visible = false
	layer.mesh = mesh
	layer.material = mat
	parent.add_child(layer)
	return layer


func setup(stage: Stage) -> void:
	_wake = _effect(stage,_ribbon,_stream)
	_cloud = _effect(stage,_batch,_glints)
	_stones = Node2D.new()
	_stones.visible = false
	_stones.material = _ore
	_stones.draw.connect(_pieces)
	stage.add_child(_stones)


# C1 joins. Freeze the control points at detachment. Reuse them for
# every ribbon station and every fragment, including the initial spray.
func _plot() -> void:
	var x := 175.+(_a.x-175.)*_side
	var top := clampf(134.+.56*(x-152.),104.,205.)
	_crest = Vector2(175.+(top-175.)*_side,-6.-clampf(.37*(132.-_a.y),.0,29.))
	_bank = Vector2(175.+174.*_side,156.)
	var high := Vector2(354.*_side,-16.)
	var drop := Vector2(-4.*_side,437.)
	_lift = _a+Vector2(-clampf((x-65.)*.78,-14.,93.)*_side,-maxf(_a.y*.26,35.))
	_rising = _crest-high*(CREST/3.)
	_peak = _crest+high*((BANK-CREST)/3.)
	_falling = _bank-drop*((BANK-CREST)/3.)
	_plunge = _bank+drop*((DIVE-BANK)/3.)
	_through = _b+Vector2(_side*149.,-74.)


func _path(t: float) -> Vector2:
	if t<CREST:
		return _a.bezier_interpolate(_lift,_rising,_crest,maxf(.0,t/CREST))
	if t<BANK:
		return _crest.bezier_interpolate(_peak,_falling,_bank,(t-CREST)/(BANK-CREST))
	return _bank.bezier_interpolate(_plunge,_through,_b,minf(1.,(t-BANK)/(DIVE-BANK)))


func _course(t: float) -> Vector2:
	var v := _path(t+.002)-_path(t-.002)
	return v/maxf(.0001,v.length())


func _radius(t: float) -> float:
	var exit := smoothstep(-.018,.126,t)
	var sweep := Stage.pulse(t,.47,1.43,1.77,DIVE+.047)
	var fall := 1.-.27*smoothstep(DIVE-.21,DIVE,t)
	return (10.4+10.76*sweep)*exit*fall


func _spray(t: float, angle: float, speed: float, size: float) -> Vector4:
	var pos := _path(t)
	var axis := _course(minf(t,DIVE))
	var jet: Vector2
	if t>=DIVE:
		jet = Vector2.from_angle(PI*angle)*speed
		jet.y = jet.y*.86-66.
	elif t<=.1:
		jet = Vector2.from_angle(PI*angle)*speed+axis*24.
	else:
		pos += axis.orthogonal()*signf(angle)*_radius(t)*.67
		jet = axis.orthogonal()*(angle*speed*1.52)+axis*(19.+size*151.)
	return Vector4(pos.x,pos.y,jet.x,jet.y)


func _release() -> void:
	var launches := PackedVector4Array()
	for q in _emissions:
		launches.append(_spray(q.x,q.z,q.y,q.w))
	_glints.set_shader_parameter("ejection",launches)
	_origins.clear()
	for chip in _spalls:
		_origins.append(_spray(chip.x,chip.w/153.,161.*chip.y,chip.y))
	_impact = _course(DIVE)


func _streamline() -> void:
	var age := maxf(.0,_time-DIVE)
	var strength := 1.-smoothstep(.0,.33,age)
	var begin := maxf(.0,_time-TRAIL)
	var head := minf(_time,DIVE)
	for i in STATIONS:
		var s := i/float(STATIONS-1)
		var t := lerpf(head,begin,s)
		var p := _path(t)
		var past := p-_path(t-.009)
		var ahead := _path(t+.009)-p
		var chord := past+ahead
		var length := chord.length()
		var up := chord.orthogonal()/maxf(length,.0001)
		var u := (_time-t)/TRAIL
		var w := (11.+_radius(t)*1.84)*(.72+.61*smoothstep(.0,.53,u))
		w *= 1.-.54*smoothstep(.57,1.,u)
		# A wide ribbon folds onto itself on a tight corner. Limit the
		# width smoothly with the circumradius of each triplet of samples.
		var area := absf(past.cross(ahead))
		if area>.0001:
			var r := .5*past.length()*ahead.length()*length/area
			w = w*r/sqrt(w*w+r*r)
		up *= w
		_spine[i] = Vector4(p.x,p.y,up.x,up.y)
	_stream.set_shader_parameter("spine",_spine)
	_stream.set_shader_parameter("clock",Vector4(_time,age/TRAIL,(head-begin)/TRAIL,strength))


func advance(start: Vector2, end: Vector2, direction: float, t: float) -> Vector4:
	_a = start
	_b = end
	_side = direction
	if t>=.0 and _time<.0:
		_plot()
		_release()
	_time = t
	var aftermath := t-DIVE
	_at = _path(t) if t>=.0 else _a
	_size = _radius(t)
	_turn = _course(t).angle() if t>=.0 and t<DIVE else .0
	_wake.visible = t>.0 and aftermath<.39
	_cloud.visible = t>=.0 and aftermath<1.12
	_stones.visible = t>=.0 and aftermath<.82
	if _wake.visible:
		_streamline()
	if _cloud.visible:
		_glints.set_shader_parameter("time_s",t)
	if _stones.visible:
		_ore.set_shader_parameter("time_s",t)
		_stones.queue_redraw()
	var hot := Stage.pulse(t,-.164,.018,DIVE,DIVE+.50)
	var energy := hot*(.92+.137*_size/16.+.048*sin(t*24.))
	energy += .42*Stage.pulse(aftermath,-.04,.0,.024,.195)
	var z := 97.+41.*Stage.pulse(t,.32,1.15,1.6,DIVE)-23.*smoothstep(2.,DIVE,t)
	return Vector4(_at.x,_at.y,z,energy)


func _piece(p: Vector2, r: float, turn: float, seed_v: float, amount: float, chip: bool) -> void:
	if amount<.006 or r<.17:
		return
	var xy := Vector2(1.,.761 if chip else 1.)*r*1.69
	_stones.draw_set_transform(p,turn)
	_stones.draw_rect(Rect2(-xy,xy*2.), Color(1. if chip else .0,seed_v,amount,amount))


func _pieces() -> void:
	for i in _spalls.size():
		var chip := _spalls[i]
		var t := _time-chip.x
		var life := chip.y*.73
		if t<.0 or t>life:
			continue
		var a := chip.w/153.
		var velocity := _origins[i]
		var p := Vector2(velocity.x,velocity.y)
		var v := Vector2(velocity.z,velocity.w)
		p += v*((1.-exp(-1.68*t))/1.68)+Vector2(0.,177.*t*t)
		var burn := 1.-smoothstep(.24,1.,t/life)
		if chip.x>=DIVE:
			burn *= smoothstep(.0,.109,t)
		var size := 12.6 if chip.x>=DIVE else _radius(chip.x)
		_piece(p,chip.z*size*(.32+.68*burn),v.angle()+a*t*6.,chip.y,burn,true)
	if _time<DIVE:
		_piece(_at,_size,_turn,.5,1.,false)


func paint(n: Node2D) -> void:
	var t := _time
	var age := t-DIVE
	var bloom := Stage.pulse(t,-.83,-.076,.018,.261)
	var peel := Stage.pulse(t,-.067,.01,.037,.27)
	if bloom>.0:
		Lights.flare(n,_a,Vector2.ONE*(24.+37.*bloom),.33,bloom*.74,.0,.0,.14)
		Lights.flare(n,_a,Vector2(174.,17.),.53,bloom*.62,.6)
		Lights.flare(n,_a,Vector2.ONE*87.,.21,bloom*.225,1.)
		for i in 11:
			var u := clampf((t+.91-i*.026)*1.31,.0,1.)
			var offset := Vector2.from_angle(i*2.39+u*.44)*(.0 if t>.0 else (1.-u)*(38.+i*5.7))
			Lights.flare(n,_a+offset,Vector2.ONE*(6.+.42*i),.27,bloom*.71*(1.-u))
	if peel>.0:
		Lights.flare(n,_a,Vector2.ONE*(23.+101.*maxf(.0,t)*2.),.73,peel,.8)
		Lights.flare(n,_a,Vector2(81.,72.),.76,peel*.55,1.)
	if t>=.0 and age<.0:
		Lights.flare(n,_at,Vector2(6.24,4.52)*_size,.85,.47,1.,.0,_turn)
		var nose := _at+Vector2.from_angle(_turn)*_size
		Lights.flare(n,nose,Vector2(42.,7.),.72,.44,.6,.0,_turn+PI*.5)
	if age>=.0:
		var flash := exp(-13.1*age)
		var ring := Stage.pulse(age,.0,.069,.086,.51)
		Lights.flare(n,_b,Vector2(79.,62.),.92,flash*.66,1.)
		Lights.flare(n,_b,Vector2(173.,15.),.79,flash*.91,.6)
		Lights.flare(n,_b,Vector2(57.,49.),.27,flash,.0,.0,.142)
		Lights.flare(n,_b,Vector2(79.,14.),.52,flash*.81,.6,.0,_impact.angle())
		Lights.flare(n,_b,Vector2(1.,.74)*(14.+183.*age),.78,ring*.84,.8)
