## Growth rooted on the surveyed agate triangles. This stream never draws
## from the crystal RNG, so adding a companion cannot change the main habit.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Agate := preload("res://scripts/astra/agate.gd")
const Associates := preload("res://scripts/astra/associates.gd")

var rock: Agate
var minerals: Associates
var starts: PackedVector3Array
var spans: PackedVector3Array
var sizes: PackedFloat32Array
var reserved: int
var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var id := ""
var label := ""
var marker := Vector3.ZERO
var normal := Vector3(0,0.42,1).normalized()
var bearing := 0.0
var seat := Vector3.ZERO
var out := Vector3.ZERO
var across := Vector3.ZERO

func _init(sd: int, stone: Agate, companions: Associates, bases: PackedVector3Array,
        axes: PackedVector3Array, radii: PackedFloat32Array) -> void:
    rock = stone
    minerals = companions
    starts = bases
    spans = axes
    sizes = radii
    reserved = minerals.seats.size()
    rng.seed = sd ^ 0x734add

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _room(p: Vector3) -> float:
    var space := 3.0
    for i in starts.size():
        var v := p-starts[i]
        var d := spans[i]
        var t := clampf(v.dot(d)/d.length_squared(),0.0,1.0)
        space = minf(space,(v-t*d).length()-sizes[i]*1.106)
    for i in reserved:
        var s := minerals.seats[i]
        space = minf(space,p.distance_to(Vector3(s.x,s.y,s.z))-s.w)
    return space

func _reserve(p: Vector3, r: float) -> void:
    minerals.seats.append(Vector4(p.x,p.y,p.z,r))

# Clip only the fringe of an individual plant if a leaflet or cap reaches
# the safety shell. Bounds let most stem / cushion pairs exit immediately.
func _guard(first: int, center: Vector3, extent: float) -> void:
    for i in starts.size():
        var d := spans[i]
        var inv := 1.0/maxf(0.000001,d.length_squared())
        var p := center-starts[i]
        var near := p-d*clampf(p.dot(d)*inv,0.0,1.0)
        var r := sizes[i]*1.106+0.006
        if near.length_squared()>(r+extent)*(r+extent):
            continue
        for k in range(first,mesh.positions.size()):
            p = mesh.positions[k]-starts[i]
            var delta := p-d*clampf(p.dot(d)*inv,0.0,1.0)
            if delta.length_squared()<r*r:
                mesh.positions[k] += delta.normalized()*r-delta

# A small crystal can lean into a patch even when its root is outside.
func blocks(start: Vector3,axis: Vector3,h: float,r: float) -> bool:
    for i in range(reserved,minerals.seats.size()):
        var s := minerals.seats[i]
        var v := Vector3(s.x,s.y,s.z)-start
        var q := v-axis*clampf(v.dot(axis),0.0,h)
        var reach := s.w-0.09+r
        if q.length_squared()<reach*reach:
            return true
    return false

func _shade_roots() -> void:
    var amount := mini(4,minerals.seats.size()-reserved)
    var contacts := PackedVector4Array()
    for i in amount:
        var s := minerals.seats[i+reserved]
        s.w = maxf(0.08,s.w*(0.54 if id=="mushrooms" else 0.87))
        contacts.append(s)
    contacts.resize(4)
    rock.material.set_shader_parameter("contacts",contacts)
    rock.material.set_shader_parameter("contact_count",amount)

func _locate(height: float, flank: float, space_limit := 0.47) -> void:
    var best := -INF
    for j in 52:
        var a := lerpf(0.13,PI-0.13,(j+_f(0.13,0.87))/52.0)
        var p := rock.surface(a,_f(0.726,0.858))
        var d := Vector3(cos(a),0,sin(a))
        var space := _room(p+Vector3.UP*0.095)
        for k in range(1,4):
            space = minf(space,_room(p+(Vector3.UP+d*0.48)*(height*k/3.0)))
        var score := minf(space_limit,space)+0.253*sin(a)+flank*absf(cos(a))+_f(0,0.046)
        if score > best:
            best = score
            bearing = a
            seat = p
    seat = rock.pin(seat)
    if not seat.is_finite():
        seat = rock.pin(rock.surface(bearing,0.73))
    out = Vector3(cos(bearing),0,sin(bearing))
    across = out.cross(Vector3.UP)

