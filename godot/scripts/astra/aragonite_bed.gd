## A limestone nodule bounded by joint planes, then split along bedding
## and weathered. One surface is used both to seat roots and to cast rays.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SLAB := preload("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg")
const CRUST := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const GRAIN := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const NAMES := ["blue_limestone","iron_limestone","green_marl"]
const CORE := [Vector3(0.078,0.098,0.124),Vector3(0.147,0.093,0.071),Vector3(0.068,0.101,0.094)]
const SKIN := [Vector3(0.159,0.157,0.146),Vector3(0.24,0.156,0.089),Vector3(0.148,0.146,0.107)]
const SCALE := 64.0
const RES := 8

var dim: Vector3
var frame: Basis
var mesh := Batch.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var terrain := TriangleMesh.new()
var seams := PackedVector4Array()
var colour: int
var shear: Vector3
var along: Vector3
var offset: float
var crust: Vector3
var core: Vector3
var cells := {}
var planes: Array[Plane] = []
var ages := PackedFloat32Array()

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int, slope: Basis, size: Vector3) -> void:
    rng.seed = sd ^ 0x31fc46b2
    dim=size
    frame=slope
    colour=rng.randi_range(0,2)
    crust=SKIN[colour]*_r(0.86,1.14)
    core=CORE[colour]*_r(0.77,1.13)
    noise.seed=rng.randi_range(-10000000,10000000)
    noise.frequency=_r(1.47,2.1)
    noise.fractal_octaves=4
    noise.fractal_gain=0.54
    offset=_r(0.17,5.87)
    shear=Vector3(_r(-0.49,0.51),1.0,_r(-0.36,0.31))
    along=Vector3(_r(0.63,1.0),_r(-0.31,0.21),_r(-0.92,0.93)).normalized()
    _quarry()
    cells.clear()
    terrain.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*mesh.positions)

# Horizontal coordinates measured as fractions of the two axes.
func sample(x: float,z: float) -> Vector3:
    var start := frame*Vector3(dim.x*x,dim.y*1.6,dim.z*z)*SCALE
    var hit := terrain.intersect_segment(start,start-4.1*SCALE*dim.y*frame.y)
    return hit.position/SCALE if not hit.is_empty() else Vector3.INF

func seat(x: float,z: float,radius := 0.0) -> Vector3:
    for k in 10:
        var p := sample(x,z)
        if p.is_finite() and p.dot(frame.y)>-0.37*dim.y:
            if radius>0.0: shade(p,radius)
            return p
        x*=0.86
        z*=0.86
    return frame*Vector3(0,-0.09,0)

# Reserve a cone above the broken face. The finite segment check catches
# a second ledge in front of a low ray even on a steeply tilted slab.
func emerging(site: Vector3,axis: Vector3,reach: float) -> Vector3:
    var up := frame.y
    var d := (axis+up*maxf(0.0,0.44-axis.dot(up))).normalized()
    var start := (site+0.007*up)*SCALE
    for i in 3:
        if terrain.intersect_segment(start,start+reach*SCALE*d).is_empty(): break
        d=(d+up*0.49).normalized()
    return d

func shade(root: Vector3,radius: float) -> void:
    var spot := Vector4(root.x,root.y,root.z,radius)
    if seams.size()<24:
        seams.append(spot)
        return
    # Comb roots are planted after the fine druse. Keep the broadest
    # contacts regardless of construction order.
    var least := 0
    for i in range(1,seams.size()):
        if seams[i].w<seams[least].w: least=i
    if radius>seams[least].w: seams[least]=spot

# Coordinates for the joint planes are normalised about the middle of
# the rock. Moving the joints changes the silhouette on every find.
func _cut(n: Vector3, d: float, surface: float) -> void:
    planes.append(Plane(n,d).normalized())
    ages.append(surface)

