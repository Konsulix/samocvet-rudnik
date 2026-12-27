## The guest phases use different habits, not the sulphur hull. Celestine
## forms short, flat, transparent blades. Aragonite diverges in fine sprays.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")

var rng := RandomNumberGenerator.new()
var host: Growth
var mesh := Batch.new()
var blue: bool
var scale: float
var spot: Vector3
var key := ""

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func grow(growth: Growth) -> void:
    host = growth
    if growth.guest==Growth.Guest.NONE: return
    blue = growth.guest==Growth.Guest.CELESTINE
    rng.seed = growth.order_seed ^ 0x913bac6
    scale = clampf(growth.bed.size.x,0.79,1.0)*_r(0.9,1.13)
    if growth.form==Growth.Form.VENT and blue: scale *= 0.79
    spot = _pick()
    var slope := growth.bed.slope
    var bearing := signf(spot.x)
    var axis := Vector3(bearing*0.41-0.64*slope.x,1,0.21-0.57*slope.y).normalized()
    var tangent := Vector3(axis.y,-axis.x,0.1).normalized()
    var pin: Array
    if blue:
        key = "celestine"
        pin = _spray(spot,axis,tangent,scale)
    else:
        key = "aragonite"
        pin = _flowers(spot,axis,tangent,scale)
    if growth.form>=Growth.Form.CATENA and not growth._exposed(pin[0]):
        # A low tip may disappear under an overhanging loop or a spur.
        # Choose the closest unoccluded facet on this same companion.
        var view := Vector3(0,0.2,1).normalized()
        var preferred: Vector3 = pin[0]
        var best := INF
        for i in range(0,mesh.positions.size(),3):
            var n := mesh.normals[i]
            if n.dot(view)<0.14: continue
            var p := (mesh.positions[i]+mesh.positions[i+1]+mesh.positions[i+2])/3.0
            var dist := p.distance_squared_to(preferred)
            if dist<best and growth._exposed(p):
                best = dist
                pin = [p,n]
    var name := "Celestine" if blue else "Aragonite"
    growth.mark(key,name,pin)
    growth.bed.print_shadow(spot,0.17*scale,-1.0)

func finish(root: Node3D) -> void:
    if key.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur_guest.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    mat.set_shader_parameter("blue",blue)
    mat.set_shader_parameter("phase",rng.randf())
    host.bed.bind(mat)
    mesh.finish(root,"Celestine" if blue else "Aragonite",mat,"sulphur_"+key)

# Test the centre and two sides of the prospective fan against the
# occupied intervals of the actual sulphur. Keep a little free air on
# the frontal silhouette as the card turns to the left and right.
func _open(p: Vector3, yaw: float) -> bool:
    var d := Vector3(yaw,0.19,1).normalized()
    for gem in host.crystals:
        if gem.blocks(p,d): return false
    return true

func _pick() -> Vector3:
    var best := -100.0
    var selected := Vector3.ZERO
    var drift := _r(-0.49,0.49)
    for i in 98:
        var a := _r(-1.59,1.59)
        var r := _r(0.44,0.89)
        var xy := host.bed.on_sample(Vector2(sin(a)*host.bed.size.x,cos(a)*host.bed.size.z)*r)
        var here := host.bed.height(xy)
        if here< -2.0: continue
        var relief := 0.0
        for offset in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
            var around := host.bed.height(xy+offset*0.063)
            relief = maxf(relief,absf(around-here))
        var anchor := Vector3(xy.x,here,xy.y)
        var top := anchor+Vector3(signf(xy.x)*0.051,0.195,0.064)*scale
        var score := -3.2*minf(0.55,relief)
        score += 1.53*absf(sin(a))+0.88*cos(a)+drift*signf(a)+_r(-0.22,0.22)
        score += 1.57*float(_open(top,0.0))
        score += 1.07*float(_open(top+Vector3(0.12,0,0),-0.17))
        score += 1.07*float(_open(top-Vector3(0.12,0,0),0.17))
        score += 1.08*float(_open(anchor+Vector3.UP*0.041,0.0))
        score -= maxf(0.0,absf(xy.x)-0.58)*2.1
        var front := host.bed.height(xy+Vector2(0,0.146))
        if front>here+0.07: score -= 2.7
        if host.form==Growth.Form.COMB:
            score += 0.48*xy.x*host.flip
            score -= maxf(0.0,absf(xy.x)-0.41)*3.2
        score -= absf(here-xy.dot(host.bed.slope))*0.83
        if score>best:
            selected = anchor
            best = score
    return selected

