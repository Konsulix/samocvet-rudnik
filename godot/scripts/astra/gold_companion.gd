## Opaque associates and faceted crystals sharing a single exposed ledge.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")
const Sites := preload("res://scripts/astra/gold_sites.gd")

var rock: Lode
var grain := Batch.new()
var rng := RandomNumberGenerator.new()
var pin := Vector3.ZERO
var title: String
var copper: bool
var cuts := PackedVector3Array()
var faces: Array[PackedVector3Array] = []

func _init(seed_v: int,key: String,sites: Sites) -> void:
    rock = sites.bed
    rng.seed = seed_v ^ 0x660d38ec
    var slot := sites.shoulder(seed_v)
    var point: Vector3 = slot.point
    var normal: Vector3 = slot.normal
    var scale_v: float = slot.size
    copper = key=="chrysocolla"
    if key=="garnet" or key=="celestine":
        title = "Garnet" if key=="garnet" else "Celestine"
        _pocket(point,normal,scale_v,key=="garnet")
        sites.include(key,grain)
        return
    if copper:
        title = "Chrysocolla"
        _pillow(point,normal,scale_v)
    else:
        title = "Milk quartz"
        _spray(point,normal,scale_v)
    var local := rock.frame.transposed()*point
    rock.talus = Vector4(local.x,local.y,local.z,scale_v*(-1.0 if copper else 1.0))
    sites.include(key,grain)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _foot(p: Vector3) -> Vector3:
    var q := rock.frame.transposed()*p
    return rock.point(q.x,q.z)

func _frame(n: Vector3) -> Basis:
    var x := n.cross(Vector3.BACK if absf(n.z)<0.89 else Vector3.DOWN).normalized()
    return Basis(x,n,x.cross(n))

func _spray(point: Vector3,normal: Vector3,size: float) -> void:
    var frame := _frame(normal)
    var count := rng.randi_range(5,9)
    var height := _f(1.05,1.30)*size
    var first := (normal+frame.x*_f(-0.4,0.44)).normalized()
    _crystal(point,first,height,height*_f(0.201,0.285))
    pin = point+first*height*0.79
    for i in count:
        var a := (i+_f(-0.21,0.19))*TAU/count
        var side := frame.x*cos(a)+frame.z*sin(a)
        var axis := (normal+side*_f(0.25,1.31)).normalized()
        var h := height*_f(0.38,0.91)
        var root := _foot(point+side*height*_f(0.117,0.35))
        _crystal(root,axis,h,h*_f(0.19,0.29))
    for j in rng.randi_range(11,25):
        var a := _f(0.0,TAU)
        var dir := frame.x*cos(a)+frame.z*sin(a)
        var base := _foot(point+dir*height*_f(0.19,0.69))
        var h := _f(0.11,0.38)*height
        _crystal(base,(normal+dir*_f(0.34,1.32)).normalized(),h,h*_f(0.24,0.48))

