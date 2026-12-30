# Project the five flexing claws over the brass, then cut the *actual*
# engraving below. The copy only contains the lit portion of this card.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const DEPTH := 6.84
const SPEED := 737.0
const EDGE := 5.0

var root: Node2D
var lip := 0.0
var height := 0.0
var _panel := ShaderMaterial.new()
var _fur := ShaderMaterial.new()
var _brass := ShaderMaterial.new()
var _rim: Control
var _finish: Material
var _copy: BackBufferCopy
var _glass: Node2D
var _paw: Node2D
var _area := Rect2()
var _side := Rect2()
var _reach := Rect2()
var _cells: Array[Control] = []
var _shaken := false


func build() -> void:
	_panel.shader = preload("res://shaders/astra_cave_rake.gdshader")
	_fur.shader = preload("res://shaders/astra_cave_paw.gdshader")
	_brass.shader = preload("res://shaders/astra_cave_brass.gdshader")


func setup(stage: Stage) -> void:
	_rim = stage.card.get_node_or_null("InfoRim")
	if _rim:
		_finish = _rim.material
	root = Node2D.new()
	root.name = "Claws"
	stage.add_child(root)
	_copy = BackBufferCopy.new()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	root.add_child(_copy)
	_glass = Node2D.new()
	_glass.material = _panel
	_glass.draw.connect(_incision)
	root.add_child(_glass)
	_fur.set_shader_parameter("strike",Keep.res("res://assets/astra/den/strike.png"))
	_paw = Node2D.new()
	_paw.material = _fur
	_paw.draw.connect(_arm)
	_paw.visible = false
	root.add_child(_paw)
	var row := stage.price.get_parent().get_parent()
	for cell in row.get_children():
		if cell is VBoxContainer:
			_cells.append(cell)
	for label in stage.box.find_children("*","Label",true,false):
		if label.has_meta("chip") and label.is_visible_in_tree() and not label.is_queued_for_deletion():
			_cells.append(label as Control)


func _incision() -> void:
	_glass.draw_rect(_area,Color.WHITE)
	if _side.has_area():
		_glass.draw_rect(_side,Color.WHITE)


func _arm() -> void:
	_paw.draw_rect(_reach,Color.WHITE)


func restore() -> void:
	if is_instance_valid(_rim) and _rim.material==_brass:
		_rim.material = _finish


# Bearing of the middle nail, in points, from the left (or mirrored).
# Distance below the lip is negative while the wrist is clearing the frame.
static func bearing(width: float, y: float) -> float:
	return width*0.854-0.40*y-y*y*(0.00375 if y>0.0 else -0.00158)


static func rake_x(width: float, y: float, nail: float, side: float) -> float:
	var x := bearing(width,y)+nail*(23.5+0.026*y)
	return x if side>0.0 else width-x


func _sweep(w: float, t: float, side: float) -> void:
	_paw.visible = t>=-0.634 and t<0.585
	if not _paw.visible:
		return
	var wind := smoothstep(-0.634,-0.23,t)
	var hit := smoothstep(-0.154,0.0,t)
	var fall := smoothstep(0.171,0.585,t)
	var y := lerpf(-79.0,-160.0,wind)
	y = lerpf(y,t*SPEED,smoothstep(-0.231,-0.103,t))
	y -= 237.0*fall
	var x := lerpf(w*0.695,w*0.807,wind)
	x = lerpf(x,bearing(w,clampf(y,-54.0,179.0)),smoothstep(-0.228,-0.053,t))
	x -= 82.0*fall
	var frame := 5.0*wind+2.35*hit+2.71*smoothstep(0.0,0.225,t)+4.94*fall
	var angle := lerpf(-0.434,-0.071,wind)+hit*0.288+0.48*smoothstep(-0.02,0.267,t)+0.484*fall
	var amount := Stage.pulse(t,-0.634,-0.29,0.25,0.558)
	var flash := Stage.pulse(t,-0.108,-0.003,0.078,0.256)
	var breadth := 166.0*(0.619+0.31*wind+0.086*hit+0.125*fall)
	var tip := Vector2(x if side>0.0 else w-x,y)
	var dir := Vector2(cos(angle),sin(angle))
	var arm := tip+Vector2(side*dir.y,-dir.x)*breadth*0.564
	_reach = Rect2(arm-Vector2.ONE*breadth*0.982,Vector2.ONE*breadth*1.964)
	_fur.set_shader_parameter("pose",Vector4(tip.x,tip.y,breadth,side))
	_fur.set_shader_parameter("turn",Vector4(dir.x,dir.y,frame,amount))
	_fur.set_shader_parameter("fire",Vector2(0.14+0.26*wind+hit*0.67,flash))
	_paw.queue_redraw()