func grow(root: Node3D) -> void:
    var roll := rng.randf()
    if roll < 0.16:
        _moss()
    elif roll < 0.32:
        _fern()
    elif roll < 0.48:
        _mushrooms()
    elif roll < 0.64:
        _bubbles()
    if mesh.positions.is_empty():
        return
    var mat := ShaderMaterial.new()
    if id == "bubbles":
        mat.shader = load("res://shaders/astra/bubbles.gdshader")
        mat.render_priority = 2
    elif id == "moss":
        _shade_roots()
        mat.shader = load("res://shaders/astra/moss.gdshader")
        mat.set_shader_parameter("moss_color",load("res://assets/textures/concrete_moss/concrete_moss_diff_1k.jpg"))
        mat.set_shader_parameter("moss_normal",load("res://assets/textures/concrete_moss/concrete_moss_nor_gl_1k.jpg"))
    else:
        _shade_roots()
        mat.shader = load("res://shaders/astra/garden.gdshader")
        mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mesh.finish(root,"Garden",mat)

func _tri(a: Vector3,b: Vector3,c: Vector3,n: Vector3,color: Color,kind := 0.0) -> void:
    mesh.triangle(a,b,c,n,color,Vector2(kind,0))

# Tapered stems, with a continuous frame along bends and curls.
func _tube(path: PackedVector3Array, widths: PackedFloat32Array, bottom: Color,
        top: Color, steps := 7, kind := 0.0) -> void:
    var u := Vector3.BACK
    var prev := PackedVector3Array()
    for j in path.size():
        var d := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
        u = u.slide(d)
        if u.length_squared() < 0.00001:
            u = Vector3.RIGHT.slide(d)
        u = u.normalized()
        var v := d.cross(u)
        var row := PackedVector3Array()
        for i in steps:
            var a := TAU*i/steps
            row.append(path[j]+(cos(a)*u+sin(a)*v)*widths[j])
        if j>0:
            var col := bottom.lerp(top,float(j)/(path.size()-1))
            for i in steps:
                var n := row[i-1]+row[i]-2*path[j]
                _tri(prev[i-1],prev[i],row[i],n,col,kind)
                _tri(row[i],row[i-1],prev[i-1],n,col,kind)
        prev = row

func _moss() -> void:
    _locate(0.24,0.041,0.38)
    var best := 0.0
    var hue := _f(0.24,0.81)
    # A main seam on the front and a short, broken seam on the other lip.
    for j in 23:
        var q := (j+1)*0.5*(1 if j%2==0 else -1)
        var a := bearing+q*0.113 if j<16 else PI-bearing+(j-19)*0.145
        var p := seat if j==0 else rock.surface(a,_f(0.72,0.933))
        if not p.is_finite():
            continue
        var r := _f(0.211,0.285) if j==0 else _f(0.09,0.218)*(1.0-0.017*j)
        var space := _room(p+Vector3.UP*0.066)
        r = minf(r,space*0.91)
        if r<0.064:
            continue
        if j>0:
            p = rock.pin(p)
        if not p.is_finite():
            continue
        var h := r*_f(0.59,0.91)
        var first := mesh.positions.size()
        _reserve(p,r+0.104)
        _cushion(p-Vector3.UP*h*0.161,r,h,clampf(hue+_f(-0.3,0.3),0.0,1.0))
        _guard(first,p,1.45*r+0.118)
        if r>best:
            best = r
            marker = p+Vector3(0,h*0.73,r*0.39)
    if best>0:
        id = "moss"
        label = "Moss"

func _bulge(a: float, phase: float) -> float:
    return 1.0+0.118*sin(3*a+phase)+0.085*sin(6*a-0.6*phase)+0.026*sin(15*a+phase)

