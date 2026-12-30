## Ferruginous matrix. Cleavage planes set the silhouette, followed by
## small dislocations along bedding and grain-scale differential erosion.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const TYPES := ["ironstone","shale","sandstone"]
const HEART := ["41261e","464250","745c49"]
const RIND := ["8e512f","7c5c50","a47145"]
const FRESH := ["77604d","75747f","bea98d"]
static var shader := load("res://shaders/astra/opal_matrix.gdshader") as Shader
static var scan := load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg") as Texture2D
static var bumps := load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg") as Texture2D
static var fields := load("res://assets/astra/opal_silt.png") as Texture2D

var skin := Surface.new()
var chart := Relief.new()
var rng := RandomNumberGenerator.new()
var planes := PackedVector3Array()
var weather := PackedFloat32Array()
var stone: int
var strata: Basis
var phase: Vector3
var material := ShaderMaterial.new()

static func margin(root: Node3D) -> float:
    var share: Dictionary=root.get_meta("rock_share")
    return 0.88 if share.kind=="compact" else (1.16 if share.kind=="wide" else 1.0)

static func pigment(value: String) -> Vector3:
    var c := Color(value).srgb_to_linear()
    return Vector3(c.r,c.g,c.b)

func _init(seed_v: int, kind: int) -> void:
    stone=kind
    rng.seed=seed_v ^ 0x17061fa5
    var a := rng.randf_range(-0.41,0.41)
    strata=Basis(Vector3.BACK,a)*Basis(Vector3.RIGHT,rng.randf_range(-0.4,0.4))
    phase=Vector3(rng.randf(),rng.randf(),rng.randf())
    material.shader=shader
    paint(material)