# Bevels, an uneven pair of terminal rhombohedra and a variable fresh
# break across the tip. Axial height travels with each face for the growth
# lines in the opaque milky quartz.
func _crystal(foot: Vector3,axis: Vector3,h: float,r: float) -> void:
    var frame := _frame(axis).rotated(axis,_f(-PI,PI))
    var centers := PackedVector3Array()
    var roof := PackedFloat32Array()
    var spin := _f(-0.09,0.12)
    for i in 6:
        var a := TAU*i/6.0+_f(-0.081,0.081)
        var v := (frame.x*cos(a)+frame.z*sin(a))*r*_f(0.85,1.14)
        centers.append(v)
        roof.append(h-r*(_f(0.83,1.26)+0.21*(i%2)))
    var peak := foot+axis*h+(frame.x*_f(-0.34,0.38)+frame.z*_f(-0.47,0.41))*r
    var tone := _f(0.21,0.88)
    var root := foot-axis*r
    var weather := RandomNumberGenerator.new()
    weather.seed = rng.state
    var wear := weather.randf_range(0.027,0.16)
    var snap := pow(weather.randf(),4.3)*0.46+0.036
    var verts := PackedVector3Array()
    var end := PackedVector3Array()
    var prev := PackedVector3Array()
    for i in 6:
        verts.append(root+centers[i]*0.79)
    prev = _bevel(verts,wear)
    for k in 4:
        var ring := PackedVector3Array()
        if k<2:
            verts.clear()
            for i in 6:
                var y := (roof[i]*0.61 if k==0 else roof[i])
                var side := centers[i] if k==0 else centers[i].rotated(axis,spin)*_f(0.91,1.08)
                verts.append(foot+axis*y+side)
            ring = _bevel(verts,wear if k==0 else wear*0.68)
        elif k==2:
            for i in 12:
                var t := 0.045+weather.randf_range(0.03,0.139)
                var q := prev[i].lerp(peak,t)
                ring.append(q+axis*r*weather.randf_range(-0.049,0.013))
            end = ring
        else:
            for i in 12:
                var s := clampf(snap*weather.randf_range(0.59,1.24),0.012,0.57)
                ring.append(peak.lerp(end[i],s))
        var tones := PackedFloat32Array()
        for j in 6:
            tones.append(_f(0.32,0.83) if k<2 else weather.randf_range(0.35,0.91))
        var cap := peak.lerp(foot,0.24*snap)
        for i in 12:
            var corner := i>>1
            var outward := centers[corner]
            if i%2==0: outward = (outward+centers[corner-1])*0.5
            if k>=2: outward += axis*r*0.89
            var tint := Color(tone,tones[corner],0.56 if i%2 else 0.04)
            var lo := Vector2(maxf(0.0,axis.dot(prev[i]-foot)/h),tone)
            var hi := Vector2(axis.dot(ring[i]-foot)/h,tone)
            var prev_lo := Vector2(maxf(0.0,axis.dot(prev[i-1]-foot)/h),tone)
            var prev_hi := Vector2(axis.dot(ring[i-1]-foot)/h,tone)
            _qt(prev[i-1],prev[i],ring[i],outward,tint,prev_lo,lo,hi)
            _qt(ring[i],ring[i-1],prev[i-1],outward,tint,hi,prev_hi,prev_lo)
            if k==0:
                grain.triangle(prev[i-1],prev[i],root,-axis,tint)
            elif k==3:
                tint.b = 0.92
                _qt(ring[i-1],ring[i],cap,axis,tint,prev_hi,hi,Vector2(1.0,tone))
        prev = ring
    rock.shade(foot,r*1.24,0.94)

func _bevel(points: PackedVector3Array,amount: float) -> PackedVector3Array:
    var out := PackedVector3Array()
    for i in 6:
        out.append(points[i].lerp(points[i-1],amount))
        out.append(points[i].lerp(points[(i+1)%6],amount))
    return out

func _qt(a: Vector3,b: Vector3,c: Vector3,outward: Vector3,tint: Color,
        ua: Vector2,ub: Vector2,uc: Vector2) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-18: return
    n = n.normalized()
    if n.dot(outward)<0:
        grain.vertex(a,-n,tint,ua)
        grain.vertex(b,-n,tint,ub)
        grain.vertex(c,-n,tint,uc)
    else:
        grain.vertex(a,n,tint,ua)
        grain.vertex(c,n,tint,uc)
        grain.vertex(b,n,tint,ub)