func _quarry() -> void:
    var sides := rng.randi_range(6,9)
    var slant := _r(-0.33,0.33)
    for i in sides:
        var a := offset+TAU*(i+_r(-0.24,0.24))/sides
        var n := Vector3(cos(a),_r(-0.39,0.32),sin(a))
        _cut(n,_r(0.76,1.01),_r(0.06,0.46))
    _cut(Vector3(_r(-0.17,0.17),1,_r(-0.23,0.19)),0.52,1.0)
    _cut(Vector3(_r(-0.31,0.32),-1,_r(-0.23,0.29)),_r(0.46,0.71),0.04)
    for i in 5:
        var a := offset+TAU*(i+_r(-0.37,0.29))/5
        var n := Vector3(cos(a),1.0,sin(a))
        _cut(n*Vector3(0.68,1,0.68),_r(0.67,1.02),_r(0.67,0.94))
    for i in 6:
        var a := offset*0.68+TAU*(i+_r(-0.18,0.25))/6
        var n := Vector3(cos(a)+slant,-_r(0.71,1.58),sin(a))
        _cut(n,_r(0.75,1.14),_r(0.0,0.24))
    var points := Geometry3D.compute_convex_mesh_points(planes)
    for i in planes.size():
        var boundary := planes[i]
        var polygon := []
        var c := Vector3.ZERO
        for p in points:
            if absf(boundary.distance_to(p))<0.00005:
                c+=p
                polygon.append(p)
        if polygon.size()<3: continue
        c/=polygon.size()
        var u: Vector3=(polygon[0]-c).normalized()
        var v := boundary.normal.cross(u)
        polygon.sort_custom(func(a: Vector3,b: Vector3) -> bool:
            return atan2((a-c).dot(v),(a-c).dot(u))<atan2((b-c).dot(v),(b-c).dot(u)))
        var out := (boundary.normal/dim).normalized()
        var raw := _r(0.82,1.14)
        for j in polygon.size():
            _panel(c,polygon[j-1],polygon[j],out,ages[i],raw)

func _worn(q: Vector3) -> Vector3:
    var key := Vector3i((q*80000.0).round())
    if cells.has(key): return cells[key]
    var p := (q-Vector3.UP*0.49)*dim
    var broad := noise.get_noise_3dv(p)
    var grain := noise.get_noise_3dv(p*3.93+Vector3.ONE*offset)
    var dry := 0.72+0.38*smoothstep(-0.23,0.35,q.y)
    var bed := p.dot(shear)+0.044*broad
    var s := absf(sin(bed*9.31+offset))
    var split := 1.0-smoothstep(0.02,0.22,s)
    var joint := p.dot(along)+0.049*broad+0.022*grain
    var nick := 1.0-smoothstep(0.0,0.061,absf(joint-0.18))
    var throw_v := smoothstep(-0.045,0.038,joint+0.24)-0.58
    var shift := 0.103*broad+0.046*grain-0.064*split-0.092*nick
    p += q.normalized()*dim*dry*shift
    p.y += 0.069*throw_v+0.013*grain+0.006*split
    p.z += 0.026*smoothstep(-0.05,0.04,bed+0.35)-0.014
    var result := frame*p
    cells[key]=result
    return result

func _panel(a: Vector3,b: Vector3,c: Vector3,n: Vector3,age: float,factor: float) -> void:
    var last := PackedVector3Array()
    var plane := n.octahedron_encode()
    var colour_v := Color(age,factor*0.79,0.0,1.0)
    for line in RES+1:
        var row := PackedVector3Array()
        for j in line+1:
            var p := (a*(RES-line)+b*(line-j)+c*j)/float(RES)
            row.append(_worn(p))
        for j in line:
            _wall(last[j],row[j],row[j+1],colour_v,plane)
            if j>0:
                _wall(last[j-1],row[j],last[j],colour_v,plane)
        last=row

# Keep the polygon's winding across undercuts where a local normal can
# legitimately point away from the original supporting plane.
func _wall(a: Vector3,b: Vector3,c: Vector3,tone: Color,plane: Vector2) -> void:
    var n := (b-a).cross(c-a).normalized()
    mesh.vertex(a,n,tone,plane)
    mesh.vertex(c,n,tone,plane)
    mesh.vertex(b,n,tone,plane)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite_bed.gdshader")
    mat.set_shader_parameter("bedrock",SLAB)
    mat.set_shader_parameter("grain",GRAIN)
    mat.set_shader_parameter("rind",CRUST)
    mat.set_shader_parameter("core",core)
    mat.set_shader_parameter("skin",crust)
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("slope",shear)
    mat.set_shader_parameter("fault",along)
    mat.set_shader_parameter("shift",offset)
    mat.set_shader_parameter("extent",dim)
    var roots := seams.duplicate()
    roots.resize(24)
    mat.set_shader_parameter("roots",roots)
    mesh.finish(parent,"Limestone",mat,"base")
    parent.set_meta("rock_mineral",NAMES[colour])

