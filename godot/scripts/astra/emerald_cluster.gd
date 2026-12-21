## Compose around the principal window. In each layout the first body
## carries the inclusion. All coordinates below are specimen coordinates.
extends RefCounted

const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Form := Recipe.Form
const Prism := preload("res://scripts/astra/emerald_prism.gd")
const Bed := preload("res://scripts/astra/emerald_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")

var plan: Recipe
var bed: Bed
var rng: RandomNumberGenerator
var bodies: Array[Prism]=[]
var glass := Batch.new()
var stage: int
var hand: float
var roots := []

func _init(recipe: Recipe, integrity: int) -> void:
    plan=recipe
    hand=plan.hand
    rng=Recipe.stream(plan.sd,0x6316ba)
    stage=0 if integrity>=88 else (1 if integrity>=70 else (2 if integrity>=50 else 3))
    if plan.form!=Form.FREE: bed=Bed.new(plan)
    match plan.form:
        Form.PILLAR: _pillar()
        Form.REEF: _reef()
        Form.SHEAF: _sheaf()
        Form.SLANT: _slant()
        Form.SECTION: _section()
        Form.SCROLL: _scroll()
        Form.CROSS: _cross()
        Form.TWIN: _twin()
        Form.SCEPTER: _scepter()
        Form.FREE: Floater.grow(rng,_add,_f(1.93,2.38),_f(0.421,0.65),rng.randi_range(0,3))
    if bed and plan.form!=Form.SCROLL and rng.randf()<0.68: _young()
    if bed: bed.collar(roots)
    for i in bodies.size(): bodies[i].emit(glass,i)

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _add(foot: Vector3, dir: Vector3, length: float, r: float, roll: float,
        double_end := false) -> void:
    var i := bodies.size()
    if i>=Prism.LIMIT: return
    var exposure := plan.wear
    if i>0: exposure=clampf(plan.wear*_f(0.65,1.22)+_f(0.11,0.37),0.17,0.97)
    var level := stage if i==0 else (maxi(0,stage-1) if r>0.20 else 0)
    if plan.form==Form.SCROLL and i>0:
        var protection := Recipe.stream(plan.sd,0x670c83+i*761).randf()
        level=maxi(0,level-int(protection<0.73)-int(protection<0.34))
    if i and r<0.17:
        # Weathered, interrupted ends on the youngest generation.
        level=int(exposure>0.40)+int(exposure>0.76)
    var shoulder := 0.37+0.14*plan.tint if plan.form==Form.SCEPTER and not i else 0.0
    var joint := Vector2.ZERO
    if plan.form==Form.SCROLL or (plan.form==Form.SCEPTER and i==1):
        joint=Vector2(0.18,1.0)
    if plan.form==Form.FREE and i==0: joint=Vector2(0.63,0.38)
    var gem := Prism.new(plan.sd ^ (0x963b49+i*6721),foot,dir,length,r,roll,
            exposure,level,double_end,shoulder,joint,plan.deposit=="druzy")
    bodies.append(gem)

func _root(x: float,z: float, lean: float, slope: float, length: float, radius: float,
        twist := INF) -> void:
    var p := bed.seat(x*hand,z)
    var axis := Vector3(lean*hand,1,slope+0.115).normalized()
    var buried := minf(0.37,radius*(_f(0.44,0.70)+0.57*(1.0-axis.y)))
    if radius>0.16: roots.append([p,axis,radius])
    var roll := _f(-0.49,0.49) if is_inf(twist) else twist
    _add(p-axis*buried,axis,length+buried,radius,roll)

func _pillar() -> void:
    var r := _f(0.431,0.61)
    var height := _f(1.44,2.17)
    var angle := _f(-0.13,0.46)
    var x := -0.37*angle+_f(-0.13,0.13)
    _root(x,_f(-0.14,0.033),angle,_f(-0.13,0.29),height,r)
    if rng.randf()<0.77:
        var side := -1.0 if rng.randf()<0.61 else 1.0
        var px := x+side*r*_f(0.70,1.12)
        _root(px,_f(-0.16,0.26),angle+side*_f(0.22,0.71),_f(-0.18,0.38),
                height*_f(0.28,0.61),r*_f(0.35,0.66))
    if rng.randf()<0.46:
        _root(x+0.14,-0.36,angle-_f(0.15,0.37),-0.18,height*_f(0.66,0.94),r*_f(0.4,0.72))

func _reef() -> void:
    var tilt := _f(-0.17,0.37)
    var h := _f(1.44,1.91)
    var r := _f(0.35,0.49)
    _root(-0.21,0.04,tilt,_f(0.01,0.21),h,r)
    var count := rng.randi_range(3,6)
    for i in count:
        var side := -1.0 if i%2 else 1.0
        var d := 0.33+0.15*i+_f(-0.085,0.081)
        var x := -0.11+side*d*0.83
        var z := _f(-0.25,0.34)
        var small := clampf(0.94-0.13*i+_f(-0.22,0.048),0.26,0.9)
        _root(x,z,tilt+side*_f(-0.02,0.31),_f(-0.21,0.24),h*small,r*_f(0.37,0.84))

