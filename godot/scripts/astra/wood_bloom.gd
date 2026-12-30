## The end of a trunk opening along its own annual layers. Each broken
## annulus has a root under the polished face, two sides and a rolled lip.
extends "res://scripts/astra/wood_lamina.gd"

const Timber := preload("res://scripts/astra/wood_timber.gd")
const STEPS := 42
const SIDES := 52

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var tree: Timber
var centre: Vector2
var shadows := PackedVector4Array()
var twist := 0.0
var open := 0.0
var cup := 0.0
var best := INF
var pigment := 0
var colour_dist := INF

func mineral_site() -> Array[Vector3]:
    return [positions[pigment],normals[pigment]]

func _place(d: Vector2, r: float, z: float) -> Vector3:
    var p := d*r+centre*maxf(0.0,1.0-r*0.82)
    return tree.centre(1.0)+tree.axes*Vector3(p.x,p.y*tree.squash,z+tree.bias.dot(p))

func _petal(tier: int, angle: float, half_span: float) -> void:
    var f := tier*0.5
    var offset := rng.randf()*64.0
    var root_r := 0.298+0.39*f+rng.randf_range(-0.026,0.026)
    var spread := lerpf(0.234,0.655,f)*rng.randf_range(0.81,1.15)*open
    var tall := lerpf(0.68,0.48,f)*rng.randf_range(0.79,1.17)+cup*(0.14+0.29*f)
    var lean := rng.randf_range(-0.068,0.075)
    var curl := rng.randf_range(1.21,2.15)+0.29*f-0.42*cup
    var width := rng.randf_range(0.047,0.083)*(0.86+0.24*f)
    var grain := rng.randf()
    var start := positions.size()
    for j in range(STEPS+1):
        # The two sides of a radial check dip back into the bole. A small
        # closed section remains at each end, even on a deep splinter.
        var s := -cos(PI*j/STEPS)
        var s2 := s*s
        var fall := 0.094+0.906*sqrt(maxf(0.0,1.0-s2*s2))
        var d := Vector2.from_angle(angle-half_span*s)
        var lobe := noise.get_noise_2d(s*1.52,offset)
        var chip := noise.get_noise_2d(s*5.81,offset+1.3)
        var reach := spread*fall*(1.0+0.118*lobe+0.039*chip+lean*s)
        var height := tall*fall*(1.0+0.118*lobe+0.031*chip-0.17*s2+twist*s)
        var seat := root_r+0.023*lobe+0.008*chip
        var dark := 0.90+0.14*twist*s-0.47*smoothstep(0.39,1.0,absf(s))
        if j==21:
            var shadow := _place(d,seat,0.131)
            shadows.append(Vector4(shadow.x,shadow.y,shadow.z,0.17+0.16*f))
        for i in SIDES:
            var a := TAU*i/SIDES
            var t := 0.5+0.5*cos(a)
            var face := signf(sin(a))*pow(absf(sin(a)),0.58)
            var grain_d := d.rotated((0.083*twist+lean)*t)
            var plume := noise.get_noise_2d(s*3.1+offset,t*2.7)
            var crack := noise.get_noise_2d(s*13.0+offset,t*12.7)
            var edge := smoothstep(0.76,1.0,t)
            var r := seat+reach*pow(t,1.62)+0.13*cup*sin(PI*t)*fall
            var z := -0.091+height*sin(t*curl)+0.084*t*fall+0.064*s2*fall*t
            r += (0.014*plume+0.012*edge*crack)*t
            z += (0.019*plume+0.018*edge*crack)*t
            var slope := reach*1.62*pow(t,0.62)+0.13*cup*PI*cos(PI*t)*fall
            var tangent := Vector2(slope,height*curl*cos(t*curl)+0.084*fall)
            var n := Vector2(-tangent.y,tangent.x).normalized()
            var thick := width*face*fall*(1.0+0.22*plume+0.086*crack)
            var p := _place(grain_d,r+n.x*thick,z+n.y*thick)
            var shade := dark*(0.16+0.84*smoothstep(0.11,0.81,t))
            shade = maxf(shade,0.44*f*smoothstep(0.02,0.74,-face))
            var rough := 0.064+0.46*edge+0.27*s2*s2+0.19*maxf(0.0,-face)
            var bark := f*f*smoothstep(0.19,1.0,-face)
            # Both callouts sit on the exposed heel below the moving hinge.
            if tier==2 and j==21 and i==34:
                var dist := d.distance_squared_to(tree.toward(Vector3.BACK+Vector3.RIGHT))
                if dist<best:
                    best = dist
                    marker = positions.size()
                dist = d.distance_squared_to(tree.toward(Vector3.LEFT+Vector3.UP))
                if dist<colour_dist:
                    colour_dist = dist
                    pigment = positions.size()
            vertex(p,Vector2(t,s),Vector2(f,grain),Color(shade,rough,bark,0.5+0.5*face))
        if j>0:
            join(SIDES)
    seal(start,SIDES,true)

func attach(sd: int, root: Node3D, log: Timber, pith: Vector2, mat: ShaderMaterial) -> void:
    rng.seed = sd
    tree = log
    centre = pith*0.83
    noise.seed = rng.randi_range(0,2000000000)
    noise.frequency = 1.0
    noise.fractal_type = FastNoiseLite.FRACTAL_NONE
    twist = rng.randf_range(0.13,0.29)*(-1.0 if rng.randf()<0.5 else 1.0)
    var stage := RandomNumberGenerator.new()
    stage.seed = sd^0xB100
    cup = smoothstep(0.37,0.93,stage.randf())
    open = rng.randf_range(0.95,1.13)*(1.0-0.41*cup)
    for tier in 3:
        var count := rng.randi_range(3+tier*2,4+tier*2)-(1 if tier>0 else 0)
        var phase := rng.randf()*TAU
        for j in count:
            var theta := phase+TAU*(j+rng.randf_range(-0.101,0.101))/count
            _petal(tier,theta,PI*rng.randf_range(0.96,1.22)/count)
    tree.shade_joint(shadows)
    var node := mount(root,mat,"Blossom",load("res://shaders/astra/wood_bloom.gdshader"))
    var bloom := node.material_override as ShaderMaterial
    bloom.set_shader_parameter("heart_at",tree.centre(1.0)+tree.axes*Vector3(centre.x,centre.y*tree.squash,tree.bias.dot(centre)))
    bloom.set_shader_parameter("stem",tree.axes.z)
    bloom.set_shader_parameter("clock_offset",stage.randf()*TAU)
    node.extra_cull_margin = 0.61