func _cushion(p: Vector3,r: float,h: float,tone: float) -> void:
    var phase := _f(0,TAU)
    var count := 28
    var prev := PackedVector3Array()
    for j in 10:
        var t := -PI/2.0+j*PI/9.0
        var row := PackedVector3Array()
        for i in count:
            var a := TAU*i/count
            var wave := _bulge(a,phase)
            var v := Vector3(cos(a)*r*wave*cos(t),h*sin(t),sin(a)*r*0.81*wave*cos(t))
            row.append(p+v*(1.0+_f(-0.063,0.061)))
        if j>0:
            for i in count:
                var first := mesh.positions.size()
                var n := row[i]-p
                _tri(prev[i-1],prev[i],row[i],n,Color.WHITE)
                _tri(row[i],row[i-1],prev[i-1],n,Color.WHITE)
                for k in range(first,mesh.positions.size()):
                    var v := mesh.positions[k]-p
                    mesh.normals[k] = (v*Vector3(1,r/h,1.11)).normalized()
                    mesh.tints[k] = Color(smoothstep(-0.30,0.8,v.y/h),tone,0)
        prev = row
    # Short velvet pile shares a soft normal with the underlying hummock.
    # Preserve the physical silhouette at grazing angles without long blades.
    for i in int(119+13200*r*r):
        var a := i*2.39996323
        var v := _f(-0.16,1.0)
        var span := sqrt(1.0-v*v)
        var ray := Vector3(cos(a),0,sin(a))
        var wave := _bulge(a,phase)
        var d := Vector3(ray.x*r*wave*span,h*v,ray.z*r*0.81*wave*span)
        var point := p+d*0.952
        var leaf := (d.normalized()+Vector3.UP*_f(0.26,1.18)).normalized()
        var x := Vector3(-ray.z,0,ray.x)*_f(0.0028,0.0086)
        var end := point+leaf*_f(0.013,0.031)
        var first := mesh.positions.size()
        var col := Color(smoothstep(-0.43,0.87,v),tone,_f(0.26,1))
        _tri(point-x,point+x,end,ray+leaf,col)
        _tri(point-ray*x.length(),point+ray*x.length(),end,leaf,col)
        for k in range(first,mesh.positions.size()):
            mesh.normals[k] = leaf
        if i%131==0 and v>0.38:
            var neck := point+(Vector3.UP+leaf)*_f(0.026,0.056)
            _tube(PackedVector3Array([point,point.lerp(neck,0.54)+x,neck,neck+leaf*0.009,neck+leaf*0.025]),
                    PackedFloat32Array([0.0029,0.0024,0.002,0.0058,0.001]),Color("56351c"),Color("c98b37"),5,1)

# A bent rachis with alternating, folded pinnae. Lobes are shaped in the
# leaf plane then twisted together, so both faces stay legible in a turn.
func _pinna(p: Vector3,d: Vector3,blade: Vector3,n: Vector3,len: float,age: float) -> void:
    var pulse := _f(0,TAU)
    var width := len*_f(0.135,0.183)
    var tip := Color("28a461").lerp(Color("bedc40"),age*age)
    var dark := Color("11563d").lerp(Color("35832d"),_f(0.04,0.89))
    var prev := [p,p,p]
    for j in range(1,16):
        var t := j/15.0
        var mid := p+len*(d*t+blade*(0.14*t*t)+n*(0.077*sin(t*4.4+pulse)-0.077*sin(pulse)))
        var wide := width*pow(maxf(0,sin(PI*pow(t,0.79))),0.62)
        var u := blade.rotated(d,0.42*sin(t*3.1+pulse))
        var rib := (1.0 if j%2==0 else 0.59)
        var left := mid+wide*(u*rib-n*0.23+d*0.37)
        var right := mid-wide*(u*(1.59-rib)+n*0.28-d*0.26)
        var row := [left,mid,right]
        for k in 2:
            var col := dark.lerp(tip,0.10+0.66*t+0.18*k)
            _tri(prev[k],row[k],row[k+1],n,col,1)
            _tri(prev[k],row[k+1],prev[k+1],n,col,1)
        if j<13:
            var edge := u*0.0025*(1.0-t)
            _tri(prev[1],mid+edge+n*0.0014,mid-edge+n*0.0014,n,tip,1)
        prev = row

