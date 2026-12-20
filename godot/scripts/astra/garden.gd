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
var with_moss := false
var colony_start := -1
var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var scans := ArrayMesh.new()
var beads := PackedVector4Array()
var marble: ShaderMaterial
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
        # A mushroom needs its full cap radius above ground. At the base
        # only its stem competes for space with the underlying moss.
        var radius := 0.53*s.w if colony_start>=0 and i>=colony_start else s.w
        space = minf(space,p.distance_to(Vector3(s.x,s.y,s.z))-radius)
    return space

func _reserve(p: Vector3, r: float) -> void:
    minerals.seats.append(Vector4(p.x,p.y,p.z,r))

# Clip only the fringe of an individual plant if a leaflet or cap reaches
# the safety shell. Bounds let most stem / cushion pairs exit immediately.
func _guard(points: PackedVector3Array, first: int, center: Vector3, extent: float) -> void:
    for i in starts.size():
        var d := spans[i]
        var inv := 1.0/maxf(0.000001,d.length_squared())
        var p := center-starts[i]
        var near := p-d*clampf(p.dot(d)*inv,0.0,1.0)
        var r := sizes[i]*1.106+0.006
        if near.length_squared()>(r+extent)*(r+extent):
            continue
        for k in range(first,points.size()):
            p = points[k]-starts[i]
            var delta := p-d*clampf(p.dot(d)*inv,0.0,1.0)
            if delta.length_squared()<r*r:
                points[k] += delta.normalized()*r-delta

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

func grow(root: Node3D, beneath := -1) -> void:
    colony_start = beneath
    var roll := rng.randf() if beneath<0 else 0.0
    if roll < 0.16:
        _moss()
    elif roll < 0.32:
        _fern()
    elif roll < 0.48:
        with_moss = roll < 0.36
        _mushrooms()
    elif roll < 0.64:
        _bubbles()
    if scans.get_surface_count()>0:
        _shade_roots()
        var plant := MeshInstance3D.new()
        plant.name = "Garden"
        plant.mesh = scans
        plant.set_meta("gene",id)
        root.add_child(plant)
        return
    if mesh.positions.is_empty():
        return
    var mat := ShaderMaterial.new()
    if id == "bubbles":
        mat.shader = load("res://shaders/astra/bubbles.gdshader")
        mat.render_priority = 2
        marble = mat
        _shade_roots()
        mat.set_shader_parameter("bed",Vector3(rock.tilt,rock.width,rock.depth))
        mat.set_shader_parameter("rock_map",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
        mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    elif id == "moss":
        if beneath<0:
            _shade_roots()
        mat.shader = load("res://shaders/astra/moss.gdshader")
        mat.set_shader_parameter("moss_color",load("res://assets/textures/concrete_moss/concrete_moss_diff_1k.jpg"))
        mat.set_shader_parameter("moss_normal",load("res://assets/textures/concrete_moss/concrete_moss_nor_gl_1k.jpg"))
    mesh.finish(root,"Garden" if beneath<0 else "Understory",mat,id)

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
        _guard(mesh.positions,first,p,1.45*r+0.118)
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

# Read the CPU arrays baked from each scan, keeping the scan's UV unwrap
# and tangent basis intact. No mesh/texture downloads in the card worker.
func _scan(name: String, p: Vector3, pose: Basis, group: int, focus: float) -> Vector3:
    var source := load("res://assets/astra/"+name+"_scan.res")
    var data: Array = source.get_meta("shape").duplicate()
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX].duplicate()
    var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL].duplicate()
    var ts: PackedFloat32Array = data[Mesh.ARRAY_TANGENT].duplicate()
    var normal_mat := pose.inverse().transposed()
    var tint := PackedColorArray()
    tint.resize(vs.size())
    var pick := 0
    var best := -INF
    var hue := _f(0.1,0.9)
    for i in vs.size():
        var v := vs[i]
        vs[i] = p+pose*v
        ns[i] = (normal_mat*ns[i]).normalized()
        var t := (pose*Vector3(ts[4*i],ts[4*i+1],ts[4*i+2])).normalized()
        ts[4*i] = t.x
        ts[4*i+1] = t.y
        ts[4*i+2] = t.z
        tint[i] = Color(clampf(v.y,0.0,1.0),hue,0)
        var score := -absf(v.y-focus)-0.25*absf(v.x)+0.13*(vs[i].z-p.z)
        if group==2:
            score = -absf(v.y-focus)-absf(vs[i].x-p.x)*0.45+(vs[i].z-p.z)*0.22
        if score>best:
            pick = i
            best = score
    _guard(vs,0,p+pose.y*0.49,pose.get_scale().length()*0.79)
    data[Mesh.ARRAY_VERTEX] = vs
    data[Mesh.ARRAY_NORMAL] = ns
    data[Mesh.ARRAY_TANGENT] = ts
    data[Mesh.ARRAY_COLOR] = tint
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/herbarium.gdshader")
    var path := "res://assets/specimen/"+("fungi/" if group==2 else "fern3d/")+name
    mat.set_shader_parameter("tissue",group)
    mat.set_shader_parameter("pigment",load(path+(".png" if group==1 else "_d.png")))
    if group!=1:
        mat.set_shader_parameter("relief",load(path+"_n.png"))
    scans.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    scans.surface_set_material(scans.get_surface_count()-1,mat)
    return vs[pick]

