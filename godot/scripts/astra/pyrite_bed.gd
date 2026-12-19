## One continuous chunk, cut across a bed of marl, slate or hornfels.
## Coarse break planes survive subdivision. Coherent displacement crosses
## seams, including the lip and the broken bottom of the specimen.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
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
var rim := PackedVector3Array()
var pockets := PackedVector4Array()
var display_color: Vector3
var low_slope: Vector2
var sun := false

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
    var chop := (0.144*major+0.056*minor-0.058*recess)*side
    var under := smoothstep(0.46,0.82,d)
    var xz := Vector2(p.x,p.z)
    var ledge := 0.036*sin(4.3*p.x+phase+1.6*p.z)-0.055*uv.length_squared()
    var sole := thickness*(low_slope.dot(uv)-0.105*absf(p.x-p.z))
    p.y += top*ledge + under*sole
    p.y += (0.090*major+0.053*minor-0.034*recess)*(0.85+0.49*under)
    if sun:
        p.y = lerpf(p.y,thickness*(-d)+0.029*major+0.016*minor,top*(1.0-side))
    xz += uv*chop+Vector2(major,-minor)*0.024
    return frame*Vector3(xz.x,p.y,xz.y)

func _split(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-16:
        return
    n = n.normalized()
    rock.vertex(a,n,color)
    rock.vertex(c,n,color)
    rock.vertex(b,n,color)

# The upper and lower surfaces share every edge with the side walls.
# For the lower side, reverse winding and let broad facets converge on
# an off-centre, freshly fractured keel.
func _cap(outline: PackedVector3Array, middle: Vector3, top: bool) -> void:
    for j in outline.size():
        var a := outline[j if top else j-1]
        var b := outline[j-1 if top else j]
        var prev := PackedVector3Array([_surface(middle)])
        var shade := Color(0.07 if top else rng.randf_range(0.42,0.91),0.58 if top else 0.29,0.0)
        for k in range(1,DIV+1):
            var row := PackedVector3Array()
            for i in k+1:
                var p := middle + (a-middle)*(float(k-i)/DIV) + (b-middle)*(float(i)/DIV)
                row.append(_surface(p))
                if i==0:
                    continue
                _split(prev[i-1],row[i-1],row[i],shade)
                if i<k:
                    _split(prev[i-1],row[i],prev[i],shade)
            prev = row

func _side(upper: PackedVector3Array, lower: PackedVector3Array, layers: int, fade: float) -> void:
    for j in upper.size():
        var prev := PackedVector3Array()
        var exposure := rng.randf_range(0.23,0.95)
        for i in layers+1:
            var r := float(i)/layers
            var a := upper[j-1].lerp(lower[j-1],r)
            var b := upper[j].lerp(lower[j],r)
            var row := PackedVector3Array()
            for k in DIV+1:
                var p := a.lerp(b,float(k)/DIV)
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
    _cap(rim,Vector3.ZERO,true)
    top_count = rock.positions.size()
    _side(rim,shoulder,4,0.57)
    _side(shoulder,break_line,7,0.51)
    _side(break_line,sole,5,0.43)
    _cap(sole,drift-Vector3.UP*thickness*1.25,false)

func finish(parent: Node3D, crystals: Array, bloom: Vector4, spray: Vector4) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/pyrite_bed.gdshader")
    mat.set_shader_parameter("boulder",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("cracks",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
    mat.set_shader_parameter("grit",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("base",display_color)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("strike",strike)
    mat.set_shader_parameter("solar",bloom)
    mat.set_shader_parameter("barite",spray)
    pockets.resize(6)
    mat.set_shader_parameter("pockets",pockets)
    Crystal.bind(mat,crystals,frame.y)
    rock.finish(parent,"Bedrock",mat,"base")