func _frond(base: Vector3,lean: Vector3,size: float,arching: float) -> Vector3:
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    var orient := _f(-0.15,0.21)
    var skew := lean.cross(Vector3.UP)
    for i in 41:
        var t := i/40.0
        var y := (1.45*t-(0.43+0.34*arching)*t*t*t)
        var x := 0.065*t+(0.52+0.44*arching)*t*t
        var center := base+size*(Vector3.UP*y+lean*x+skew*orient*t*t)
        path.append(center)
        widths.append(size*lerpf(0.020,0.003,t))
    _tube(path,widths,Color("69622a"),Color("cbe750"),8,1)
    for i in 13:
        for side: int in [-1,1]:
            var j := 7+i*2+roundi(i*0.51)+(1 if side==1 else 0)
            var t := j/40.0
            var shaft := (path[j+1]-path[j-1]).normalized()
            var lateral := Vector3(shaft.y,-shaft.x,0).normalized().rotated(shaft,0.36*sin(4*t)+orient+0.09*side)
            var n := lateral.cross(shaft).normalized()
            var d := (lateral*side+shaft*_f(0.32,0.83)+n*_f(-0.13,0.17)).normalized()
            var blade := n.cross(d).normalized()
            var len := size*(0.055+0.259*sin(PI*pow(t,0.77)))*_f(0.81,1.14)
            while len>0.066 and _room(path[j]+d*len)<0.06:
                len *= 0.73
            if len>0.06 and _room(path[j]+d*len*0.56)>0.046:
                _pinna(path[j],d,blade,n,len,t)
    var end := (path[40]-path[39]).normalized()
    _pinna(path[40],end,end.cross(Vector3.BACK).normalized(),Vector3.BACK,0.116*size,0.94)
    return path[24]

func _crozier(p: Vector3,v: Vector3,h: float) -> void:
    # Turn an unfurling tip away from the adjacent quartz.
    if _room(p+h*(Vector3.UP+v*0.27))<0.124:
        v = out
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    for i in 19:
        var t := float(i)/18.0
        path.append(p+h*(Vector3.UP*t+v*0.108*sin(1.81*t)))
        widths.append(0.018-0.007*t)
    var center := path[18]+v*(h*0.162)
    for i in range(1,57):
        var t := i/56.0
        var theta := t*TAU*1.53
        var r := h*0.162*(1.0-0.88*t)
        var normal_at := Vector3.UP*sin(theta)-v*cos(theta)
        var q := center+normal_at*r
        path.append(q)
        widths.append(lerpf(0.012,0.023,t))
        if i%2==0 and i<32:
            var lateral := Vector3.BACK.cross(normal_at)
            var end := q+normal_at*0.037+Vector3.BACK*_f(0,0.026)
            _tri(q-lateral*0.022,q+lateral*0.022,end,Vector3.BACK,Color("a5cc37"),1)
    _tube(path,widths,Color("759129"),Color("d4d945"),8,1)

func _fern() -> void:
    _locate(1.15,0.39,0.42)
    if not seat.is_finite():
        return
    var side := 1.0 if seat.x >= 0.0 else -1.0
    var outward := Vector3(side*0.9,0,0.34).normalized()
    var p := seat - Vector3.UP*0.085
    _reserve(seat,0.355)
    marker = _frond(p,outward,_f(1.03,1.36),_f(-0.22,0.31))
    var lower := Vector3(side*_f(0.25,0.82),0,0.95).normalized()
    _frond(p+Vector3.BACK*0.025,lower,_f(0.57,0.89),_f(0.75,1.16))
    _crozier(p+Vector3.BACK*0.057,Vector3(-side,0,0.32).normalized(),_f(0.57,0.78))
    _crozier(p+outward*0.037+Vector3.BACK*0.038,outward,_f(0.4,0.54))
    _guard(0,seat+Vector3.UP*0.68,1.67)
    id = "fern"
    label = "Fern"