func _fern() -> void:
    _locate(1.15,0.44,0.44)
    if not seat.is_finite():
        return
    var side := 1.0 if seat.x >= 0.0 else -1.0
    var primary := "frond_a" if side>0.0 else "frond_b"
    var other := "frond_b" if side>0.0 else "frond_a"
    var h := _f(1.12,1.38)
    var tilt := _f(0.07,0.26)
    var pose := Basis(Vector3.BACK,-side*tilt)*Basis(Vector3.RIGHT,0.19-side*0.096)
    pose *= Basis(Vector3.UP,PI+_f(-0.21,0.25))*Basis.from_scale(Vector3(0.79,1,1)*h)
    _reserve(seat,0.37)
    marker = _scan(primary,seat-Vector3.UP*0.044,pose,0,0.54)
    pose = Basis(Vector3.BACK,-side*_f(0.62,0.91))*Basis(Vector3.RIGHT,0.56)
    pose *= Basis(Vector3.UP,PI-side*0.49)*Basis.from_scale(Vector3(0.72,1,1)*h*0.61)
    _scan(other,seat+out*0.022-Vector3.UP*0.046,pose,0,0.50)
    # Young woolly crown facing away from the longest blade.
    pose = Basis(Vector3.BACK,side*_f(0.28,0.50))*Basis(Vector3.RIGHT,0.13)
    pose *= Basis(Vector3.UP,-side*0.37)*Basis.from_scale(Vector3(1.09,1,0.9)*_f(0.68,0.83))
    _scan("shoot",seat+Vector3.BACK*0.054-Vector3.UP*0.059,pose,1,0.86)
    id = "fern"
    label = "Fern"

# Use a single local family per colony. Each age has its own rock contact,
# pose and thickness. The scan origin sits a few millimetres below the foot.
func _fruit(name: String, p: Vector3, lean: Vector3, h: float, girth: float) -> Vector3:
    var axis := (Vector3.UP+lean).normalized()
    var pose := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,_f(0,TAU))
    pose *= Basis.from_scale(Vector3(girth,1.0,girth)*h)
    _reserve(p,0.12+0.35*h)
    # The button scan includes the swollen underground foot.
    var buried := 0.30*h if name=="panther_2" else minf(0.059,0.115*h)
    return _scan(name,p-axis*buried,pose,2,0.94)

func _mushrooms() -> void:
    _locate(0.76,0.17,0.53)
    if not seat.is_finite():
        return
    var side := 1.0 if _f(0,1)<0.5 else -1.0
    var roll := rng.randf()
    var family: Array[String] = ["agaric_gold_a","agaric_gold_b","panther_2"]
    if roll<0.20:
        family = ["panther_0","panther_1","panther_2"]
    elif roll<0.40:
        family = ["bolete_wine","bolete_suede","bolete_wine"]
    elif roll<0.65:
        family = ["agaric_red","agaric_gold_b","panther_2"]
    var size := _f(0.90,1.08)
    var lean := out*_f(0.12,0.32)-across*_f(0.05,0.21)*side
    marker = _fruit(family[0],seat,lean,0.769*size,0.94)
    var lateral: Array[float] = [0.26,-0.243,0.091]
    var lengths: Array[float] = [0.483,0.351,0.233]
    var amount := 3 if rng.randf()<0.73 else 2
    for j in amount:
        var k := lateral[j]*side
        var shift := across*k+out*(0.183 if j==2 else _f(0.021,0.11))
        var p := rock.pin(seat+shift*size)
        if not p.is_finite() or _room(p)<0.086:
            p = rock.pin(seat+shift*0.63)
        if not p.is_finite() or _room(p)<0.06:
            continue
        var drift := across*k*1.14+out*_f(0.18,0.43)
        var girth := _f(0.96,1.14)+0.12*j
        _fruit(family[mini(j+1,2)],p,drift,lengths[j]*size*_f(0.91,1.07),girth)
    id = "mushrooms"
    label = "Mushrooms"

