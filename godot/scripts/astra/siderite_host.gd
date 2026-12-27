## A vein wall with joint planes and a broken heel. All the hard planes
## meet before displacement. Bisecting by edge length keeps each shared
## seam identical even if its two neighbours are very different in area.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Concretion := preload("res://scripts/astra/siderite_concretion.gd")
const WALL := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const CHIPS := preload("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg")
const NORMALS := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")
const FRESH := [Vector3(.115,.143,.172),Vector3(.384,.356,.288),Vector3(.091,.165,.144)]
const RIND := [Vector3(.044,.045,.045),Vector3(.143,.086,.051),Vector3(.052,.055,.041)]
const ROCKS := ["shale","marl","chlorite"]
const SCALE := 20.0
const RES := 96

var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var blocks := Batch.new()
var surface := TriangleMesh.new()
var family: int
var slope: Vector2
var split: Vector2
var beds: Vector3
var shift: float
var radii: Vector3
var span: float
var step_size: float
var profile: ImageTexture
var cache := {}
var stone_tint: Color
var wall_normal: Vector3
var fresh: Vector3
var crust: Vector3
var section: Concretion
var frame := Basis.IDENTITY

func _init(sd: int, size: Vector3, tilt: Vector2, orientation := Basis.IDENTITY) -> void:
    rng.seed = sd ^ 0x32840a99
    slope = tilt
    radii = size
    step_size = size.x*.052
    span = 2.95*maxf(radii.x,radii.z)
    relief.seed = rng.randi_range(-10000000,10000000)
    relief.noise_type = FastNoiseLite.TYPE_SIMPLEX
    relief.fractal_octaves = 3
    relief.fractal_gain = .396
    relief.frequency = _f(2.15,3.15)/size.x
    var style := rng.randf()
    family = 0 if style<.43 else (1 if style<.74 else 2)
    fresh = FRESH[family]*_f(.83,1.14)
    crust = RIND[family]*_f(.72,1.29)
    split = Vector2.from_angle(_f(-PI,PI))
    shift = _f(-.37,.37)
    beds = Vector3(_f(-.55,.56),1,_f(-.35,.42)).normalized()
    frame = orientation
    if frame==Basis.IDENTITY:
        _quarry()
    else:
        section = Concretion.new(blocks,rng,radii,relief)
    cache.clear()
    surface.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*blocks.positions)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _plane(normal: Vector3, distance: float) -> Plane:
    return Plane(normal.normalized(),distance/normal.length())

func _quarry() -> void:
    # Oblique break on the bottom, horizontal gallery above, irregular
    # vertical joints. More inclined blows take flakes off the underside.
    var limits: Array[Plane] = [Plane(Vector3.UP,0.0),
        _plane(Vector3(_f(-.26,.24),-1,_f(-.16,.19)),radii.y)]
    var count := rng.randi_range(7,11)
    var phase := _f(-PI,PI)
    for i in count:
        var angle := phase+(i+_f(-.21,.21))*TAU/count
        var n := Vector3(cos(angle)/radii.x,_f(-.39,.4)/radii.x,sin(angle)/radii.z)
        var offset := _f(.777,.975)
        limits.append(_plane(n,offset))
        if rng.randf()<.61:
            n.y = _f(.84,1.74)/radii.x
            limits.append(_plane(n,offset-_f(.053,.21)))
    var heels := rng.randi_range(5,8)
    for i in heels:
        var angle := phase+(i+_f(-.28,.28))*TAU/heels
        var n := Vector3(cos(angle)/radii.x,-_f(.63,1.31)/radii.y,sin(angle)/radii.z)
        limits.append(_plane(n,_f(.45,.81)-n.y*radii.y*.73))
    # Enumerate the vertices of each convex face and walk them clockwise.
    var corners: Array[PackedVector3Array] = []
    for _p in limits: corners.append(PackedVector3Array())
    for i in limits.size():
        for j in i:
            for k in j:
                var cross_point = limits[i].intersect_3(limits[j],limits[k])
                if cross_point==null: continue
                var q: Vector3 = cross_point
                var outside := false
                for cut in limits:
                    # The three defining planes meet here by construction.
                    # A shallow angle can amplify roundoff on these three.
                    # Only a fourth plane may reject this corner.
                    if cut.distance_to(q)>0. and cut!=limits[i] and cut!=limits[j] and cut!=limits[k]:
                        outside = true
                        break
                if outside: continue
                for index in [i,j,k]:
                    corners[index].append(q)
    for i in corners.size():
        var ring := corners[i]
        if ring.size()<3: continue
        var mid := Vector3.ZERO
        for p in ring: mid+=p
        mid /= float(ring.size())
        var u := (ring[0]-mid).normalized()
        var v := u.cross(limits[i].normal)
        var order: Array[Vector2] = []
        for j in ring.size():
            var q := ring[j]-mid
            order.append(Vector2(atan2(q.dot(v),q.dot(u)),j))
        order.sort()
        var age := _f(.58,1.) if i==0 else _f(.0,.79)
        if limits[i].normal.y<-.32: age*=.42
        stone_tint = Color(age,_f(.29,.83),.5,1.0)
        wall_normal = limits[i].normal
        wall_normal = (wall_normal-Vector3(slope.x,0.,slope.y)*wall_normal.y).normalized()
        for j in order.size():
            _slice(mid,ring[int(order[j-1].y)],ring[int(order[j].y)])

