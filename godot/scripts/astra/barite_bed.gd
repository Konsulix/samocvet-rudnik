## Angular host rock. The main block and its ledges share dipping
## faults and a displacement field. Break planes remain distinct.
extends RefCounted

const Solid := preload("res://scripts/astra/barite_solid.gd")
const Plan := preload("res://scripts/astra/barite_plan.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const SCAN := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg")
const FRESH := [Color("9e7860"),Color("78787f"),Color("b1a294")]
const OXIDE := [Color("663c2d"),Color("52403a"),Color("786353")]
const SPAN := Vector2(3.2,2.4)
const ROWS := Vector2i(112,84)
const STEP := 0.047
const RAY_SCALE := 22.0
static var _surface: Shader = load("res://shaders/astra/barite_bed.gdshader")

var ground := PackedVector4Array()
var spread := 1.0
var batch := Batch.new()
var material := ShaderMaterial.new()
var survey := TriangleMesh.new()
var cast := TriangleMesh.new()
var noise := FastNoiseLite.new()
var rng: RandomNumberGenerator
var width: float
var depth: float
var height: float
var dip: Vector2
var fault: Vector2
var level: float
var offset: float
var fresh: Color
var rind: Color
var warp_cache := {}
var stone_uv := Vector2.ZERO
var piece := 0
var split := false
var flaky := false
var shear: Vector3
var fault_depth: float
var flecks: float
var notch: float
var lamina: float
var teeth: RandomNumberGenerator


func _init(plan: Plan) -> void:
    match plan.share.kind:
        "compact": spread = 0.81
        "wide": spread = 1.23
    rng = plan.dice(0x459bf13)
    noise.seed = rng.randi_range(0,0x7fffffff)
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 1.0
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.51
    width = spread*rng.randf_range(0.82,1.04)
    depth = spread*rng.randf_range(0.57,0.77)
    height = rng.randf_range(0.43,0.69)*(1.23-0.23*spread)
    dip = Vector2(rng.randf_range(-0.15,0.15),rng.randf_range(-0.17,0.11))
    fault = dip+Vector2(rng.randf_range(-0.25,0.31),rng.randf_range(-0.21,0.21))
    level = -height*rng.randf_range(0.21,0.71)
    offset = rng.randf()*7.0
    fresh = FRESH[plan.rock].srgb_to_linear()*rng.randf_range(0.77,1.21)
    rind = OXIDE[plan.rock].srgb_to_linear()*rng.randf_range(0.75,1.28)
    teeth = plan.dice(0x5ca125)
    var swing := Vector2.from_angle(teeth.randf()*TAU)
    shear = Vector3(swing.x,teeth.randf_range(-0.15,0.41),swing.y)*teeth.randf_range(0.038,0.108)
    flaky = plan.rock==Plan.Rock.SLATE
    fault_depth = teeth.randf_range(0.69,1.19) if flaky else teeth.randf_range(0.08,0.88)
    flecks = teeth.randf_range(0.16,0.73)
    notch = teeth.randf_range(0.27,0.77) if flaky else teeth.randf_range(0.0,0.33)
    lamina = teeth.randf_range(0.086,0.214)
    split = plan.form == Plan.Form.ANTIPODES
    if split:
        _vein(plan.joint)
    else:
        if flaky:
            height *= teeth.randf_range(0.71,0.94)
            level *= 0.81
        _ledges(_block())
    warp_cache.clear()
    survey.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*RAY_SCALE)*batch.positions)