func _sheaf() -> void:
    var lean := _f(0.18,0.58)
    var h := _f(1.73,2.07)
    var r := _f(0.347,0.465)
    _root(-0.053,0.043,lean,_f(0.012,0.22),h,r)
    _root(-0.21,-0.13,-_f(0.38,0.81),_f(-0.19,0.14),h*_f(0.63,0.87),r*_f(0.55,0.84))
    for j in rng.randi_range(2,5):
        var side := -1.0 if j%2 else 1.0
        var spread := side*_f(0.9,1.98)
        _root(side*_f(0.12,0.43),_f(-0.33,0.34),spread,_f(-0.46,0.52),
                h*_f(0.39,0.73),r*_f(0.29,0.61))
    if rng.randf()<0.58: _root(-0.14,-0.33,-0.12,-0.20,h*0.73,r*0.43)

func _slant() -> void:
    var h := _f(1.64,2.22)
    var r := _f(0.34,0.462)
    _root(-0.55,0.03,_f(0.93,2.27),_f(0.14,0.64),h,r)
    if rng.randf()<0.64:
        _root(-0.5,-0.22,_f(0.41,0.73),-_f(0.13,0.31),h*_f(0.57,0.91),r*_f(0.45,0.73))
    _root(-0.43,0.23,-_f(0.12,0.91),_f(0.0,0.48),h*_f(0.18,0.39),r*_f(0.4,0.59))

func _section() -> void:
    # The chief termination tilts into the viewer's light. A thick back
    # edge and side shoots keep the section a rough natural specimen.
    var p := bed.seat(-0.09*hand,-0.21)
    var dir := Vector3(hand*_f(-0.34,0.44),_f(0.58,0.94),1).normalized()
    var h := _f(0.72,1.24)
    var r := _f(0.62,0.785)
    roots.append([p,dir,r])
    _add(p-dir*0.25,dir,h+0.25,r,_f(0,TAU))
    _root(-0.42,-0.27,-_f(0.3,0.91),_f(0.1,0.67),h*_f(0.7,1.13),r*_f(0.29,0.54))
    if rng.randf()<0.63:
        _root(0.4,-0.16,_f(0.37,0.87),0.66,h*_f(0.5,0.86),r*0.39)

func _scroll() -> void:
    # A single curved line of growth, with separate offset, intergrown
    # plates on the outside and a shrinking free termination turning in.
    var start := bed.seat(-0.54*hand,0)
    var h := _f(0.95,1.25)
    var r := _f(0.355,0.429)
    var base := start-Vector3.UP*0.22
    var axis := Vector3(-0.14*hand,1,0.06).normalized()
    roots.append([start,axis,r])
    _add(base,axis,h+0.39,r,_f(-0.48,0.48))
    var p := base+axis*(h+0.22)
    var count := rng.randi_range(11,13)
    var turn := _f(5.73,6.42)
    var twist := _f(-0.4,0.4)
    for j in range(1,count+1):
        var t := float(j)/count
        var a := turn*t-0.16
        var tangent := Vector3(hand*sin(a),cos(a),0.07+0.15*t).normalized()
        var step := turn/count*(0.848-0.63*t)
        var radius := r*(1.0-0.57*t)*_f(0.87,1.17)
        var delta := tangent*step
        _add(p-tangent*radius*0.51,tangent,step+radius*1.03,radius,twist+j*0.196,true)
        p+=delta
    _root(-0.32,0.21,0.45,0.13,h*0.44,r*0.59)

func _cross() -> void:
    var r := _f(0.29,0.391)
    var tilt := _f(0.58,0.89)
    var h := _f(1.87,2.14)
    _root(-0.61,0.13,tilt,_f(0.04,0.21),h,r)
    _root(0.55,-0.07,-tilt*_f(0.94,1.41),_f(-0.18,0.135),h*_f(0.82,1.08),r*_f(0.79,1.04))

func _twin() -> void:
    var r := _f(0.374,0.507)
    var tilt := _f(0.31,0.56)
    var h := _f(1.58,1.97)
    var roll := _f(-0.38,0.46)
    var slope := _f(0.025,0.26)
    _root(-0.061,0.071,tilt,slope,h,r,roll)
    _root(0.052,-0.082,-tilt,slope-0.096,h*_f(0.82,1.0),r*_f(0.78,1.0),-roll)
    if rng.randf()<0.38:
        _root(-0.28,0.18,-tilt-0.31,0.36,h*0.31,r*0.45)

func _scepter() -> void:
    var p := bed.seat(-0.14*hand,0.0)
    var dir := Vector3(hand*_f(-0.091,0.44),1.0,_f(0.08,0.29)).normalized()
    var roll := _f(-0.51,0.51)
    var h := _f(0.84,1.155)
    var r := _f(0.41,0.527)
    _add(p+dir*h,dir,_f(0.83,1.28),r,roll,true)
    var trunk := r*_f(0.47,0.64)
    _add(p-dir*0.20,dir,h+0.52,trunk,roll+0.057)
    roots.append([p,dir,trunk])
    if rng.randf()<0.82:
        _root(-0.32,0.08,-_f(0.44,0.84),0.07,h*0.68,r*0.39)

func _young() -> void:
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var axis := Vector3(side*_f(0.09,0.78),1,_f(0.05,0.78))
    var x := side*_f(0.36,0.63)
    var z := _f(0.19,0.44)
    for j in rng.randi_range(3,6):
        var r := _f(0.042,0.16)
        _root(x+_f(-0.22,0.19),z+_f(-0.18,0.13),axis.x+_f(-0.62,0.56),
                axis.z+_f(-0.57,0.58),r*_f(0.98,3.82),r)