func paint(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("boulder",scan)
    mat.set_shader_parameter("bumps",bumps)
    mat.set_shader_parameter("silt",fields)
    mat.set_shader_parameter("fresh",pigment(FRESH[stone]))
    mat.set_shader_parameter("heart",pigment(HEART[stone]))
    mat.set_shader_parameter("crust",pigment(RIND[stone]))
    mat.set_shader_parameter("rock_shift",phase)
    mat.set_shader_parameter("strata",strata)

func cut(n: Vector3, d: float, exposure: float) -> void:
    planes.append(n.normalized()/d)
    weather.append(exposure)

func fracture() -> void:
    var offset := rng.randf_range(-0.5,0.5)
    var sides := rng.randi_range(7,11)
    for i in sides:
        var a := (i+rng.randf_range(-0.18,0.18))*TAU/sides+offset
        var n := Vector3(cos(a),sin(a),rng.randf_range(-0.26,0.25))
        cut(n,rng.randf_range(0.82,1.04),rng.randf_range(0.14,0.94))
    cut(Vector3(rng.randf_range(-0.15,0.15),rng.randf_range(-0.17,0.17),1),0.84,0.93)
    cut(Vector3(rng.randf_range(-0.22,0.22),rng.randf_range(-0.28,0.28),-1),0.82,0.48)
    # Inclined cuts open both the heel and back, even for the low slabs.
    for i in 12:
        var a := offset+2.42*i+rng.randf_range(-0.57,0.57)
        var r := rng.randf_range(0.36,1.29)
        var n := Vector3(cos(a)*r,sin(a)*r,-1.0 if i%2 else 1.0)
        var depth := rng.randf_range(0.77,1.18) if i%2 else rng.randf_range(0.93,1.2)
        cut(n,depth,rng.randf_range(0,0.55))
    # Two distinct fresh fractures reach into the crust. A separate
    # stream keeps the erosion features aligned when the cuts change.
    var fracture_rng := RandomNumberGenerator.new()
    fracture_rng.seed=rng.seed ^ 0x791827
    var side := -1.0 if fracture_rng.randf()<0.5 else 1.0
    cut(Vector3(side*fracture_rng.randf_range(0.23,1.08),-1,fracture_rng.randf_range(0.39,1.19)),
        fracture_rng.randf_range(0.726,0.879),0.028)
    cut(Vector3(-side,fracture_rng.randf_range(-0.89,0.76),fracture_rng.randf_range(0.59,1.27)),
        fracture_rng.randf_range(0.807,0.968),0.096)

func block(axes: Vector3, steps: int, centre := Vector3.ZERO, polish := Callable()) -> void:
    fracture()
    var noise := FastNoiseLite.new()
    noise.seed=rng.randi()
    noise.frequency=2.31
    noise.fractal_gain=0.49
    noise.fractal_octaves=4
    var fractures := FastNoiseLite.new()
    fractures.seed=rng.randi()
    fractures.frequency=rng.randf_range(1.71,2.77)
    fractures.noise_type=FastNoiseLite.TYPE_CELLULAR
    fractures.fractal_type=FastNoiseLite.FRACTAL_NONE
    fractures.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
    var step_a := rng.randf_range(-0.62,0.14)*axes.y
    var step_b := step_a+rng.randf_range(0.27,0.67)*axes.y
    var toss := Vector3(rng.randf_range(-0.058,0.058),0,rng.randf_range(-0.052,0.052))
    var fracture_x := rng.randf_range(-0.54,0.47)
    var slope := rng.randf_range(-0.34,0.33)
    var reach := rng.randf_range(0.097,0.217)
    var second_x := fracture_x+(-0.63 if fracture_x>0.0 else 0.67)
    skin.sphere(steps)
    for i in skin.points.size():
        var v := skin.points[i]
        var support := 0.0001
        var second := 0.0
        var face := 0
        for j in planes.size():
            var gain := planes[j].dot(v)
            if gain>support:
                second=support
                support=gain
                face=j
            else:
                second=maxf(second,gain)
        var q := v/support
        var p := axes*q
        var r := strata*p
        var bulk := noise.get_noise_3dv(r*0.68)
        var flake := noise.get_noise_3dv(r*3.1)
        var fine := noise.get_noise_3dv(r*9.01)
        var cell := 1.0+fractures.get_noise_3dv(r*Vector3(1,1.61,1)+0.045*Vector3(bulk,flake,bulk))
        var line := 1.0-smoothstep(0.002,0.086,cell+0.048*flake)
        var y := r.y+0.011*flake+0.044*bulk
        var slide := smoothstep(step_a-0.017,step_a+0.023,y)-smoothstep(step_b-0.022,step_b+0.019,y)
        var fault := maxf(line,1.0-smoothstep(0.003,0.032,minf(absf(y-step_a),absf(y-step_b))))
        var rind := clampf(weather[face]+0.52*bulk+0.21*flake,0,1)
        var edge := 1.0-smoothstep(0.01,0.153,support-second)
        var erosion := 0.037*bulk+0.022*flake+0.011*fine
        erosion=erosion*(0.081+0.72*rind+0.54*edge)-0.017*fault-0.012*edge
        # A pair of missing splinters crosses the underside and opens
        # up onto the bevel. The V profile leaves two planar cut walls.
        var foot := smoothstep(0.37,0.84,-q.y+0.083*bulk+0.39*slope*q.z)
        var split := q.x+slope*q.y-0.22*q.z+0.029*flake
        var notch := maxf(reach-absf(split-fracture_x),0.116-absf(split-second_x+0.3*q.z))
        var chip := foot*maxf(0,notch)
        erosion-=chip*0.52
        var fresh := smoothstep(0.0,0.059,chip)
        rind*=1.0-0.97*fresh
        var shadow := clampf(0.95-0.18*fault+0.21*flake+0.17*fine-1.96*chip,0.37,1)
        var fill: float=polish.call(p) if polish.is_valid() else 0.0
        var fracture := toss*(slide-0.45)+v*erosion
        var glass := v*(0.031+0.024*bulk+0.006*flake)
        skin.points[i]=centre+p+fracture.lerp(glass,fill)
        skin.ink[i]=Color(lerpf(shadow,1.0,fill),rind*(1.0-0.67*fill),fault,1.0)
        skin.coords[i]=Vector2(1.0,y)
    skin.smooth()

# A cavity in the front fracture. The inner floor is low enough to expose
# a good thickness of glass, but shoulders vary in height independently.
func socket(seat: Transform3D, size: Vector3, bank: float) -> void:
    var inv := seat.affine_inverse()
    var seam := FastNoiseLite.new()
    seam.seed=rng.randi()
    seam.frequency=rng.randf_range(1.48,2.42)
    seam.fractal_gain=0.53
    seam.fractal_octaves=4
    var retreat := rng.randf_range(0.13,0.46)
    var ledge := rng.randf_range(0.23,0.46)
    for i in skin.points.size():
        var p := skin.points[i]
        if p.z<=0.0: continue
        var q := (inv*p)/size
        var stain := seam.get_noise_3dv(p)
        var split := seam.get_noise_3dv(p*3.48)
        var r := Vector2(q.x,q.y).length()+0.18*stain+0.072*split
        var rim := smoothstep(0.29,0.84,r)*(1.0-smoothstep(0.89,1.37,r))
        var lip := clampf(0.69+0.40*q.x*bank+0.69*stain+0.29*split,0.0,1.27)
        var floor_z := seat.origin.z+size.z*(0.146+0.086*stain+0.056*split)
        var floor_cut := minf(0.0,floor_z-p.z)*(1.0-smoothstep(0.26,0.72,r))
        var relief := rim*lip*ledge-retreat*smoothstep(0.44,1.17,-bank*q.x)*rim
        p.z+=smoothstep(0.0,0.235,p.z)*(size.z*relief+floor_cut)
        skin.points[i]=p
        var data := skin.ink[i]
        data.g*=1.0-0.7*rim*clampf(0.64+stain,0.0,1.0)
        skin.ink[i]=data
    skin.smooth()

func profile() -> void:
    chart.add(skin)
    chart.seal()

func beneath(mat: ShaderMaterial, mount_pose: Transform3D) -> void:
    # The exposed surface and the bed seen through glass use the same
    # coordinate frame, strata, phase and photograph of the stone.
    paint(mat)
    chart.behind(mat,mount_pose)

# Estimate contact on the iron side from the same clipped envelope used
# by the opal. The colour channel holds only the minimum over neighbours.
func touch(at: Transform3D, size: Vector3, cuts: PackedVector4Array) -> void:
    var back := at.affine_inverse()
    var scale := minf(1.0,size.x*at.basis.x.length())
    for i in skin.points.size():
        var p := (back*skin.points[i])/size
        var d := p.length()-1
        if d>0.38: continue
        for plane in cuts:
            d=maxf(d,plane.x*p.x+plane.y*p.y+plane.z*p.z-plane.w)
        var prev := skin.coords[i]
        skin.coords[i]=Vector2(minf(prev.x,d*scale),prev.y)

func mount(root: Node3D, at: Transform3D) -> void:
    root.set_meta("rock_mineral",TYPES[stone])
    skin.create("Matrix",material,root,at).set_meta("base",true)