# Successive stages of one colony. The stem widens into a ragged veil
# just below the cap. A second, pleated surface joins the rolled edge.
func _cap(p: Vector3,axis: Vector3,r: float,mature: float,scarlet: Color) -> Vector3:
    var h := r*lerpf(1.48,0.61,mature)
    var phase := _f(0,TAU)
    var u := Vector3.RIGHT.slide(axis).normalized()
    var v := axis.cross(u)
    var slices := 64
    var prev := PackedVector3Array()
    for j in 17:
        var t := j/16.0
        var theta := t*lerpf(2.12,1.79,mature)
        var row := PackedVector3Array()
        for i in slices:
            var a := TAU*i/slices
            var wave := 0.058*sin(3*a+phase)+0.029*sin(7*a-2*phase)
            var rim := (1.0+wave+0.026*sin(2*a-phase))*sin(theta)
            var y := (cos(theta)+0.15*mature*exp(-7.3*t*t)+wave*t*t*1.76)
            row.append(p+(u*cos(a)+v*sin(a))*r*rim+axis*(y*h))
        if j>0:
            var col := scarlet.lerp(Color("ff9c36"),0.52*pow(t,4.0))
            col = col.lerp(Color("ffdda3"),smoothstep(0.90,1.0,t)*0.82)
            for i in slices:
                var n := (row[i]-p).slide(axis)*h/(r*r)+axis*cos(theta)
                var start := mesh.positions.size()
                _tri(prev[i-1],prev[i],row[i],n,col,3)
                _tri(row[i],row[i-1],prev[i-1],n,col,3)
                for k in range(start,mesh.positions.size()):
                    var d := mesh.positions[k]-p
                    mesh.normals[k] = (d.slide(axis)*h/(r*r)+axis*d.dot(axis)/h).normalized()
        prev = row
    var rim := prev
    for j in range(1,6):
        var t := j/5.0
        var row := PackedVector3Array()
        for i in slices:
            var rib := (0.08 if i%2==0 else 0.0)+0.07
            row.append(rim[i].lerp(p-axis*r*0.17,t)-axis*r*rib*sin(t*PI))
        for i in slices:
            var fold := Color("ffdda2") if i%2==0 else Color("ea9762")
            _tri(prev[i-1],prev[i],row[i],-axis,fold,2)
            _tri(row[i],row[i-1],prev[i-1],-axis,fold,2)
        prev = row
    return p+axis*h*0.77+v*signf(v.z)*r*0.67

func _mushroom(base: Vector3,lean: Vector3,h: float,r: float,mature: float,tint: Color) -> Vector3:
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    var first := mesh.positions.size()
    var bend := _f(-0.15,0.15)
    var sway := across*bend-out*0.072
    var axis := (Vector3.UP+lean*0.72+Vector3.BACK*_f(-0.22,0.21)).normalized()
    var top := base+(Vector3.UP+lean)*h
    var clear := _room(top)
    if clear < r*1.24:
        lean += out*maxf(0.0,r*1.24-clear)/h
        top = base+(Vector3.UP+lean)*h
    for j in 25:
        var t := j/24.0
        var w := 0.146+0.174*exp(-21.0*t*t)+0.064*t
        w += 0.184*mature*exp(-670.0*(t-0.64)*(t-0.64))
        path.append(base.lerp(top,t)+h*sway*sin(t*PI)+Vector3.UP*r*(0.39*t-0.31*(1.0-t)))
        widths.append(w*r)
    _tube(path,widths,Color("623236"),Color("ffefb9"),14,2)
    _reserve(base,r+0.167)
    var mark := _cap(top,axis,r,mature,tint)
    _guard(first,(base+top)*0.5,base.distance_to(top)*0.5+1.79*r)
    return mark

