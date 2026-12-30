## Years that grew apart in the fork meet again. The outermost arch
## springs from the late wood on both boughs, the deepest from the heart.
extends "res://scripts/astra/wood_lamina.gd"

const Timber := preload("res://scripts/astra/wood_timber.gd")
const STEPS := 152
const SIDES := 28

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var lift := 0.0
var lean := 0.0
var bow := 0.0
var phase := 0.0
var heel_a: Vector3
var heel_b: Vector3
var root_width: Vector2
var anchor_a: Vector3
var anchor_b: Vector3
var widths := PackedFloat32Array()
var pockets := PackedVector3Array()

func _foot(log: Timber, pith: Vector2, f: float, side: float) -> Array[Vector3]:
    # Invert the projection of the sawn end to spread the contacts across
    # its upper half, including on branches with strongly oblique cuts.
    var x := log.axes.x+log.axes.z*log.bias.x
    var y := log.axes.y*log.squash+log.axes.z*log.bias.y
    var plane := Transform2D(Vector2(x.x,x.y),Vector2(y.x,y.y),Vector2.ZERO)
    var aim := Vector2(side*lerpf(-0.49,1.14,f),0.72+0.24*sin(PI*f))
    var d := (plane.affine_inverse()*aim).normalized()
    return log.cut_site(pith*0.64+d*lerpf(0.27,0.63,f))

func _trunk(t: float) -> Vector3:
    var h := sin(PI*t)
    var side := cos(PI*t)
    var p := anchor_a.lerp(anchor_b,0.5-0.5*side)
    p.x += h*(lean*h-side*0.17+0.071*sin(phase+t*TAU+0.5))
    p.y += h*(lift*0.74+0.11*sin(t*TAU+phase)+0.038*sin(t*TAU*1.67+1.55))
    p.z += h*(bow+0.17*side+0.17*sin(phase+t*TAU+1.37))
    return p

func _size(k: int, t: float) -> float:
    return widths[k]*(1.0+0.25*sin(16.0*t+phase+2.7*k)+0.33*noise.get_noise_2d(t*7.0,k))

# The warp of the bough is shared. Only where a layer has lost its sap
# does a lens-shaped opening separate it from the previous year's wood.
func _rail(a: Vector3, b: Vector3, t: float, k: int) -> Vector3:
    if t<0.0:
        return a.lerp(heel_a,-t*16.0)
    if t>1.0:
        return b.lerp(heel_b,(t-1.0)*16.0)
    var h := sin(PI*t)
    var along := (_trunk(t+0.07)-_trunk(t-0.07)).normalized()
    # Keep the inner offset moving forward around a tight bend. Fan out
    # the normal rotation over the whole half turn instead of concentrating
    # it in the short slice immediately above the taller bough.
    var radial := Vector3(-cos(PI*t),h,0.0)
    var axis := radial.lerp(Vector3.BACK.cross(along).normalized(),0.29).normalized()
    axis = axis.rotated(along,0.36*sin(phase+TAU*t))
    var reach := 0.0
    var offset := 0.0
    for m in widths.size():
        var w := _size(m,t)
        if m==k:
            offset = reach+w
        reach += 2.0*w
        if m<pockets.size():
            var cavity := pockets[m]
            var d := absf(t-cavity.x)/cavity.y
            reach += cavity.z*(1.0-smoothstep(0.07,1.0,d))-0.034
    var seat := (a-anchor_a).lerp(b-anchor_b,t)
    return _trunk(t)+seat.lerp(axis*(offset-0.5*reach),smoothstep(0.0,0.61,h))

