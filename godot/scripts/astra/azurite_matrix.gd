## One closed piece of gossan, bleached marl or shale. Each break runs
## through several rows. The lip and underside share vertices with the
## sides. All planting and contact tests use the displaced triangles.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const STONE := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const CHIPS := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg")
const GRIT := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const BASE := [Vector3(0.102,0.032,0.012),Vector3(0.179,0.122,0.073),Vector3(0.063,0.052,0.041)]
const FRESH := [Vector3(0.321,0.167,0.078),Vector3(0.47,0.407,0.339),Vector3(0.125,0.148,0.159)]
const TYPES := ["ironstone","marl","shale"]
const SCALE := 32.0
const SIDE := 128
const STEPS := 6

var frame: Basis
var width: float
var depth: float
var thick: float
var family: int
var lip := PackedVector3Array()
var mesh := Batch.new()
var surface := TriangleMesh.new()
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var phase: float
var strike: Vector2
var breakage: Vector2
var sun: bool
var stain := Image.create_empty(SIDE,SIDE,false,Image.FORMAT_R8)
var span: float
var top_count: int
var spring: Image

func _init(sd: int, basis: Basis, size: Vector3, solar: bool) -> void:
    rng.seed = sd ^ 0x55be2f9
    frame = basis
    width = size.x
    depth = size.z
    thick = size.y
    span = 2.85*maxf(width,depth)
    sun = solar
    var style := rng.randf()
    family = 0 if style<0.44 else (1 if style<0.745 else 2)
    phase = _f(0.0,12.0)
    strike = Vector2(_f(-0.39,0.32),_f(-0.25,0.29))
    breakage = Vector2.from_angle(_f(-2.0,2.0))
    relief.seed = rng.randi_range(-10000000,10000000)
    relief.fractal_octaves = 4
    relief.frequency = _f(2.42,3.54)
    relief.fractal_gain = 0.58
    _carve()
    surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*mesh.positions)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

# This continuous displacement cuts across the block faces. On a
# sun-bearing slab the protected centre preserves the radial imprint.
func _surface(p: Vector3) -> Vector3:
    var u := Vector2(p.x/width,p.z/depth)
    var d := -p.y/thick
    var r := u.length()
    var major := relief.get_noise_3dv(p)
    var detail := relief.get_noise_3dv(p*3.35)
    var tooth := relief.get_noise_3dv(p*8.15)
    var split := u.dot(breakage)+0.23*sin(phase)+0.087*major
    var terrace := smoothstep(-0.116,-0.032,split)-0.50
    var strata := p.y+Vector2(p.x,p.z).dot(strike)+0.055*major
    var nick := 1.0-smoothstep(0.012,0.28,absf(sin(phase+strata*12.3)))
    var exposed := smoothstep(0.38,1.05,r)
    var side := exposed*(0.62+0.38*smoothstep(0.0,0.25,d))
    var branch := u.dot(breakage.orthogonal())+0.371*split+0.28*cos(phase)
    var step := smoothstep(0.26,0.39,branch+0.092*major)
    var ridge := -0.128*absf(split)-0.12*maxf(0.0,r-0.44)+0.124*terrace
    ridge += (0.46-step)*0.103*exposed
    var bottom := smoothstep(0.51,0.95,d)
    # Carry the broad break into the heel. Abruptly losing it just
    # below the lip folds a thin overhang back through its own edge.
    var upper := 1.0-0.58*smoothstep(0.07,1.11,d)
    var shoulder := smoothstep(0.0,0.21,d)
    var rough := 0.094*major+0.047*detail+0.024*tooth
    var flat := 1.0
    if sun: flat=lerpf(0.19,1.0,smoothstep(0.59,1.01,r)+bottom*(1.0-smoothstep(0.59,1.01,r)))
    var cut := (1.03*rough-0.078*nick-0.075*(1.0-smoothstep(0.0,0.115,absf(split))))*side
    cut*=1.0-0.34*shoulder
    p.x+=u.x*cut
    p.z+=u.y*cut
    p.y+=flat*(ridge*upper+rough*(0.84+0.32*bottom)-0.037*nick*side+bottom*(0.097*split-0.069*step))
    return frame*p

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-14: return
    n=n.normalized()
    mesh.vertex(a,n,tint)
    mesh.vertex(b,n,tint)
    mesh.vertex(c,n,tint)

func _join(prev: PackedVector3Array, row: PackedVector3Array, stain_v: float) -> void:
    for j in row.size():
        var a := prev[j-1]
        var b := row[j-1]
        var c := row[j]
        var d := prev[j]
        var dye := Color(stain_v,0.0,0.0)
        if b.distance_squared_to(d)<a.distance_squared_to(c):
            _tri(a,b,d,dye)
            _tri(b,c,d,dye)
        else:
            _tri(a,b,c,dye)
            _tri(a,c,d,dye)

func _band(a: PackedVector3Array, b: PackedVector3Array, count: int,
        prev: PackedVector3Array, exterior: float) -> PackedVector3Array:
    var row := prev
    for j in count:
        var ring := PackedVector3Array()
        for i in a.size():
            var p := a[i].lerp(b[i],float(j+1)/count)
            if j<count-1: p+= (b[i]-a[i])*_f(-0.22,0.22)/count
            ring.append(_surface(p))
        _join(row,ring,exterior)
        row=ring
    return row