func _blade(p: Vector3, axis: Vector3, width: float, length: float, angle: float) -> Habit:
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,angle)
    var gem := Habit.new(p+0.39*length*axis,frame,width)
    var b := _r(0.34,0.61)
    var h := length*0.56/width
    gem.pole = h
    gem.depth = b
    gem.phase = rng.randf()
    gem.wear = _r(0.23,0.78)
    gem._pair(Vector3.RIGHT)
    gem._pair(Vector3.UP/h)
    gem._pair(Vector3.BACK/b)
    for s: float in [-1,1]:
        gem._pair(Vector3(s,0,0.44/b)/1.21)
        gem._pair(Vector3(0.29*s,1.0/h,0)/1.12)
        gem._pair(Vector3(0,1.0/h,0.21*s/b)/1.105)
    gem.plane_count = gem.cuts.size()
    for j in gem.plane_count: gem.faces.append(Habit.section(gem.cuts,j))
    # Depth is constant across the blade, encoded as an integer in UV.x.
    gem.emit(mesh,roundi(b*1000),width>0.041)
    return gem

func _spray(root: Vector3, axis: Vector3, tangent: Vector3, unit: float) -> Array:
    var spin := _r(-0.39,0.47)
    var focus: Habit
    var n := rng.randi_range(7,11)
    for i in n:
        var w := 0.0 if i==0 else _r(-1.41,1.46)
        var offset := (tangent*0.097*w+Vector3.BACK*_r(-0.056,0.047))*unit
        var d := (axis+tangent*w+Vector3.BACK*_r(-0.42,0.15)).normalized()
        var h := unit*(_r(0.36,0.45) if i==0 else _r(0.19,0.35))
        var blade := _blade(root+offset-axis*0.027,d,h*_r(0.17,0.295),h,spin+_r(-0.72,0.74))
        if i==0: focus = blade
    for i in rng.randi_range(14,29):
        var t := _r(-1.0,1.0)
        var offset := unit*(0.183*t*tangent+Vector3.BACK*_r(0.018,0.11))
        var foot := root+offset
        var y := host.bed.height(Vector2(foot.x,foot.z))
        if absf(foot.y-y)>0.105: continue
        foot.y = y-0.018
        var d := (axis+tangent*t+Vector3.BACK*_r(-0.09,0.97)).normalized()
        var h := unit*_r(0.07,0.209)
        _blade(foot,d,h*_r(0.21,0.36),h,spin+_r(-0.95,0.99))
        host.bed.print_shadow(foot,h*0.29,-0.87)
    return focus.surface(Vector3(0,0.71,0.87))

func _flowers(root: Vector3, axis: Vector3, tangent: Vector3, unit: float) -> Array:
    var size := unit*_r(0.235,0.31)
    var points := rng.randi_range(67,119)
    var long := _tuft(root-axis*0.021,axis,size,points)
    for i in rng.randi_range(2,5):
        var side := -1.0 if i%2==0 else 1.0
        var v := (axis+tangent*side*_r(0.44,1.58)+Vector3.BACK*_r(0.07,0.53)).normalized()
        var p := root+unit*(tangent*side*_r(0.057,0.19)+Vector3.BACK*_r(0.0,0.092))
        var y := host.bed.height(Vector2(p.x,p.z))
        if absf(y-p.y)>0.13: p = root
        else: p.y = y-0.018
        _tuft(p,v,size*_r(0.39,0.81),rng.randi_range(23,51))
        host.bed.print_shadow(p,size*0.28,-0.74)
    return [long,axis]

func _tuft(p: Vector3, axis: Vector3, extent: float, n: int) -> Vector3:
    var aim := Basis(Quaternion(Vector3.UP,axis))
    var spin := _r(0,TAU)
    var lead := Vector3.ZERO
    var breadth := _r(0.68,1.16)
    for i in n:
        var angle := spin+i*2.39996+_r(-0.19,0.19)
        var radial := Vector3(cos(angle),0,sin(angle)*0.77)
        var inclination := sqrt((float(i)+0.21)/float(n))*breadth
        var off := aim*(radial*sin(inclination))
        var d := (off+axis*cos(inclination)).normalized()
        var length := extent*_r(0.48,1.09)*(1.08-0.13*inclination)
        var r := extent*_r(0.014,0.042)
        var origin := p + off*(extent*0.081)
        if i==0:
            length = extent
            lead = origin+d*length
        _needle(origin,d,r,length,_r(0,TAU))
    return lead

func _needle(p: Vector3, axis: Vector3, r: float, length: float, yaw: float) -> void:
    mesh.origin = p
    mesh.rotation = Quaternion(Vector3.UP,axis)*Quaternion(Vector3.UP,yaw)
    mesh.frame = Basis(mesh.rotation)
    mesh.scale = r
    mesh.height = length/r
    var tip := Vector3.UP*mesh.height
    var stop := tip*0.91
    var c := Color(rng.randf(),rng.randf(),rng.randf(),1.0)
    var uv := Vector2(0,r)
    var a := Vector3.RIGHT
    var taper := _r(0.24,0.74)
    for j in 6:
        var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/6.0)
        var out := a+b
        var x := stop+a*taper
        var y := stop+b*taper
        mesh.local_tri(a,b,x,out,c,uv)
        mesh.local_tri(b,x,y,out,c,uv)
        mesh.local_tri(x,y,tip,out,c,uv)
        mesh.local_tri(a,b,Vector3.ZERO,Vector3.DOWN,c,uv)
        a = b
