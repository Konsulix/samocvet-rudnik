## Secondary minerals are rooted at a triangle of the schist. Choose an
## exposed shoulder where their growth will leave the main faces visible.
extends RefCounted

const Mica := preload("res://scripts/astra/garnet_mica.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Kind := Mica.Kind

var rng := RandomNumberGenerator.new()
var host: Mica
var mesh: Batch
var kind: int
var start: Vector3
var axis: Vector3
var id: String
var label: String
var pin: Vector3
var normal: Vector3
var eye := Vector3(0,0.215,1).normalized()

# Local coordinates along each blade are packed into the vertex tint.
var u: Vector3
var v: Vector3
var tint: float

func _init(seed_v: int, grains: Mica, chance: float) -> void:
    if chance>=0.43:
        return
    rng.seed = seed_v ^ 0x16727a37
    host = grains
    mesh = grains.grains
    var first := mesh.positions.size()
    if chance<0.17:
        kind = Kind.KYANITE
        id = "kyanite"
        label = "Kyanite"
    elif chance<0.30:
        kind = Kind.ROSE
        id = "rose"
        label = "Mica rose"
    else:
        kind = Kind.POINTS
        id = "points"
        label = "Milky quartz"
    _site()
    match kind:
        Kind.KYANITE: _sheaf()
        Kind.ROSE: _rosette()
        Kind.POINTS: _points()
    _pick_pin(first)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _site() -> void:
    var rock := host.bed
    var vs := rock.rock.positions
    var high := -INF
    var prefer := -1.0 if rng.randf()<0.5 else 1.0
    for i in range(floori(rock.top_count*0.25),rock.top_count-2,21):
        var index := i-i%3
        var p := (vs[index]+vs[index+1]+vs[index+2])/3.0
        var hand := signf(p.x)
        var direction := Vector3(0.26*hand,0.80,0.59).lerp(rock.frame.y,0.32).normalized()
        var reach := p+0.24*direction
        if kind == Kind.ROSE:
            reach = p+0.15*(direction+eye*0.52).normalized()
        var clearance := 0.36
        var view := 0.21
        var lower := 0.16
        for g in host.gems:
            var size := g.radius*g.cut*0.428
            clearance = minf(clearance,p.distance_to(g.center)-size)
            var to_tip := reach-g.center
            var space := maxf(to_tip.slide(eye).length(),eye.dot(to_tip))-size
            view = minf(view,space)
            var foot := p-g.center
            lower = minf(lower,maxf(foot.slide(eye).length(),eye.dot(foot))-size)
        var local := rock.frame.transposed()*p
        var radius := Vector2(local.x/rock.width,local.z/rock.depth).length()
        var favor := 0.22*eye.dot(p)-0.19*p.y - 0.58*absf(absf(p.x)-0.54)
        favor -= 1.37*maxf(0.0,radius-0.74)
        var score := 0.51*clearance+1.42*view+0.39*lower+favor+hand*prefer*0.083+_f(-0.06,0.06)
        score -= 2.45*maxf(0.0,0.086-view)
        if score>high:
            high = score
            start = p
            axis = direction

func _blocked(p: Vector3, vs: PackedVector3Array) -> bool:
    for i in range(0,vs.size(),3):
        if Geometry3D.ray_intersects_triangle(p,eye,vs[i],vs[i+1],vs[i+2]) != null:
            return true
    return false

func _exposed(p: Vector3) -> bool:
    for g in host.gems:
        var inv := g.frame.transposed()
        var a := inv*(p-g.center)/g.radius
        var b := a+inv*eye*(4.0/g.radius)
        if not Geometry3D.segment_intersects_convex(b,a,g.planes).is_empty():
            return false
    for stone in host.children:
        var q := Vector3(stone.x,stone.y,stone.z)-p
        if q.dot(eye)>-stone.w and q.slide(eye).length_squared()<stone.w*stone.w:
            return false
    var source := p+eye*0.0002
    return not _blocked(source,host.bed.rock.positions) and not _blocked(source,mesh.positions)

# Only score finished plates. Their tips can overlap, especially in the
# double layers of a rose. Trace just the best candidates, in order.
func _pick_pin(first: int) -> void:
    var vs := mesh.positions
    var choices: Array[Vector2] = []
    for i in range(first,vs.size(),3):
        var facing := mesh.normals[i].dot(eye)
        if facing<0.12:
            continue
        var delta := (vs[i]+vs[i+1]+vs[i+2])/3.0-start
        var score := delta.dot(eye)*0.84+delta.y*0.57+facing*0.037
        if kind==Kind.ROSE:
            score = delta.dot(eye)-delta.slide(eye).length()*0.5+facing*0.024
        choices.append(Vector2(score,i))
    choices.sort()
    for j in mini(choices.size(),12):
        var i := int(choices[-1-j].y)
        var center := (vs[i]+vs[i+1]+vs[i+2])/3.0
        var clear := _exposed(center)
        if clear or j==0:
            pin = center
            normal = mesh.normals[i]
        if clear:
            return

func _vertex(p: Vector3, n: Vector3, uv: Vector2) -> void:
    var delta := p-start
    var color := Color(tint,clampf(0.5+delta.dot(u),0,1),clampf(delta.dot(v),0,1))
    mesh.vertex(p,n,color,uv)

func _facet(a: Vector3, b: Vector3, c: Vector3, out: Vector3, shine: float) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-17:
        return
    var reverse := n.dot(out)>0.0
    n = n.normalized() if reverse else -n.normalized()
    var uv := Vector2(kind,shine)
    _vertex(a,n,uv)
    _vertex(c if reverse else b,n,uv)
    _vertex(b if reverse else c,n,uv)

# A convex tabular crystal with a reduced grip, broken shoulders and a
# slightly tilted termination. Several neighbouring laminae share an axis.
func _blade(dir: Vector3, across: Vector3, length: float, width: float, thick: float, tilt: float) -> void:
    var n := across.cross(dir).normalized()
    u = across/(2.08*width)
    v = dir/length
    tint = rng.randf()
    var shape := PackedVector2Array([Vector2(-0.48,-0.13),Vector2(-1,0.29),
        Vector2(-0.98,0.89-tilt),Vector2(-0.66,0.99-tilt),Vector2(0.84,1.0+tilt),
        Vector2(1.0,0.94+tilt),Vector2(0.88,0.24),Vector2(0.46,-0.13)])
    if kind==Kind.ROSE:
        shape = PackedVector2Array([Vector2(-0.24,-0.08),Vector2(-1,0.64),
            Vector2(-0.87,0.84),Vector2(-0.41,1.0),Vector2(0.65,0.96),
            Vector2(1,0.61),Vector2(0.26,-0.09)])
    var upper := PackedVector3Array()
    for corner in shape:
        var w := width*corner.x*_f(0.88,1.09)
        upper.append(start+across*w+dir*(length*corner.y)+n*thick)
    var center := start+dir*length*0.53+n*thick
    var span := n*thick*2
    for i in upper.size():
        var a := upper[i-1]
        var b := upper[i]
        var edge := (a+b)*0.5-center
        var outward := edge.slide((a-b).normalized())
        _facet(a,b,center,n,1.0)
        _facet(a-span,b-span,center-span,-n,0.93)
        _facet(a,b,b-span,outward,0.63)
        _facet(a,b-span,a-span,outward,0.63)

func _sheaf() -> void:
    var count := rng.randi_range(13,20)
    var axis_x := Vector3.RIGHT.slide(axis).normalized()
    var height := _f(0.42,0.61)
    var tilt := _f(-0.28,0.28)
    for i in count:
        var spread := (i+_f(0.0,0.95))/count*1.47-0.735+tilt
        var dir := (axis+axis_x*spread+axis_x.cross(axis)*_f(-0.32,0.38)).normalized()
        var across := axis_x.slide(dir).normalized().rotated(dir,_f(-1.11,1.05))
        var length := height*_f(0.56,1.14)*(1.0-0.39*absf(spread))
        var w := length*_f(0.051,0.114)
        var slope := _f(-0.13,0.13)
        _blade(dir,across,length,w,w*_f(0.21,0.46),slope)
        if rng.randf()<0.60:
            _blade(dir.rotated(across,0.115),across,length*_f(0.76,1.03),w*0.64,w*0.21,slope)

func _rosette() -> void:
    var up := (0.37*eye+0.73*axis+host.bed.frame.x*_f(-0.37,0.37)).normalized()
    var across := Vector3.RIGHT.slide(up).normalized()
    var r := _f(0.23,0.30)
    var count := rng.randi_range(23,39)
    var offset := _f(0.0,TAU)
    for j in count:
        var f := j/float(count)
        var arm := across.rotated(up,offset+j*2.39996+_f(-0.15,0.15))
        var dir := arm.rotated(arm.cross(up),0.17+1.33*f+_f(-0.15,0.20))
        var tangent := up.cross(arm).rotated(dir,_f(-0.13,0.62))
        var size := r*(1.0-0.28*f)*_f(0.72,1.21)
        var w := size*_f(0.25,0.52)
        _blade(dir,tangent,size,w,w*0.076,0.0)
        _blade(dir.rotated(tangent,0.043),tangent,size*0.94,w*0.95,w*0.057,0.0)

func _points() -> void:
    var count := rng.randi_range(11,17)
    var along := Vector3.RIGHT.slide(axis).normalized()
    var height := _f(0.33,0.52)
    for i in count:
        var radial := along.rotated(axis,i*2.39996)
        var s := sqrt(i/float(count))
        var dir := (axis+radial*s*_f(0.69,1.17)).normalized()
        var w := _f(0.021,0.058)
        var h := height*(1.0-0.48*s)*_f(0.75,1.12)
        var top := start+h*dir
        var tip := top+dir*w*_f(1.06,1.64)
        var rim := PackedVector3Array()
        var lower := PackedVector3Array()
        var across := along.slide(dir).normalized().rotated(dir,_f(0,TAU))
        tint = rng.randf()
        u = across/(2.16*w)
        v = dir/(h+w)
        for k in 6:
            var edge := across.rotated(dir,k*TAU/6.0)*w*_f(0.91,1.05)
            rim.append(top+edge+dir*w*_f(-0.42,0.43))
            lower.append(start+edge*0.76-dir*w*0.51)
        for k in 6:
            var a := rim[k-1]
            var b := rim[k]
            var normal_side := ((a+b)*0.5-top).slide(dir)
            _facet(a,b,tip,normal_side+dir*w,1.0)
            _facet(a,b,lower[k],normal_side,0.82)
            _facet(a,lower[k-1],lower[k],normal_side,0.82)
            _facet(lower[k-1],lower[k],start-dir*w*0.51,-dir,0.5)