func _mushrooms() -> void:
    _locate(0.69,0.17,0.53)
    if not seat.is_finite():
        return
    var side := 1.0 if _f(0,1)<0.5 else -1.0
    var tint := Color("b71932").lerp(Color("fe5d0e"),_f(0.01,0.94))
    var size := _f(0.85,1.12)
    var lean := out*_f(0.14,0.35)-across*_f(0.05,0.28)*side
    marker = _mushroom(seat,lean,0.61*size,0.272*size,_f(0.84,1.0),tint)
    var k: Array[float] = [0.26,-0.23,0.084]
    var h: Array[float] = [0.363,0.244,0.147]
    var rad: Array[float] = [0.17,0.132,0.084]
    var age: Array[float] = [0.32,0.04,0.12]
    for j in 3:
        var shift := across*k[j]*side+out*(0.17 if j==2 else _f(0.009,0.091))
        var p := rock.pin(seat+shift*size)
        if not p.is_finite() or _room(p)<0.071:
            p = rock.pin(seat+shift*0.59)
        if not p.is_finite() or _room(p)<0.048:
            continue
        var s := size*_f(0.90,1.07)
        var drift := (across*k[j]*1.47*side+out*_f(0.29,0.51))
        _mushroom(p,drift,h[j]*s,rad[j]*s,age[j],tint.lerp(Color("ff7326"),_f(0,0.73)))
    id = "mushrooms"
    label = "Mushrooms"

# Bubbles share one transparent surface. Their centres are offset from the
# sampled rim, with clearance for the entire sphere and its small drift.
func _bubble(p: Vector3,r: float,biggest: bool) -> void:
    var columns := 32 if r>0.08 else 18
    var rows := columns/2.0
    var tint := Color(_f(0,1),_f(0,1),0 if biggest else _f(0.39,1))
    var prev := PackedVector3Array()
    for j in range(int(rows)+1):
        var t := PI*(j/rows-0.5)
        var row := PackedVector3Array()
        for i in columns:
            var a := TAU*i/columns
            row.append(Vector3(cos(a)*cos(t),sin(t),sin(a)*cos(t)))
        if j>0:
            for i in columns:
                var a := prev[i-1]
                var b := prev[i]
                var c := row[i-1]
                var d := row[i]
                if j>1:
                    mesh.vertex(p+a*r,a,tint)
                    mesh.vertex(p+b*r,b,tint)
                    mesh.vertex(p+c*r,c,tint)
                if j<rows:
                    mesh.vertex(p+c*r,c,tint)
                    mesh.vertex(p+b*r,b,tint)
                    mesh.vertex(p+d*r,d,tint)
        prev = row

func _bubbles() -> void:
    _locate(0.78,0.27,0.44)
    if not seat.is_finite():
        return
    var cloud := PackedVector4Array()
    var highest := _f(1.05,1.52)
    var spread := _f(0.22,0.34)
    for vent in 2:
        var a := bearing if vent==0 else (PI-0.37 if bearing<PI/2 else 0.37)
        var forward := Vector3(cos(a),0,sin(a))
        var drift := forward.cross(Vector3.UP)
        var base := rock.surface(a,_f(0.83,0.94))
        var count := rng.randi_range(10,14) if vent==0 else rng.randi_range(5,9)
        for i in count:
            var radius := _f(0.026,0.079)
            var high := i==1 or (i==3 and vent==0)
            if i==0:
                radius = _f(0.144,0.171) if vent==0 else _f(0.087,0.129)
            elif i==1:
                radius = _f(0.067,0.105)
            elif i==2:
                radius = _f(0.084,0.118)
            for attempt in 14:
                var height := _f(0.116,0.64)+radius
                if i==0:
                    height = _f(0.37,0.61)
                if high:
                    height = highest*(1.0 if i==1 else 0.75)*_f(0.89,1.08)
                if vent==1:
                    height *= 0.77
                var q := base+forward*(_f(0.06,0.24)+0.23*height+0.009*attempt)
                q += Vector3.UP*height+drift*_f(-spread,spread)
                if _room(q)<radius+0.075:
                    continue
                var free := true
                for other in cloud:
                    var gap := q-Vector3(other.x,other.y,other.z)
                    if gap.length() < radius+other.w+0.072 or Vector2(gap.x,gap.y).length()<0.94*(radius+other.w):
                        free = false
                        break
                if not free:
                    continue
                if cloud.is_empty():
                    marker = q+normal*radius
                _bubble(q,radius,cloud.is_empty())
                cloud.append(Vector4(q.x,q.y,q.z,radius))
                if height<0.58+radius:
                    _reserve(q,radius+0.24)
                break
    if not cloud.is_empty():
        id = "bubbles"
        label = "Gas bubbles"