func _vein(joint: Basis) -> void:
    width = maxf(spread,0.92)*rng.randf_range(0.82,1.08)
    depth = maxf(spread,0.92)*rng.randf_range(0.45,0.61)
    height = rng.randf_range(0.104,0.145)
    dip = -Vector2(joint.y.x,joint.y.z)/joint.y.y
    fault = dip
    level = height*rng.randf_range(-0.49,0.31)
    var vein := Solid.new(Vector3(width*1.25,height*1.48,depth*1.27))
    var slope := rng.randf_range(-0.073,0.079)
    vein.cut(Vector3(slope,1.0,rng.randf_range(-0.09,0.085)),height)
    vein.cut(Vector3(slope,-1.0,rng.randf_range(-0.10,0.13)),height*0.94)
    for j in 12:
        var a := Vector2.from_angle(TAU*j/12+rng.randf_range(-0.15,0.15))
        var n := Vector3(a.x/width,0,a.y/depth)
        vein.cut(n+rng.randf_range(-0.16,0.16)*Vector3.UP/height,rng.randf_range(0.84,1.13))
        vein.cut(n+rng.randf_range(0.21,0.42)*Vector3.UP/height,rng.randf_range(0.96,1.27))
        vein.cut(n-rng.randf_range(0.26,0.47)*Vector3.UP/height,rng.randf_range(0.97,1.27))
    _erode(vein,joint,Vector3.ZERO,STEP*0.73)
    var flank := 1.0 if rng.randf()<0.5 else -1.0
    for i in rng.randi_range(1,3):
        var ledge := Solid.new(Vector3(rng.randf_range(0.18,0.36),
            height*rng.randf_range(0.60,1.29),rng.randf_range(0.16,0.29)))
        for j in 8:
            var a := Vector2.from_angle(0.72*j+0.29)
            ledge.cut(Vector3(a.x,rng.randf_range(-1,1),a.y),rng.randf_range(0.13,0.32))
        var at := Vector3(flank*rng.randf_range(0.37,0.68)*width,0.0,
            rng.randf_range(0.57,0.73)*depth)
        var b := Basis(Vector3.UP,rng.randf_range(-0.46,0.63))*Basis(Vector3.RIGHT,slope*3.4)
        at = _inset(vein,at,Vector3.ZERO)
        _erode(ledge,joint*b,joint*at,STEP*0.65)
        flank = -flank


# Keep the heart of every ledge inside the block even at an oblique
# break. The shared displacement then bends both sides of the contact.
static func _inset(block: Solid, wish: Vector3, interior: Vector3) -> Vector3:
    var direction := wish-interior
    var distance := direction.length()
    if distance<0.0001: return interior
    direction /= distance
    var reach := distance
    for face in block.faces:
        var slope := face.n.dot(direction)
        if slope>0.0001:
            var gap := face.n.dot(face.loop[0]-interior)
            reach = minf(reach,(gap-0.032)/slope)
    return interior+direction*maxf(0.0,reach)


func _block() -> Solid:
    var rock := Solid.new(Vector3(width*1.35,height*1.75,depth*1.43))
    rock.cut(Vector3(-dip.x,1,-dip.y),0.073)
    rock.cut(Vector3(rng.randf_range(-0.22,0.21),-1,rng.randf_range(-0.27,0.24)),height)
    var planes := rng.randi_range(8,12)
    var phi := rng.randf()*TAU
    for i in planes:
        var heading := Vector2.from_angle(phi+TAU*(i+rng.randf_range(-0.34,0.34))/planes)
        var radial := Vector3(heading.x/width,0,heading.y/depth)
        var radius := rng.randf_range(0.81,1.10)
        # Three families of fractures: rim, undercut and exposed lip.
        rock.cut(radial + Vector3.UP*rng.randf_range(-0.55,0.62),radius)
        var bottom := rng.randf_range(0.52,1.85)
        rock.cut(radial-Vector3.UP*bottom/height,rng.randf_range(0.25,0.74)+bottom)
        var top := rng.randf_range(0.72,2.58)
        rock.cut(radial+Vector3.UP*top/height,rng.randf_range(0.54,0.98)+top*0.08)
    # Oblique break planes interrupt the horizontal bedding.
    for i in teeth.randi_range(7,14):
        var a := Vector2.from_angle(i*2.39+phi)
        var v := Vector3(a.x,teeth.randf_range(-0.82,0.84),a.y).normalized()
        rock.cut(v,rock.extent(v)-teeth.randf_range(0.043,0.151))
    _erode(rock,Basis.IDENTITY,Vector3.ZERO,STEP)
    return rock