func _pillow(point: Vector3,normal: Vector3,size: float) -> void:
    var frame := _frame(normal)
    var dir := frame.x.rotated(normal,_f(-0.82,0.82))
    var cross_dir := dir.cross(normal)
    var r := size*_f(0.28,0.41)
    var p := point+normal*r*0.39
    _lobe(p,frame,r,_f(0.48,0.83))
    var crown_end := grain.positions.size()
    pin = p+normal*r*0.87
    for i in 19:
        var t := _f(-1.0,1.0)
        var x := t*size*0.77
        var z := _f(-0.46,0.46)*size
        var base := _foot(point+dir*x+cross_dir*z*0.81)
        var s := r*_f(0.42,1.09)*(1.0-0.42*absf(t))
        var center := base+normal*s*_f(0.01,0.46)
        var shade := _f(0.15,0.87)
        _lobe(center,frame,s,shade)
        for j in rng.randi_range(2,7):
            var a := _f(0.0,TAU)
            var ray := dir*cos(a)+cross_dir*sin(a)
            var spot := center+ray*s*_f(0.57,0.744)+normal*s*_f(-0.08,0.34)
            _lobe(spot,frame,s*_f(0.23,0.57),shade*_f(0.81,1.13))

    # Small hemispheres nucleate on actual vertices of the mother crust.
    # Keep one broad patch exposed instead of packing every pore.
    var start := rng.randi_range(0,crown_end-1)
    var grown := 0
    for i in 45:
        var anchor := grain.positions[(start+113*i)%crown_end]
        var local := (anchor-p)/r
        if local.dot(normal)<0.14 or local.dot(dir)>0.42: continue
        var deep := anchor.lerp(p,0.12)
        _lobe(deep,frame,r*_f(0.19,0.41),_f(0.22,0.87))
        grown += 1
        if grown==9: break

func _lobe(p: Vector3,frame: Basis,r: float,tone: float) -> void:
    var rows := 10 if r>0.075 else (6 if r>0.043 else 4)
    var sides := rows*2
    var prev := PackedVector3Array()
    var prev_n := PackedVector3Array()
    var shape := Vector3(_f(0.84,1.23),_f(0.69,1.18),_f(0.81,1.15))
    var shade := Color(tone,_f(0.16,0.89),0.0)
    for i in rows+1:
        var t := PI*(i/float(rows)-0.5)
        var ring := PackedVector3Array()
        var norms := PackedVector3Array()
        for j in sides:
            var a := (j+0.29*(i%2))*TAU/sides
            var d := Vector3(cos(t)*cos(a),sin(t),cos(t)*sin(a))
            if i==0: d = Vector3.DOWN
            if i==rows: d = Vector3.UP
            var ridge := sin(d.x*3.1+tone*8.15)*sin(d.z*4.3+tone*1.76)
            var scale_v := _f(0.956,1.043) if i>0 and i<rows else 1.0
            scale_v *= 1.0+0.12*ridge
            ring.append(p+frame*(d*shape)*r*scale_v)
            norms.append((frame*(d/shape)).normalized())
        if i>0:
            var lower := Vector2((i-1.0)/rows,tone)
            var upper := Vector2(i/float(rows),tone)
            for j in sides:
                if i>1:
                    grain.vertex(prev[j-1],prev_n[j-1],shade,lower)
                    grain.vertex(prev[j],prev_n[j],shade,lower)
                    grain.vertex(ring[j],norms[j],shade,upper)
                if i<rows:
                    grain.vertex(ring[j],norms[j],shade,upper)
                    grain.vertex(ring[j-1],norms[j-1],shade,upper)
                    grain.vertex(prev[j-1],prev_n[j-1],shade,lower)
        prev = ring
        prev_n = norms
    rock.shade(p,r*1.22,0.83)

func finish(parent: Node3D,key: String,field: RefCounted) -> void:
    var material := ShaderMaterial.new()
    if not cuts.is_empty():
        material.shader = load("res://shaders/astra/gold_gems.gdshader")
        material.set_shader_parameter("fields",load("res://assets/astra/gold_etch.png"))
        material.set_shader_parameter("cuts",cuts)
        material.set_shader_parameter("red",key=="garnet")
        field.bind(material)
        grain.finish(parent,title,material,"crystal")
        return
    material.shader = load("res://shaders/astra/gold_companion.gdshader")
    material.set_shader_parameter("fields",load("res://assets/astra/gold_etch.png"))
    material.set_shader_parameter("copper",copper)
    material.set_shader_parameter("phase",rock.phase)
    grain.finish(parent,"Chrysocolla" if copper else "VeinQuartz",material,"crystal")