# The worker keeps a tiny height map of this exact crust for rays that
# reach the floor. A zero value means there is no rock under the sample.
func bind(glass: ShaderMaterial) -> void:
    const SIZE := 56
    var raw := PackedByteArray()
    raw.resize(SIZE*SIZE)
    var inv := frame.transposed()
    for j in SIZE:
        var z := ((j+0.5)/SIZE-0.5)*3.2
        for i in SIZE:
            var x := ((i+0.5)/SIZE-0.5)*3.2
            var point := sample(x,z)
            if point.is_finite():
                var h := (inv*point).y/dim.y
                raw[j*SIZE+i] = clampi(roundi((0.71+0.38*h)*255),1,255)
    var image := Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_R8,raw)
    glass.set_shader_parameter("map_y",ImageTexture.create_from_image(image))
    glass.set_shader_parameter("bed_axes",inv)
    glass.set_shader_parameter("bed_dims",dim)
    glass.set_shader_parameter("chips_map",SLAB)
    glass.set_shader_parameter("patina",crust)
    glass.set_shader_parameter("bed_offset",offset)

# Measure in the card's vertical direction, even on a tilted rock.
# Project each crystal separately so a notch between two fans stays open.
func publish(root: Node3D,glass: PackedVector3Array,ends: PackedInt32Array,
        solids: Array,flexing: bool) -> void:
    Survey.publish(root,glass,[mesh.positions]+solids)
    root.set_meta("life_top",[terrain,SCALE])
    root.set_meta("companion_slot",{})
    var field := Survey.Field.new()
    var start := 0
    for stop in ends:
        _outline(field,glass,start,stop,0.0)
        start=stop
    for i in solids.size():
        var v: PackedVector3Array = solids[i]
        var margin := 0.0
        if flexing and i<2: margin=0.16 if i==0 else 0.34
        var group := 216 if margin>0.0 else 72
        for j in range(0,v.size(),group):
            _outline(field,v,j,mini(j+group,v.size()),margin)
    root.set_meta("life_field",{outlines=field.outlines})
    var rock := (root.get_node("Limestone") as MeshInstance3D).get_aabb()
    var mask := Survey.Mask.new(field,rock.get_center(),maxf(rock.size.x,rock.size.z))
    _landings(root,mask,rock)

func _outline(field: Survey.Field,v: PackedVector3Array,start: int,stop: int,margin: float) -> void:
    var points := PackedVector2Array()
    for k in range(start,stop): points.append(Vector2(v[k].x,v[k].z))
    if margin>0.0:
        var box := Rect2(points[0],Vector2.ZERO)
        for p in points: box=box.expand(p)
        box=box.grow(margin)
        points=PackedVector2Array([box.position,box.position+Vector2(box.size.x,0),
                box.end,box.position+Vector2(0,box.size.y)])
    field.add(points)

func protect_buds(root: Node3D) -> void:
    var field := Survey.Field.new()
    for part in root.get_children():
        if not part.has_meta("sprout"): continue
        var box: AABB = part.transform*part.get_aabb()
        var a := Vector2(box.position.x,box.position.z)
        var b := Vector2(box.end.x,box.end.z)
        field.add(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]))
    root.get_meta("life_field").outlines.append_array(field.outlines)

# Combine the conservative projection mask with actual hits on the bed.
# The two passes compute a lower bound (in grid cells) to the nearest
# blocked square in any direction, including diagonal obstacles.
func _landings(root: Node3D,mask: Survey.Mask,rock: AABB) -> void:
    const SIDE := Survey.Mask.SIDE
    const N := SIDE/4
    var room := PackedByteArray()
    room.resize(N*N)
    var points := {}
    var step := 4.0/mask.scale_v
    for y in range(1,N-1):
        for x in range(1,N-1):
            var q := mask.origin+Vector2(x+0.5,y+0.5)*step
            var p := Vector3(q.x,rock.end.y+0.3,q.y)
            var hit := terrain.intersect_segment(p*SCALE,(p-Vector3.UP*(rock.size.y+0.6))*SCALE)
            if hit.is_empty() or hit.normal.y<0.58: continue
            var free := true
            for j in 4:
                var k := (4*y+j)*SIDE+4*x
                if mask.occupied[k] or mask.occupied[k+1] or mask.occupied[k+2] or mask.occupied[k+3]:
                    free=false
                    break
            if not free: continue
            var i := y*N+x
            points[i]=[hit.position/SCALE,hit.normal]
            room[i]=1+mini(mini(room[i-N-1],room[i-N]),mini(room[i-N+1],room[i-1]))
    var small := []
    var dense := []
    for i in range(N*N-N-1,N,-1):
        if room[i]==0: continue
        room[i]=mini(room[i],1+mini(mini(room[i+N-1],room[i+N]),mini(room[i+N+1],room[i+1])))
        var seat_v: Array = points[i]
        seat_v.append((float(room[i])-0.53)*step)
        dense.append(seat_v)
        if i%7==0: small.append(seat_v)
    root.set_meta("life_spots",small)
    root.set_meta("life_area",dense)