func _arch(a: Vector3, b: Vector3, k: int) -> void:
    var start := positions.size()
    var f := float(k)/(widths.size()-1)
    var length := 0.0
    var prev := heel_a
    var radius := rng.randf_range(0.129,0.214)
    for j in range(-9,STEPS+10):
        var t := float(j)/STEPS
        var h := sin(PI*t)
        var crown := smoothstep(-0.03,0.38,h)
        var foot := lerpf(root_width.x,root_width.y,clampf(t,0.0,1.0))
        var p := _rail(a,b,t,k)
        length += p.distance_to(prev)
        prev = p
        var along := (_rail(a,b,t+0.001,k)-_rail(a,b,t-0.001,k)).normalized()
        var outward := Vector3.BACK.cross(along).normalized()
        var face := along.cross(outward)
        var slope := 0.13*sin(f*6.28+t*10.0)+0.36*sin(phase+TAU*t)
        outward = outward.rotated(along,slope)
        face = face.rotated(along,slope)
        var band := length*1.8
        var seam := noise.get_noise_2d(band,f*1.4)
        var chip := noise.get_noise_2d(band*4.9,f*6.0)
        var thickness := _size(k,t)*(1.0+0.16*seam+0.17*chip)
        var depth := radius*(1.12+0.23*chip+0.17*sin(band*1.48+phase))
        var buried := smoothstep(-0.22,0.04,h)
        thickness = lerpf(foot*(0.012+0.182*buried),thickness,crown)
        depth = lerpf(foot*(0.016+0.206*buried),depth,crown)
        p += outward*(0.031*seam+0.012*chip)*crown
        var ao := 0.46+0.54*smoothstep(-0.02,0.26,h)
        for i in SIDES:
            var section := Vector2.from_angle(TAU*i/SIDES)
            var across := signf(section.x)*pow(absf(section.x),0.69)
            var z := signf(section.y)*pow(absf(section.y),0.72)
            var grit := noise.get_noise_3d(band*8.6,section.x*4.0,section.y*3.6)
            var edge := smoothstep(0.57,0.99,absf(across))
            var rough := 0.08+0.68*edge+0.12*grit
            var point := p+outward*across*thickness*(1.0+grit*edge*0.19)
            point += face*z*depth*(1.0+grit*(0.021+0.091*edge))
            if f>0.99 and j==85 and i==7:
                marker = positions.size()
            var rind := smoothstep(0.39,0.96,across+0.24*chip)*smoothstep(0.6,0.98,f)
            var shade := ao*(1.0-0.54*edge*(1.0-rind))
            vertex(point,Vector2(across,length),Vector2(f,z),Color(shade,rough,rind,1.0))
        if j > -9:
            join(SIDES)
    seal(start,SIDES,false)

func attach(sd: int, root: Node3D, old: Timber, young: Timber, pa: Vector2, pb: Vector2, mat: ShaderMaterial) -> void:
    rng.seed = sd
    noise.seed = rng.randi_range(0,2000000000)
    noise.frequency = 1.0
    noise.fractal_type = FastNoiseLite.FRACTAL_NONE
    lift = rng.randf_range(1.23,1.68)
    var side := signf(old.centre(1.0).x)
    lean = -side*rng.randf_range(0.10,0.38)
    bow = rng.randf_range(-0.37,0.27)
    phase = rng.randf()*TAU
    var count := rng.randi_range(3,4)
    var left := _foot(old,pa,0.5,side)[0]
    var right := _foot(young,pb,0.5,-side)[0]
    anchor_a = left if side<0.0 else right
    anchor_b = right if side<0.0 else left
    var first := rng.randf_range(0.23,0.40)
    for i in count:
        widths.append(rng.randf_range(0.131,0.169) if i==count-1 else rng.randf_range(0.056,0.108))
        if i<count-1:
            var centre := first if i==0 else (1.0-first if i==1 else 0.51)
            var span := rng.randf_range(0.19,0.39)
            pockets.append(Vector3(centre,span,rng.randf_range(0.187,0.382)))
    var shadows := PackedVector4Array()
    var old_sites := PackedVector3Array()
    var new_sites := PackedVector3Array()
    for i in count:
        var f := float(i)/(count-1)
        var a := _foot(old,pa,f,side)[0]
        var b := _foot(young,pb,f,-side)[0]
        old_sites.append(a)
        new_sites.append(b)
        for pt: Vector3 in [a,b]:
            shadows.append(Vector4(pt.x,pt.y+0.13,pt.z,0.137))
        var start := old.centre(0.91)+(a-old.centre(1.0))*0.42
        var end := young.centre(0.89)+(b-young.centre(1.0))*0.42
        heel_a = start if side<0.0 else end
        heel_b = end if side<0.0 else start
        root_width = Vector2(old.width,young.width) if side<0.0 else Vector2(young.width,old.width)
        _arch(a if side<0.0 else b,b if side<0.0 else a,i)
    old.draw_up(old_sites)
    young.draw_up(new_sites)
    old.shade_joint(shadows)
    young.shade_joint(shadows)
    mount(root,mat,"Reunion",load("res://shaders/astra/wood_lamina.gdshader"))