# A pair of opposite planes per vector, shared with the exit-ray shader.
# Intersect the other slabs with a square on each face just once per pocket.
func _habit(red: bool) -> void:
    if red:
        var cut := _f(1.09,1.26)
        cuts = PackedVector3Array([Vector3(cut,0,0),Vector3(0,cut,0),Vector3(0,0,cut),
                Vector3(1,1,0),Vector3(1,-1,0),Vector3(1,0,1),Vector3(1,0,-1),
                Vector3(0,1,1),Vector3(0,1,-1)])
    else:
        var slope := _f(0.75,1.23)
        cuts = PackedVector3Array([Vector3(2.46,0,0),Vector3(0,1,0),Vector3(0,0,4.7),
                Vector3(1.77,0,2.34),Vector3(1.77,0,-2.34),Vector3(slope,0.91,0),
                Vector3(-slope,0.91,0),Vector3(0,0.92,1.63),Vector3(0,0.92,-1.63)])
    var planes := PackedVector3Array()
    for c in cuts:
        planes.append(c)
        planes.append(-c)
    for n in planes:
        var center := n/n.length_squared()
        var b := _frame(n.normalized())
        var polygon := PackedVector3Array()
        for d in [b.x+b.z,b.z-b.x,-b.x-b.z,b.x-b.z]:
            polygon.append(center+d*2.0)
        for q in planes:
            if q==n: continue
            var clipped := PackedVector3Array()
            for i in polygon.size():
                var a := polygon[i-1]
                var v := polygon[i]
                var da := a.dot(q)-1.0
                var dv := v.dot(q)-1.0
                if (da>0.0)!=(dv>0.0):
                    clipped.append(a.lerp(v,da/(da-dv)))
                if dv<=0.0: clipped.append(v)
            polygon = clipped
        if polygon.size()>=3: faces.append(polygon)

func _gem(center: Vector3,basis: Basis,r: float) -> void:
    grain.frame = basis
    grain.rotation = basis.get_rotation_quaternion()
    grain.origin = center
    grain.scale = r
    grain.height = r
    var zoning := _f(0.05,0.96)
    var etch := _f(0.12,0.86)
    for face in faces:
        var mid := Vector3.ZERO
        for p in face: mid += p
        mid /= face.size()
        var color := Color(zoning,etch,_f(0.08,0.91))
        for i in face.size():
            var start := grain.coords.size()
            grain.local_tri(mid,face[i-1],face[i],mid,color,Vector2.ZERO)
            if grain.coords.size()>start:
                grain.coords[start] = Vector2.ONE

func _pocket(point: Vector3,normal: Vector3,size: float,red: bool) -> void:
    _habit(red)
    var basis := _frame(normal).rotated(normal,_f(-0.67,0.67))
    var radius := size*(_f(0.53,0.67) if red else _f(0.68,0.83))
    var count := rng.randi_range(6,10)
    for i in count+9:
        var a := i*2.39996+_f(-0.28,0.28)
        var side := basis.x*cos(a)+basis.z*sin(a)
        var h := radius
        var root := point
        if i>0:
            var rank := _f(0.39,0.82) if i<count else _f(0.12,0.33)
            h *= rank
            root = _foot(point+side*radius*_f(0.39,1.02))
        var drift := _f(0.14,0.94) if i>0 else _f(-0.35,0.33)
        var up := (normal+side*drift).normalized()
        var axes := _frame(up).rotated(up,_f(-PI,PI) if red else _f(-0.64,0.64))
        var center := root+up*h*(0.24 if red else 0.53)
        _gem(center,axes,h)
        rock.shade(root,h*(0.92 if red else 0.54),0.92)
        if i==0: pin = center+up*h*(0.39 if red else 0.56)