func _recoil(stage: Stage, t: float, side: float) -> void:
	if t<0.0 or t>1.91:
		if _shaken:
			stage.release_all()
			_shaken = false
		return
	_shaken = true
	var bounce := exp(-7.73*t)
	var kick := sin(48.0*t)*bounce
	var twist := sin(34.0*t)*bounce*side
	var slide := Stage.pulse(t,0.0,0.066,0.115,0.34)
	stage.pose(stage.card,Vector2(-3.64*side,5.25)*kick+Vector2(0.0,2.13)*slide,Vector2.ONE,0.026*twist)
	stage.pose(stage.title_label,Vector2(2.45*twist,-3.22*kick),Vector2.ONE,0.008*twist,
			Color.WHITE.lerp(Color(1.0,0.74,0.53),slide))
	for item in _cells:
		if not is_instance_valid(item):
			continue
		var point := stage.point(item)
		var below := point.y-lip
		var delay := maxf(0.0,below/SPEED)
		var age := t-delay
		if age<=0.0:
			continue
		var dx := point.x-rake_x(stage.width,below,0.0,side)
		var near := 1.0-smoothstep(27.0,101.0+item.size.x*0.23,absf(dx))
		var split := Stage.pulse(age,0.0,0.12,0.86,1.58)*near
		var jolt := sin(31.3*age)*exp(-6.19*age)
		var shift := Vector2(-1.78*side,2.55)*split+Vector2(dx*0.011,3.8)*jolt
		if item==stage.price.get_parent():
			var gleam := Stage.pulse(age,0.02,0.23,0.31,0.74)
			stage.pose(stage.price,Vector2(0.,-2.25*gleam),Vector2.ONE*(1.+.087*gleam),0.,
					Color.WHITE.lerp(Color(1.29,1.12,.87),gleam))
		stage.pose(item,shift,Vector2.ONE,side*(0.027*split+0.044*jolt),
				Color.WHITE.lerp(Color(1.09,0.854,0.609),split))


func advance(stage: Stage, visit: Visit, lamps: Vector2) -> void:
	root.visible = true
	lip = stage.rim-EDGE
	root.position.y = lip
	height = stage.card.size.y-lip
	var w := stage.width
	var t := visit.mark
	var side := visit.raking
	if visit.swing>=-0.206 and visit.swing<0.0:
		t = visit.swing
		side = visit.side
	_recoil(stage,t,side)
	_sweep(w,visit.swing,visit.side)
	var damage := t<DEPTH
	var top := -9.0 if damage else 49.0
	var a := Rect2(-4.0,top,w+8.0,height-top-8.0)
	var b := Rect2(w-9.0 if side>0.0 else 0.0,-154.0,9.0,145.0) if damage else Rect2()
	if a!=_area or b!=_side:
		_area = a
		_side = b
		_copy.rect = (_area.merge(_side) if damage else _area).grow(16.0)
		_glass.queue_redraw()
	var tr := stage.get_global_transform_with_canvas()
	var screen := stage.get_viewport_rect().size
	var u := tr.x/screen
	var v := tr.y/screen
	_panel.set_shader_parameter("axes",Vector4(u.x,u.y,v.x,v.y))
	var hit := Vector4(t,side,w,height)
	var light := Vector3(lamps.x,lamps.y,stage.seconds)
	_panel.set_shader_parameter("hit",hit)
	_panel.set_shader_parameter("light",light)
	if damage and is_instance_valid(_rim):
		_brass.set_shader_parameter("hit",hit)
		_brass.set_shader_parameter("light",light)
		if _rim.material==_finish:
			_rim.material = _brass
	else:
		restore()
