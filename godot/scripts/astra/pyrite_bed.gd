## One continuous chunk, cut across a bed of marl, slate or hornfels.
## Coarse break planes survive subdivision. Coherent displacement crosses
## seams, including the lip and the broken bottom of the specimen.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const DIV := 16
const PALETTE := [Vector3(0.35,0.305,0.237),Vector3(0.105,0.142,0.193),Vector3(0.093,0.165,0.142)]
const STONE := ["Marl","Slate","Hornfels"]

var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var rock := Batch.new()
var frame: Basis
var width: float
var depth: float
var thickness: float
var phase: float
var strike: Vector2
var tone: int
var radius: float
var top_count: int
var lip := PackedVector3Array()
var rim := PackedVector3Array()
var pockets := PackedVector4Array()
var material := ShaderMaterial.new()
var display_color: Vector3
var low_slope: Vector2
var sun := false
var reaches := PackedFloat32Array()
var first_ray := 0.0

func _init(seed_v: int, slope: Basis, size: Vector3, solar: bool) -> void:
    rng.seed = seed_v ^ 0x7d45c3a
    frame = slope
    width = size.x
    depth = size.z
    thickness = size.y
    radius = minf(width,depth)
    sun = solar
    var style := rng.randf()
    tone = 0 if style<0.37 else (1 if style<0.74 else 2)
    display_color = PALETTE[tone]*rng.randf_range(0.86,1.14)
    phase = rng.randf_range(0.0,6.27)
    strike = Vector2(rng.randf_range(-0.49,0.51),rng.randf_range(-0.26,0.25))
    low_slope = Vector2(rng.randf_range(-0.27,0.27),rng.randf_range(-0.29,0.31))
    relief.seed = rng.randi_range(-10000000,10000000)
    relief.frequency = rng.randf_range(2.07,3.54)
    relief.fractal_octaves = 4
    relief.fractal_gain = 0.59
    _carve()

func _surface(p: Vector3) -> Vector3:
    var uv := Vector2(p.x/width,p.z/depth)
    var d := -p.y/thickness
    var major := relief.get_noise_3dv(p)
    var minor := relief.get_noise_3dv(p*3.93+Vector3.ONE*phase)
    var top := (1.0-smoothstep(0.0,0.39,d))
    var shear := p.y+strike.dot(Vector2(p.x,p.z))+0.061*major
    var joint := absf(sin(shear*8.15+phase))
    var recess := (1.0-smoothstep(0.0,0.26,joint))*(0.62+0.38*minor)
    var side := smoothstep(0.20,0.89,uv.length())
    var chop := (0.106*major+0.037*minor-0.093*recess)*side
    var under := smoothstep(0.46,0.82,d)
    var xz := Vector2(p.x,p.z)
    var ledge := 0.036*sin(4.3*p.x+phase+1.6*p.z)-0.055*uv.length_squared()
    var fault := sin(4.2*p.x-2.11*p.z+phase)+0.29*major+0.18*sin(6.7*p.z)
    ledge += (0.042*smoothstep(-0.13,0.13,fault)-0.018)*(0.48+side)
    var sole := thickness*(0.62*low_slope.dot(uv)-0.069*absf(p.x-p.z))
    p.y += top*ledge + under*sole
    p.y += (0.082*major+0.033*minor-0.046*recess)*(0.86+0.27*under)
    if sun:
        p.y = lerpf(p.y,thickness*(-d)+0.029*major+0.016*minor,top*(1.0-side))
    xz += uv*chop+Vector2(major,-minor)*0.014
    return frame*Vector3(xz.x,p.y,xz.y)

