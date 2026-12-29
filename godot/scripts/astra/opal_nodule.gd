## A worn nobby. The numbered cuts also clip the transmitted ray in the
## shader. Only the softened arrises, little percussion marks and grit are
## finer than this approximation of the far wall.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const PLANES := 12
var skin := Surface.new()
var axes := Vector3.ONE
var cuts := PackedVector4Array()
var frame := Transform3D.IDENTITY
var frost := 0.0
var rind := Vector3.UP
var border := 0.0

func make(rng: RandomNumberGenerator, radii: Vector3, res: int, rough: float,
        window := false, faces := PackedVector4Array()) -> void:
    axes=radii
    frost=rough
    var noise := FastNoiseLite.new()
    noise.seed=rng.randi()
    noise.frequency=2.16
    noise.fractal_octaves=4
    noise.fractal_gain=0.43
    var offset := rng.randf()*TAU
    # The shoulders are knocked away at different depths.
    for i in 8:
        var a := offset+(i+rng.randf_range(-0.27,0.27))*TAU/8
        var n := Vector3(cos(a),sin(a),rng.randf_range(-0.43,0.39)).normalized()
        var d := rng.randf_range(0.73,1.08)
        if i==0: d=rng.randf_range(0.51,0.72)
        cuts.append(Vector4(n.x,n.y,n.z,d))
    for i in 4:
        var a := offset+float(i)*2.4+rng.randf_range(-0.35,0.35)
        var r := rng.randf_range(0.33,1.09) if i!=0 else rng.randf_range(0.12,0.43)
        var n := Vector3(cos(a)*r,sin(a)*r,1 if i<3 else -1).normalized()
        var d := rng.randf_range(0.77,1.02) if i<3 else rng.randf_range(0.60,0.8)
        cuts.append(Vector4(n.x,n.y,n.z,d))
    if not faces.is_empty():
        cuts=faces
    elif window:
        # A broad fracture opens a natural window on the transit. The
        # other shoulder is still rounded and the top comes to a chisel.
        var tilt := rng.randf_range(-0.109,0.109)
        var handed := -1.0 if rng.randf()<0.5 else 1.0
        cuts[0]=Vector4(0.91*handed,0.52,0.04,rng.randf_range(0.653,0.84))
        cuts[1]=Vector4(-0.79*handed,0.49,-0.05,rng.randf_range(0.664,0.78))
        cuts[2]=Vector4(0.12*handed,0.99,-0.044,rng.randf_range(0.71,0.94))
        # Taper the bottom into its seat. Even a narrow, sloping host
        # should have a broken stone underside, with no dangling rind.
        cuts[3]=Vector4(-0.06*handed,-1,-0.04,0.574)
        cuts[4]=Vector4(-0.69,-0.75,0.08,0.729)
        cuts[5]=Vector4(0.68,-0.82,-0.091,0.736)
        cuts[8]=Vector4(tilt,0.038,1,0.796)
        cuts[11]=Vector4(-0.092,0.07,-1,0.824)
    var pits := PackedVector4Array()
    for i in rng.randi_range(2,7):
        var a := offset+rng.randf_range(-1,1)*PI
        var n := Vector3(cos(a),sin(a),rng.randf_range(-0.76,1.53)).normalized()
        pits.append(Vector4(n.x,n.y,n.z,rng.randf_range(0.084,0.31)))
    var toe := offset+rng.randf_range(-1.3,1.3)
    rind = Vector3(cos(toe),sin(toe),rng.randf_range(-0.4,0.1)).normalized()
    border = rng.randf_range(0.62,0.97)+(0.53-rough)*0.44
    if window:
        rind=Vector3(rind.x,-1,-0.23).normalized()
        border=0.61
    var bevel := rng.randf_range(0.045,0.14)
    var wave := rng.randf_range(0.013,0.054)
    if window:
        # A long polish rounds the join between the broad window and its
        # shoulders without erasing the chipped, unpolished heel.
        bevel=0.081+0.54*bevel
        wave*=0.61
    skin.sphere(res)
    for i in skin.points.size():
        var v := skin.points[i]
        var large := noise.get_noise_3dv(v)
        var small := noise.get_noise_3dv(v*5.7)
        var clear := smoothstep(0.29,0.813,absf(v.z)) if window else 0.0
        var radius := 1.0+wave*large
        var broken := 0.0
        for plane in cuts:
            var h := plane.x*v.x+plane.y*v.y+plane.z*v.z
            if h<0.44: continue
            var limit := plane.w/h + large*(0.009-0.007*clear)
            var w := maxf(0.0,bevel-absf(radius-limit))
            broken=maxf(broken,smoothstep(-bevel,bevel,radius-limit))
            radius=minf(radius,limit)-w*w/(4*bevel)
        var chip := 0.0
        for pit in pits:
            var d := 1.0-(v.x*pit.x+v.y*pit.y+v.z*pit.z)
            if d>pit.w*pit.w: continue
            var hollow := maxf(0.0,1.0-2.0*d/(pit.w*pit.w)+large*0.14+small*0.13)
            radius-=pit.w*hollow*(0.14+0.29*rough)
            chip=maxf(chip,minf(1.0,hollow*12))
        var shoulder := v.dot(rind)+0.13*large
        var heel := smoothstep(border-0.18,border+0.2,shoulder)
        var wear := clampf(0.24+0.40*rough+0.57*large+0.23*small+0.36*chip,0,1)
        wear*=1.0-0.68*clear
        radius+=small*(0.0007*(1.0-0.8*clear)+0.005*wear*wear+0.031*heel)+large*0.034*heel
        skin.points[i]=v*axes*radius
        skin.ink[i]=Color(1.0,wear,chip,broken)
        skin.coords[i]=Vector2(shoulder-border,0.0)
    skin.smooth()

func mount(root: Node3D, mat: ShaderMaterial, position: Transform3D) -> void:
    frame=position
    if skin.break_edge(root):
        var relief := preload("res://scripts/astra/opal_relief.gd").new()
        relief.inside(mat,skin)
    polish(mat)
    skin.create("Nobby",mat,root,frame)

# Shared with the cove skull's inlaid nodules. No mesh has to be mounted.
func polish(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("radii",axes)
    mat.set_shader_parameter("cleavage",cuts)
    mat.set_shader_parameter("wear",frost)

func site(local: Vector3) -> Array:
    return skin.anchor(frame,local*axes)

# An inclusion is not on the surface. Attach its thread to the vertex
# whose refracted ray comes closest to the inclusion at the middle of
# the card's sway. Use the same glass index as the fragment shader.
func window_site(target: Vector3) -> Array:
    const ETA := 1.0/1.45
    var view := frame.basis.inverse()*Vector3(0,0.12,1).normalized()
    var best := INF
    var id := 0
    for i in skin.points.size():
        var n := skin.normals[i]
        var facing := n.dot(view)
        if facing<0.44: continue
        var root := sqrt(1.0-ETA*ETA*(1.0-facing*facing))
        var ray := -ETA*view+(ETA*facing-root)*n
        var delta := target-skin.points[i]
        var error := (delta-ray*maxf(0.0,delta.dot(ray))).length_squared()
        var score := error+0.002*(1.0-facing)
        if score>=best: continue
        best=score
        id=i
    return [frame*skin.points[id],(frame.basis*skin.normals[id]).normalized()]