func _line(polygon: PackedVector3Array) -> PackedVector3Array:
    var row := PackedVector3Array()
    for i in polygon.size():
        for j in STEPS:
            row.append(polygon[i-1].lerp(polygon[i],float(j)/STEPS))
    return row

func _carve() -> void:
    var sides := rng.randi_range(8,12)
    var edge := PackedVector3Array()
    var shoulder := PackedVector3Array()
    var joint := PackedVector3Array()
    var heel := PackedVector3Array()
    var top := PackedVector3Array()
    var bottom := PackedVector3Array()
    var origin := Vector3(_f(-0.14,0.11),0,_f(-0.16,0.14))
    var drift := Vector3(_f(-0.25,0.25),0,_f(-0.23,0.23))
    var angle := _f(0.0,1.45)
    var step := _f(0.24,0.47)
    var block := _f(0.25,0.74)
    for i in sides:
        var v := Vector2.from_angle(TAU*(i+_f(-0.14,0.14))/sides+angle)
        var r := lerpf(1.0,1.0/v.abs()[v.abs().max_axis_index()],block)
        var point := Vector3(v.x*width,0,v.y*depth)*r*_f(0.87,1.11)
        var cut := step*signf(v.dot(breakage))
        var shift := Vector3(v.y,0,-v.x)*_f(-0.14,0.14)
        top.append(origin)
        bottom.append(drift-Vector3.UP*thick*1.03)
        edge.append(point)
        shoulder.append(point*_f(0.93,1.13)+shift*0.37-Vector3.UP*thick*_f(0.11,0.24))
        joint.append(point*(_f(0.77,1.12)+0.21*cut)+shift+drift*0.48-Vector3.UP*thick*_f(0.38,0.71))
        heel.append(point*(_f(0.48,0.89)+0.17*cut)+shift*0.71+drift-Vector3.UP*thick*_f(0.78,1.07))
    var ring := PackedVector3Array()
    ring.resize(sides*STEPS)
    ring.fill(_surface(origin))
    lip=_band(_line(top),_line(edge),10,ring,0.97)
    top_count=mesh.positions.size()
    ring=_band(_line(edge),_line(shoulder),3,lip,0.79)
    ring=_band(_line(shoulder),_line(joint),5,ring,0.17)
    ring=_band(_line(joint),_line(heel),6,ring,0.44)
    _band(_line(heel),_line(bottom),8,ring,0.21)

# Return the exact point in bed coordinates. A miss remains a miss, so
# a spray on a broken corner never starts on an imaginary flat plane.
func point(x: float, z: float) -> Vector3:
    var from := frame*Vector3(x,3.2,z)*SCALE
    var hit := surface.intersect_segment(from,from-frame.y*6.4*SCALE)
    if hit.is_empty(): return Vector3.INF
    return frame.transposed()*(hit.position/SCALE)

func uv(p: Vector3) -> Vector2:
    var q := frame.transposed()*p
    return (Vector2(q.x,q.z)/span+Vector2.ONE*0.5)*SIDE

# A contact print on the bed below the actual heel. Mip levels stand
# for a penumbra at different distances from the supporting surface.
func print_foot(mesh_v: Batch, start: int, end: int) -> void:
    var footprint := PackedVector2Array()
    for i in range(start,end):
        var p := mesh_v.positions[i]
        if p.dot(frame.y)<0.16: footprint.append(uv(p))
    if footprint.size()<3: return
    var poly := Geometry2D.convex_hull(footprint)
    if poly.size()<4: return
    var bounds := Rect2(poly[0],Vector2.ZERO)
    for v in poly: bounds=bounds.expand(v)
    for y in range(maxi(0,floori(bounds.position.y)),mini(SIDE,ceili(bounds.end.y))):
        for x in range(maxi(0,floori(bounds.position.x)),mini(SIDE,ceili(bounds.end.x))):
            if Geometry2D.is_point_in_polygon(Vector2(x+0.5,y+0.5),poly):
                stain.set_pixel(x,y,Color.WHITE)

func press(p: Vector3, radius: float) -> void:
    var center := uv(p)
    var r := maxf(0.87,radius*SIDE/span)
    for y in range(maxi(0,floori(center.y-r)),mini(SIDE,ceili(center.y+r))):
        for x in range(maxi(0,floori(center.x-r)),mini(SIDE,ceili(center.x+r))):
            if Vector2(x+0.5,y+0.5).distance_squared_to(center)<r*r:
                stain.set_pixel(x,y,Color.WHITE)

func finish(parent: Node3D, oxide: Dictionary) -> void:
    stain.generate_mipmaps()
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/azurite_matrix.gdshader")
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("spread",span)
    mat.set_shader_parameter("contacts",ImageTexture.create_from_image(stain))
    mat.set_shader_parameter("ore",STONE)
    mat.set_shader_parameter("shards",CHIPS)
    mat.set_shader_parameter("relief",GRIT)
    mat.set_shader_parameter("outer",BASE[family])
    mat.set_shader_parameter("inner",FRESH[family])
    mat.set_shader_parameter("strike",strike)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("bedded",1.0 if family==2 else 0.59)
    if spring:
        mat.set_shader_parameter("flow",ImageTexture.create_from_image(spring))
        mat.set_shader_parameter("has_spring",true)
    Inclusions.iron(mat,oxide)
    mesh.finish(parent,"Matrix",mat,"base")
    parent.set_meta("rock_mineral",TYPES[family])