func _split(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-16:
        return
    n = n.normalized()
    rock.vertex(a,n,color)
    rock.vertex(c,n,color)
    rock.vertex(b,n,color)

# All three parts of the shell share the same displaced points at seams.
func _top() -> void:
    for j in rim.size():
        var a := rim[j]
        var b := rim[j-1]
        var prev := PackedVector3Array([_surface(Vector3.ZERO)])
        var shade := Color(0.07,0.58,0.0)
        for k in range(1,DIV+1):
            var row := PackedVector3Array()
            for i in k+1:
                var p := a*(float(k-i)/DIV)+b*(float(i)/DIV)
                row.append(_surface(p))
                if i==0:
                    continue
                _split(prev[i-1],row[i-1],row[i],shade)
                if i<k:
                    _split(prev[i-1],row[i],prev[i],shade)
            prev = row
        # The outer row runs from corner j back to j-1.
        for i in DIV:
            lip.append(prev[DIV-i])

# Subdivide in a disc, then remap its entire perimeter onto the irregular
# lower edge. The intersection of three inclined cuts removes the pole
# that a radial fan would leave on the underside.
func _bottom(sole: PackedVector3Array, drift: Vector3) -> void:
    var disc := PackedVector2Array()
    var points := PackedVector3Array()
    var outside := PackedVector3Array()
    var total := DIV*sole.size()
    for j in sole.size():
        for k in DIV:
            var p := sole[j].lerp(sole[(j+1)%sole.size()],float(k)/DIV)
            disc.append(Vector2.from_angle((j*DIV+k)*TAU/total))
            outside.append(p)
            points.append(_surface(p))
    var cuts := rng.randf_range(-0.49,0.53)
    for x in range(-16,17):
        for y in range(-16,17):
            var q := Vector2(x+rng.randf_range(-0.41,0.41),y+rng.randf_range(-0.41,0.41))/16.0
            var r := q.length()
            if r>0.942:
                continue
            var j := fposmod(q.angle(),TAU)*total/TAU
            var first := floori(j)%total
            var edge := outside[first].lerp(outside[(first+1)%total],j-floorf(j))
            var p := drift.lerp(edge,r)
            var xy := Vector2(p.x/width,p.z/depth).rotated(cuts)
            var slope := maxf(-1.16+xy.x*0.68-xy.y*0.18,-1.34-xy.x*0.43+xy.y*0.37)
            slope = maxf(slope,-1.37-xy.y*0.57+xy.x*0.09)
            p.y = lerpf(thickness*slope,edge.y,smoothstep(0.69,1.0,r))
            disc.append(q)
            points.append(_surface(p))
    var indices := Geometry2D.triangulate_delaunay(disc)
    for j in range(0,indices.size(),3):
        var a := indices[j]
        var b := indices[j+1]
        var c := indices[j+2]
        var shade := Color(0.72,0.37,rng.randf_range(0.24,0.67))
        if (disc[b]-disc[a]).cross(disc[c]-disc[a])>0.0:
            _split(points[a],points[b],points[c],shade)
        else:
            _split(points[a],points[c],points[b],shade)

# Keep sharp boundaries between break planes. Soften the small triangles
# within each plane instead of catching a hard glint on every subdivision.
func _blend(first: int, strength: float) -> void:
    var sums := {}
    for i in range(first,rock.positions.size(),3):
        var a := rock.positions[i]
        var b := rock.positions[i+1]
        var c := rock.positions[i+2]
        var n := (c-a).cross(b-a)
        sums[a] = sums.get(a,Vector3.ZERO)+n
        sums[b] = sums.get(b,Vector3.ZERO)+n
        sums[c] = sums.get(c,Vector3.ZERO)+n
    for i in range(first,rock.positions.size()):
        var n := rock.normals[i]
        var mean: Vector3 = sums[rock.positions[i]]
        if mean.dot(n)>0.0:
            rock.normals[i] = n.lerp(mean.normalized(),strength).normalized()

func _side(upper: PackedVector3Array, lower: PackedVector3Array, layers: int, fade: float) -> void:
    for j in upper.size():
        var start := rock.positions.size()
        var prev := PackedVector3Array()
        var exposure := rng.randf_range(0.23,0.95)
        for i in layers+1:
            var r := float(i)/layers
            var a := upper[j-1].lerp(lower[j-1],r)
            var b := upper[j].lerp(lower[j],r)
            var row := PackedVector3Array()
            for k in DIV+1:
                var u := float(k)/DIV
                var p := a.lerp(b,u)
                if i>0 and i<layers and k>0 and k<DIV:
                    p = a.lerp(b,u+rng.randf_range(-0.29,0.29)/DIV)
                    p += (lower[j]-upper[j])*rng.randf_range(-0.21,0.21)/layers
                row.append(_surface(p))
                if i==0 or k==0:
                    continue
                var shade := Color(exposure,fade,rng.randf_range(0.34,0.68))
                if (i+k)%2==0:
                    _split(prev[k-1],prev[k],row[k],shade)
                    _split(prev[k-1],row[k],row[k-1],shade)
                else:
                    _split(prev[k-1],prev[k],row[k-1],shade)
                    _split(row[k-1],prev[k],row[k],shade)
            prev = row
        _blend(start,0.61)

func _carve() -> void:
    var corners := rng.randi_range(10,14)
    var shoulder := PackedVector3Array()
    var break_line := PackedVector3Array()
    var sole := PackedVector3Array()
    var axis := rng.randf_range(-0.75,0.75)
    var drift := Vector3(rng.randf_range(-0.19,0.19)*width,0,rng.randf_range(-0.24,0.24)*depth)
    var slant := rng.randf_range(-0.22,0.19)
    for i in corners:
        var a := TAU*(i+rng.randf_range(-0.32,0.32))/corners+phase
        var unit := Vector2.from_angle(a)
        var v := unit.rotated(axis).abs()
        var scale := 0.63+0.37/maxf(v.x,v.y)
        var reach := scale*rng.randf_range(0.83,1.073)
        if i==2 or i==6:
            reach *= rng.randf_range(0.71,0.97)
        var edge := Vector3(unit.x*width,0.0,unit.y*depth)*reach
        rim.append(edge)
        var neck := rng.randf_range(0.125,0.29)
        shoulder.append(edge*rng.randf_range(0.94,1.125)-Vector3.UP*thickness*neck)
        var fracture := rng.randf_range(0.44,0.69)+slant*unit.x*0.49
        var toe := rng.randf_range(0.72,1.055)+slant*unit.y*0.50
        break_line.append(edge*toe+drift*0.46-Vector3.UP*thickness*fracture)
        var foot := edge*toe*rng.randf_range(0.44,0.93)+drift
        foot.y = -thickness*rng.randf_range(0.78,1.025)
        sole.append(foot)
    _top()
    _blend(0,0.45)
    top_count = rock.positions.size()
    _side(rim,shoulder,4,0.57)
    _side(shoulder,break_line,7,0.51)
    _side(break_line,sole,11,0.43)
    var lower := rock.positions.size()
    _bottom(sole,drift)
    _blend(lower,0.61)

# Six contact islands around the crystals and up to three later growths.
func shade_root(p: Vector3, r: float, factor: float) -> void:
    pockets.append(Vector4(p.x,p.y,p.z,r*factor))

func bind_shadows() -> void:
    var contacts := pockets.duplicate()
    contacts.resize(9)
    material.set_shader_parameter("pockets",contacts)

func finish(parent: Node3D, crystals: Array, bloom: Vector4, spray: Vector4, rust: Dictionary) -> void:
    var mat := material
    mat.shader = load("res://shaders/astra/pyrite_bed.gdshader")
    mat.set_shader_parameter("boulder",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("fracture_scan",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
    mat.set_shader_parameter("relief_scan",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("base",display_color)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("strike",strike)
    mat.set_shader_parameter("solar",bloom)
    if sun:
        mat.set_shader_parameter("fan",Vector2(first_ray,reaches.size()))
        reaches.resize(40)
        mat.set_shader_parameter("radii",reaches)
    mat.set_shader_parameter("barite",spray)
    bind_shadows()
    Crystal.bind(mat,crystals,frame.y)
    Inclusions.iron(mat,rust)
    rock.finish(parent,"Bedrock",mat,"base")
    parent.set_meta("rock_mineral",STONE[tone].to_lower())