func _ledges(rock: Solid) -> void:
    var count := rng.randi_range(2,5)
    var start := rng.randf_range(0.67,2.21)
    for i in count:
        var heading := Vector2.from_angle(start+TAU*(i+rng.randf_range(-0.23,0.23))/count)
        var radial := Vector3(heading.x*width,0,heading.y*depth)
        var at := radial*rng.randf_range(0.66,0.83)
        at.y = rng.randf_range(-0.50,-0.13)*height + Vector2(at.x,at.z).dot(dip)*0.46
        var distance := rng.randf_range(0.21,0.32)
        var length := rng.randf_range(0.21,0.51)
        var thick := rng.randf_range(0.097,0.206)
        if flaky:
            thick *= teeth.randf_range(0.62,0.94)
            length *= teeth.randf_range(0.99,1.29)
        var y := Vector3(-fault.x,1,-fault.y).normalized()
        var x := y.cross(radial).normalized()
        var b := Basis(x,y,x.cross(y)).rotated(y,rng.randf_range(-0.28,0.28))
        var spur := Solid.new(Vector3(length,thick,distance))
        for j in 9:
            var a := Vector2.from_angle(TAU*j/9+rng.randf_range(-0.21,0.21))
            var n := Vector3(a.x/length,rng.randf_range(-0.68,0.68)/thick,a.y/distance)
            spur.cut(n,rng.randf_range(0.79,1.29))
        for j in teeth.randi_range(4,8):
            var a := Vector2.from_angle(2.84*j)
            var v := Vector3(a.x,teeth.randf_range(-0.81,0.81),a.y).normalized()
            spur.cut(v,spur.extent(v)-teeth.randf_range(0.021,0.069))
        at = _inset(rock,at,Vector3.DOWN*height*0.42)
        _erode(spur,b,at,STEP*0.90)


# Refine the longest edge in the original plane. Adjacent polygons
# acquire the same edge samples, including across sharp normal changes.
func _erode(solid: Solid, axes: Basis, pos: Vector3, step: float) -> void:
    step *= maxf(1.0,spread)
    for face in solid.faces:
        var center := Vector3.ZERO
        for p in face.loop:
            center += p
        center = pos + axes*(center/face.loop.size())
        var n := axes*face.n
        var age := clampf(0.49+0.48*n.y+rng.randf_range(-0.32,0.31),0,1)
        # The projection basis is that of the entire break plane.
        # Small displaced triangles must not each carry a new photograph.
        var shade := Color(0.5+0.5*n.x,0.5+0.5*n.y,0.5+0.5*n.z,age)
        stone_uv = Vector2(rng.randf(),piece)
        var a := pos+axes*face.loop[-1]
        for point in face.loop:
            var b := pos+axes*point
            if (a-center).cross(b-center).length_squared()>1.0e-14:
                if n.dot((a-center).cross(b-center)) < 0.0:
                    _split(center,a,b,shade,step*step)
                else:
                    _split(center,b,a,shade,step*step)
            a = b
    piece += 1


func _split(a: Vector3,b: Vector3,c: Vector3,shade: Color,limit: float) -> void:
    var ab := a.distance_squared_to(b)
    var bc := b.distance_squared_to(c)
    var ca := c.distance_squared_to(a)
    if maxf(ab,maxf(bc,ca)) <= limit:
        var u := _warp(a)
        var v := _warp(b)
        var w := _warp(c)
        var n := (w-u).cross(v-u)
        if n.length_squared() < 1e-16:
            return
        n = n.normalized()
        batch.vertex(u,n,shade,stone_uv)
        batch.vertex(v,n,shade,stone_uv)
        batch.vertex(w,n,shade,stone_uv)
    elif ab >= bc and ab >= ca:
        var m := (a+b)*0.5
        _split(a,m,c,shade,limit)
        _split(m,b,c,shade,limit)
    elif bc >= ca:
        var m := (b+c)*0.5
        _split(b,m,a,shade,limit)
        _split(m,c,a,shade,limit)
    else:
        var m := (c+a)*0.5
        _split(c,m,b,shade,limit)
        _split(m,a,b,shade,limit)


func _warp(v: Vector3) -> Vector3:
    var key := Vector3i((v*100000.0).round())
    if warp_cache.has(key):
        return warp_cache[key]
    var a := noise.get_noise_3dv(v*3.1)
    var b := noise.get_noise_3dv(v*8.6+Vector3.ONE*19.0)
    var c := noise.get_noise_3dv(v*18.0+Vector3.ONE*4.8)
    var radial := Vector3(v.x*0.75,(v.y+0.36*height)*2.1,v.z).normalized()
    var h := v.y-Vector2(v.x,v.z).dot(fault)-level+0.094*a+0.027*b
    var lip := smoothstep(-0.034,0.036,h)
    var rift := 1.0-smoothstep(0.004,0.069,absf(h))
    var crack := 0.055*rift*fault_depth+(1.0-smoothstep(0.01,0.046,absf(h+lamina)))*notch*0.049
    var u := v + radial*(0.064*a+0.028*b+0.015*c-crack)
    u += (lip-0.5)*shear*fault_depth
    u += Vector3(b,c,a)*0.012
    if split:
        u = v.lerp(u,0.58)
    warp_cache[key] = u
    return u