# A single transparent batch. UV holds the physical radius and resting
# state, and the colour channels encode the phase and amount of drift.
func _bubble(p: Vector3,r: float,resting: bool) -> void:
    var columns := 32 if r>0.109 else (24 if r>0.056 else 16)
    var rows := columns/2.0
    var tint := Color(_f(0,1),_f(0,1),0.0 if resting else _f(0.42,1))
    var uv := Vector2(r,1 if resting else 0)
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
                    mesh.vertex(p+a*r,a,tint,uv)
                    mesh.vertex(p+b*r,b,tint,uv)
                    mesh.vertex(p+c*r,c,tint,uv)
                if j<rows:
                    mesh.vertex(p+c*r,c,tint,uv)
                    mesh.vertex(p+b*r,b,tint,uv)
                    mesh.vertex(p+d*r,d,tint,uv)
        prev = row

func _free(p: Vector3,r: float,drift: float) -> bool:
    if not p.is_finite() or _room(p)<r+drift+0.009:
        return false
    for b in beads:
        var d := p-Vector3(b.x,b.y,b.z)
        var distance := r+b.w+drift+0.005
        if d.length_squared()<distance*distance:
            return false
        if Vector2(d.x,d.y).length() < 0.70*(r+b.w):
            return false
    return true

func _place(p: Vector3,r: float,resting: bool) -> void:
    if beads.is_empty():
        marker = p+normal*r
    _bubble(p,r,resting)
    beads.append(Vector4(p.x,p.y,p.z,r))
    if resting or p.y<0.44:
        _reserve(p,r+0.094)

func _bubbles() -> void:
    _locate(0.45,0.154,0.43)
    if not seat.is_finite():
        return
    var count := rng.randi_range(34,39)
    var anchored := rng.randi_range(20,24)
    var second := 2.67 if bearing<PI/2 else 0.47
    # First the largest lenses, then satellites in gaps along the lip.
    for i in anchored:
        var r := _f(0.023,0.063)
        if i==0:
            r = _f(0.168,0.201)
        elif i==1:
            r = _f(0.112,0.153)
        elif i<6:
            r = _f(0.073,0.113)
        for k in 20:
            var focus := second if i%3==1 else bearing
            var a := rng.randfn(focus,0.33) if k<6 else _f(0.06,PI-0.06)
            var foot := seat if i==0 and k==0 else rock.surface(a,_f(0.61,0.959))
            if not _free(foot+Vector3.UP*r,r,0.0):
                continue
            foot = rock.pin(foot)
            var p := foot+Vector3.UP*(r*0.93)
            if _free(p,r,0.0):
                _place(p,r,true)
                break
    # On a crowded front (pyrite or rosettes) follow the seam around the
    # sides. Fill gaps with small beads before putting any in the air.
    for k in 210:
        if beads.size()>=anchored:
            break
        var a := k*2.39996323
        if sin(a)<-0.57 and k<118:
            continue
        var r := _f(0.022,0.048)
        var foot := rock.surface(a,_f(0.65,0.97))
        if not _free(foot+Vector3.UP*r,r,0.0):
            continue
        var p := rock.pin(foot)+Vector3.UP*(r*0.93)
        if _free(p,r,0.0):
            _place(p,r,true)
    var ceiling := 1.0
    for j in starts.size():
        ceiling = maxf(ceiling,starts[j].y+spans[j].y+sizes[j]*0.82)
    ceiling = clampf((ceiling+rock.drop)*0.46,1.04,1.87)
    var n := count-beads.size()
    for j in n:
        var r := _f(0.027,0.074)
        if j==0:
            r = _f(0.128,0.176)
        elif j<4:
            r = _f(0.073,0.113)
        for k in 28:
            var level := pow(_f(0.08,0.88),1.85)
            if j<4:
                level = [0.33,0.94,0.68,0.44][j]
            var a := bearing if j%2==0 else second
            a += _f(-0.26,0.26)*(1.0+0.046*k)
            var h := r+0.135+(ceiling-r-0.135)*level
            var p := rock.surface(a,_f(0.81,0.965))+Vector3.UP*h
            p += Vector3(cos(a),0,sin(a))*(_f(0.0,0.19)+0.23*level+0.009*k)
            if _free(p,r,0.066):
                _place(p,r,false)
                break
    if not beads.is_empty():
        id = "bubbles"
        label = "Gas bubbles"