func _chip(p: Vector3) -> Vector3:
    if cache.has(p): return cache[p]
    var g := relief.get_noise_3dv(p)
    var grit := relief.get_noise_3dv(p*3.47)
    var teeth := relief.get_noise_3dv(p*9.39)
    var xz := Vector2(p.x/radii.x,p.z/radii.z)
    var rim := smoothstep(.3,.96,xz.length())
    var level := -p.y/radii.y
    var cut := xz.dot(split)+.087*g+shift-.37*level
    var seam := p.dot(beds)/radii.x+.037*g+.019*grit
    var crack := 1.0-smoothstep(.011,.113,absf(cut))
    var shelf := smoothstep(-.031,.066,cut)-.5
    var layer := 1.0-smoothstep(.096,.74,absf(sin(15.*seam+shift*7.)))
    var raw := .056*g+.016*grit+.006*teeth
    var step := .084*shelf-.051*crack
    var side := rim*(raw+step-.018*layer+.005*teeth)
    var offset := Vector3(p.x*side,0.,p.z*side)
    offset.y = Vector2(p.x,p.z).dot(slope)+radii.x*(raw+step-.009*layer*rim)
    offset.y += .048*level*(g+.24*grit+split.dot(xz))
    var result := p+offset
    cache[p] = result
    return result

func _slice(a: Vector3, b: Vector3, c: Vector3) -> void:
    var ab := a.distance_squared_to(b)
    var bc := b.distance_squared_to(c)
    var ca := c.distance_squared_to(a)
    var m := maxf(ab,maxf(bc,ca))
    if m>step_size*step_size:
        if m==ab:
            var h := (a+b)*.5
            _slice(a,h,c)
            _slice(h,b,c)
        elif m==bc:
            var h := (b+c)*.5
            _slice(b,h,a)
            _slice(h,c,a)
        else:
            var h := (c+a)*.5
            _slice(c,h,b)
            _slice(h,a,b)
        return
    var x := _chip(a)
    var y := _chip(b)
    var z := _chip(c)
    var n := (z-x).cross(y-x)
    if n.length_squared()<1e-18: return
    n = n.normalized().lerp(wall_normal,.42).normalized()
    blocks.vertex(x,n,stone_tint)
    blocks.vertex(y,n,stone_tint)
    blocks.vertex(z,n,stone_tint)

# Only the displaced mesh determines the seat. The scaled query avoids
# losing contacts on narrow triangles to a fixed intersection epsilon.
func sample_at(x: float, z: float) -> Dictionary:
    var hit := surface.intersect_ray(Vector3(x,2.,z)*SCALE,Vector3.DOWN)
    if not hit.is_empty():
        hit.position /= SCALE
    return hit

func _profile(crystals: Batch, guests: Batch) -> void:
    var brush := TriangleMesh.new()
    var inverse := Transform3D(frame.transposed(),Vector3.ZERO)
    var gems := crystals.positions
    if guests:
        gems = gems.duplicate()
        gems.append_array(guests.positions)
    brush.create_from_faces(inverse.scaled(Vector3.ONE*SCALE)*gems)
    var atlas := Image.create_empty(RES,RES,false,Image.FORMAT_RGBA8)
    for j in RES:
        var z := ((float(j)+.5)/RES-.5)*span
        for i in RES:
            var x := ((float(i)+.5)/RES-.5)*span
            var top := sample_at(x,z)
            if top.is_empty(): continue
            var y: float = top.position.y
            var foot := brush.intersect_ray(Vector3(x,-2.,z)*SCALE,Vector3.UP)
            var cover := 0.0
            if not foot.is_empty():
                cover = 1.-smoothstep(-.01,.385,foot.position.y/SCALE-y)
            var raised := brush.intersect_ray(Vector3(x,2.4,z)*SCALE,Vector3.DOWN)
            var high := y
            if not raised.is_empty():
                high = maxf(y,raised.position.y/SCALE)
            atlas.set_pixel(i,j,Color(.53+.63*y,cover,.34+.43*high,1.))
    atlas.generate_mipmaps()
    profile = ImageTexture.create_from_image(atlas)

func finish(parent: Node3D, crystals: Batch, stone: ShaderMaterial, guests: Batch) -> void:
    _profile(crystals,guests)
    var rock := ShaderMaterial.new()
    rock.shader = load("res://shaders/astra/siderite_host.gdshader")
    rock.set_shader_parameter("chips",CHIPS)
    rock.set_shader_parameter("noise_map",NORMALS)
    rock.set_shader_parameter("layers",beds)
    rock.set_shader_parameter("seam",shift)
    for mat: ShaderMaterial in [stone,rock]:
        mat.set_shader_parameter("to_bed",frame.transposed())
        mat.set_shader_parameter("ore",WALL)
        mat.set_shader_parameter("fresh",fresh)
        mat.set_shader_parameter("crust",crust)
        mat.set_shader_parameter("host",profile)
        mat.set_shader_parameter("bed_span",span)
    if section:
        var transform := Transform3D(frame,Vector3.ZERO)
        blocks.positions = transform*blocks.positions
        blocks.normals = transform*blocks.normals
    blocks.finish(parent,"Jointed wall",rock,"base")
    parent.set_meta("siderite_host",ROCKS[family])