# Survey at enlarged scale so narrow splinters survive the triangle
# intersection tolerance. Pin coordinates always return to root space.
func surface(xz: Vector2, below := false) -> Array:
    var o := Vector3(xz.x,0,xz.y)*RAY_SCALE
    var h := Vector3.UP*RAY_SCALE*(1.9 if not below else -1.9)
    var hit := survey.intersect_segment(o+h,o-h)
    if hit.is_empty():
        return []
    return [hit.position/RAY_SCALE,hit.normal]


func seat(group: Habit) -> void:
    if group.plan.form==Plan.Form.SHEAF:
        var center := surface(Vector2.ZERO)
        if not center.is_empty():
            for p in group.plates:
                p.center += center[0]
        group.place_pins()
        return
    for p in group.plates:
        var foot := p.center - p.axes.y*p.half.y
        var point := Vector2(foot.x,foot.z)
        var at := surface(point)
        for i in 4:
            if not at.is_empty():
                break
            point *= 0.83
            at = surface(point)
        if not at.is_empty():
            var inside := minf(0.131,0.22*p.half.y)
            p.center += at[0]-foot-Vector3.UP*inside
    group.place_pins()


func _map(crystals: PackedVector3Array) -> ImageTexture:
    cast.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*RAY_SCALE)*crystals)
    var image := Image.create(ROWS.x,ROWS.y,false,Image.FORMAT_RGBA8)
    # Opposite sentinels keep both relief channels outside the host at
    # a filtered edge, especially when looking through the lower fan.
    image.fill(Color(0,0,0,1))
    var v := Vector3.UP*RAY_SCALE*2.7
    var lamps := [Vector3(-0.74,0.83,0.56),Vector3(-0.35,0.95,-0.27),
            Vector3(0.65,0.79,0.32),Vector3(0.18,0.78,-0.58)]
    ground.resize(ROWS.x*ROWS.y)
    for j in ROWS.y:
        for i in ROWS.x:
            var xz := ((Vector2(i,j)+Vector2.ONE*0.5)/Vector2(ROWS)-Vector2.ONE*0.5)*SPAN
            var p := Vector3(xz.x,0,xz.y)*RAY_SCALE
            var hit := survey.intersect_segment(p+v,p-v)
            if hit.is_empty():
                continue
            var y: float = hit.position.y/RAY_SCALE
            var normal: Vector3 = hit.normal
            ground[j*ROWS.x+i] = Vector4(normal.x,normal.y,normal.z,y)
            var base := 1.0
            if split:
                var lower := survey.intersect_segment(p-v,p+v)
                if not lower.is_empty():
                    base = 0.50+0.40*lower.position.y/RAY_SCALE
            var other := cast.intersect_segment(p-v,p+v)
            var shadow := 0.0
            if not other.is_empty():
                shadow = 1.0-smoothstep(-0.018,0.25,other.position.y/RAY_SCALE-y)
            var dim := 0.0
            var point: Vector3 = hit.position
            for lamp: Vector3 in lamps:
                var block := cast.intersect_segment(point,point+RAY_SCALE*lamp)
                if not block.is_empty():
                    var gap := point.distance_to(block.position)/RAY_SCALE
                    dim += (1.0-smoothstep(0.09,1.08,gap))*0.25
            image.set_pixel(i,j,Color(0.5+0.40*y,shadow,dim,base))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)


func attach(parent: Node3D, gem: ShaderMaterial, crystals: PackedVector3Array) -> void:
    var bed := material
    bed.shader = _surface
    var relief := _map(crystals)
    bed.set_shader_parameter("bump",RELIEF)
    bed.set_shader_parameter("split",split)
    bed.set_shader_parameter("strata",Vector4(fault_depth,flecks,notch,lamina))
    bed.set_shader_parameter("fault",Vector3(fault.x,fault.y,level))
    for mat: ShaderMaterial in [bed,gem]:
        mat.set_shader_parameter("rock_map",relief)
        mat.set_shader_parameter("rock_span",SPAN)
        mat.set_shader_parameter("scan",SCAN)
        mat.set_shader_parameter("fresh",Vector3(fresh.r,fresh.g,fresh.b))
        mat.set_shader_parameter("crust",Vector3(rind.r,rind.g,rind.b))
        mat.set_shader_parameter("host_shift",offset)
    batch.finish(parent,"Host",bed,"base")
