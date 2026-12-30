## Feldspar blades and bronze mica books share a search for a sliver of
## exposed host at the foot of the blue. All geometry is in root space.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Hull := preload("res://scripts/astra/alex_poly.gd")
const Plan := preload("res://scripts/astra/hauyne_plan.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const FRONT := Vector3(0.0,0.19,0.9818)

var rng := RandomNumberGenerator.new()
var group: Group
var batch := Batch.new()
var shadows := PackedVector4Array()
var pin := []
var mica: bool
var scale: float

func _init(sd: int, owner: Group) -> void:
    group = owner
    if group.plan.guest==Plan.Guest.NONE: return
    mica = group.plan.guest==Plan.Guest.MICA
    rng.seed = sd ^ 0x7d55a44
    scale = clampf(group.stones[0].size*0.68+0.52,0.76,1.08)
    var first := _locate(Vector3.ZERO,true)
    _patch(first,scale,true)
    if rng.randf()<0.54:
        var second := _locate(group.bed.rock.positions[first],false)
        _patch(second,scale*_vary(0.34,0.61),false)

func _vary(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _rise(index: int) -> Vector3:
    var bed := group.bed
    var p := bed.rock.positions[index]
    var axis := (p*bed.frame)/(bed.extent*bed.extent)
    var mean := bed.frame*axis.normalized()
    return (mean*0.82+bed.rock.normals[index]*0.55+Vector3.UP*0.55).normalized()

func _locate(previous: Vector3, first: bool) -> int:
    var bed := group.bed
    var best := -INF
    var chosen := 0
    var room := 0.109*scale if first else 0.064*scale
    var lead := group.stones[0]
    var side := signf(-lead.center.x) if first else signf(-previous.x)
    for j in 450:
        var i := rng.randi_range(0,bed.rock.positions.size()-1)
        var p := bed.rock.positions[i]
        var n := _rise(i)
        var top := p.dot(bed.frame.y)/bed.extent.y
        if n.dot(FRONT)<-0.09 or top < -0.49: continue
        if not first and p.distance_squared_to(previous)<0.15: continue
        var mid := p+n*room
        var clearance := INF
        var screen := INF
        for gem in group.stones:
            var delta := gem.center-mid
            if delta.length_squared()>2.2: continue
            clearance = minf(clearance,gem.clearance(mid))
            if delta.dot(FRONT)>0.0:
                screen = minf(screen,delta.cross(FRONT).length()-0.86*gem.size)
        var fit := maxf(-0.74,0.64-absf(clearance-0.91*room)*4.3)
        fit -= clampf((room*0.65-minf(clearance,screen))*12.5,0.0,3.8)
        var score := fit+clampf(n.dot(FRONT),-0.10,0.70)*0.43
        score += clampf(top,-0.5,0.69)*0.60+0.39*side*p.x+0.53*p.z+_vary(-0.17,0.17)
        if score>best:
            chosen = i
            best = score
    return chosen

func _patch(index: int, factor: float, primary: bool) -> void:
    var bed := group.bed
    var p := bed.rock.positions[index]
    var n := _rise(index)
    var tangent := n.cross(FRONT).normalized()
    if tangent.length_squared()<0.01: tangent = Vector3.RIGHT
    var cross_axis := tangent.cross(n).normalized()
    var tilt := _vary(-0.74,0.74)
    var spin := _vary(0.0,TAU)
    var width := _vary(0.105,0.145)*factor
    var height := _vary(0.22,0.31)*factor
    var count := rng.randi_range(5,9) if mica else rng.randi_range(7,12)
    if not primary: count = maxi(2,roundi(count*0.5))
    for j in count:
        var head := j==0
        var weight := 1.0 if head else _vary(0.36,0.92)
        var spread := 0.0 if head else _vary(0.32,1.51)
        var theta := spin+j*2.40+_vary(-0.25,0.25)
        var tip := tangent*cos(theta)+cross_axis*sin(theta)*0.69
        var base := p
        if not head:
            var shift := (p+tip*(spread*width))*bed.frame/bed.extent
            base = bed.site(shift.x,shift.z,shift.y)
            var room := true
            for stone in group.stones:
                if stone.clearance(base+n*(weight*width*0.7))<-width*0.17:
                    room = false
                    break
            if not room: continue
        var axis := (n+tip*spread*0.68+tangent*tilt*0.42).normalized()
        if head and mica:
            axis = (axis+FRONT*maxf(0.25-axis.dot(FRONT),0.0)).normalized()
        if not mica and not head:
            # A blade may start in a gap and emerge through the front face
            # of the neighbouring crystal. Leave such narrow seams empty.
            var clear := true
            var reach := axis*weight*height
            for stone in group.stones:
                if minf(stone.clearance(base+reach*0.54),stone.clearance(base+reach*0.92))<width*weight*0.22:
                    clear = false
                    break
            if not clear: continue
        var x := axis.cross(FRONT).normalized()
        var frame := Basis(x,axis,x.cross(axis)).rotated(axis,tilt+_vary(-0.54,0.54))
        if mica:
            _book(base,frame,width*weight,weight*height*_vary(0.23,0.41),head and primary)
        else:
            _blade(base,frame,width*_vary(0.73,1.09)*weight,height*weight,head and primary)
        if head or (weight>0.59 and primary):
            var middle := base+axis*(width*0.25*weight)
            var shade := width*weight*(0.95 if mica else 0.65)
            shadows.append(Vector4(middle.x,middle.y,middle.z,shade))

func _blade(p: Vector3, frame: Basis, width: float, height: float, main: bool) -> void:
    var shape := Hull.new()
    var slant := _vary(-0.34,0.32)
    shape.cut(Vector3(slant,1.0,0.17),0.84)
    shape.cut(Vector3(-0.19,1.0,-0.29),_vary(0.75,1.02))
    shape.cut(Vector3(_vary(-0.59,0.61),1.0,0.41),_vary(0.84,1.13))
    shape.cut(Vector3(0.79,0.66,-0.48),_vary(0.97,1.38))
    for side: float in [-1.0,1.0]:
        shape.cut(Vector3(0.91*side,0.08,-0.61),_vary(1.05,1.37))
        shape.cut(Vector3(0.76*side,0.03,0.97),_vary(1.27,1.58))
    var size := Vector3(width*0.56,0.62*height,width*_vary(0.18,0.32))
    var base := p+frame.y*height*0.38
    var key := rng.randf()
    var max_score := -INF
    for j in shape.faces.size():
        var poly := shape.faces[j]
        if poly.is_empty(): continue
        var normal := frame*(shape.planes[j].normal/size).normalized()
        var first := batch.positions.size()
        var paint := Color(key,rng.randf(),absf(normal.dot(frame.y)),1.0)
        for q in poly:
            var st := Vector2(q.x*0.27+q.z*0.21+key,q.y*0.29+paint.g)
            var position := base+frame*(q*size)
            batch.point(position,normal,st,Vector2(q.y,0.0),paint)
        for k in range(2,poly.size()): batch.tri(first,first+k-1,first+k)
        if main:
            var center := Hull.mean(poly)
            var score := normal.dot(FRONT)+center.y*0.44
            if score>max_score:
                pin = [base+frame*(center*size),normal]
                max_score = score

func _book(p: Vector3, frame: Basis, radius: float, height: float, main: bool) -> void:
    var plates := rng.randi_range(8,15) if radius>0.07 else rng.randi_range(4,8)
    var center := p-frame.y*height*0.39
    var axis := frame.y
    var slope := frame.x*_vary(-0.48,0.46)+frame.z*_vary(-0.39,0.39)
    var corners := PackedVector2Array()
    for i in 6:
        corners.append(Vector2.from_angle(-i*PI/3+_vary(-0.19,0.19))*_vary(0.77,1.19))
    # One ripped edge carries through adjacent laminae. Notches and the
    # shifting edges are part of the silhouette, not painted lines.
    var shape := PackedVector2Array()
    for i in 6:
        var corner := corners[i]
        var next := corners[(i+1)%6]
        shape.append(corner)
        if i==0 or (rng.randf()<0.42 and radius>0.06):
            var split := _vary(0.21,0.62)
            shape.append(corner.lerp(next,split))
            shape.append(corner.lerp(next,split+0.12)*_vary(0.67,0.91))
            shape.append(corner.lerp(next,split+0.23))
    var sides := shape.size()
    var breadth := _vary(0.54,0.86)
    var key := rng.randf()
    var phase := _vary(-0.12,0.12)
    for j in plates:
        var layer := (j+0.5)/plates
        var shift := (axis+slope)*height*layer
        var u := frame.rotated(axis,_vary(-0.054,0.054)+phase*layer)
        var shear := smoothstep(0.45+phase,0.53+phase,layer)
        var anchor := center+shift+u.x*(radius*phase*1.72*shear)
        var r := radius*(1.12-0.20*layer+phase*shear)*_vary(0.86,1.08)
        var half := axis*height*_vary(0.514,0.69)/plates
        var paint := Color(key,_vary(0.22,0.96),1.0,1.0)
        var uv := Vector2(key,layer)
        var hub := batch.point(anchor+half,axis,uv,Vector2(layer,1.0),paint)
        batch.point(anchor-half,-axis,uv,Vector2(layer,0.0),paint)
        var top := batch.positions.size()
        for v in shape:
            var tear := 1.0-0.30*shear*smoothstep(0.18,0.95,v.y-0.64*v.x)
            var edge := (u.x*v.x+u.z*v.y*breadth)*r*_vary(0.88,1.054)*tear
            var curl := maxf(v.x+v.y*0.41,0.0)
            var flake := axis*layer*r*(0.042*v.x*v.x+0.13*shear*curl*curl)
            batch.point(anchor+edge+half+flake,axis,v*0.35+uv,Vector2(layer,1.0),paint)
            batch.point(anchor+edge-half+flake,-axis,v*0.35+uv,Vector2(layer,0.0),paint)
        paint.b = 0.0
        for k in sides:
            var a := top+2*k
            var b := top+2*((k+1)%sides)
            batch.tri(hub,a,b)
            batch.tri(hub+1,b+1,a+1)
            var outward := (batch.positions[b]-batch.positions[a]).cross(axis).normalized()
            var start := batch.positions.size()
            for id: int in [a,a+1,b+1,b]:
                batch.point(batch.positions[id],outward,batch.coords[id],Vector2(layer,1.0-(id-top)%2),paint)
            batch.quad(start,start+1,start+2,start+3)
        if main and j==plates-1:
            pin = [anchor+half,axis]

func finish(parent: Node3D, genes: Dictionary, grown: Dictionary) -> void:
    if pin.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_guest.gdshader")
    mat.set_shader_parameter("sheets",mica)
    mat.set_shader_parameter("veins",load("res://assets/astra/hauyne_growth.png"))
    var key := "hauyne_mica" if mica else "hauyne_sanidine"
    var title := "Phlogopite" if mica else "Sanidine"
    batch.finish(parent,title,mat)
    genes[key] = title
    grown[key] = [batch.exposed(pin)]
