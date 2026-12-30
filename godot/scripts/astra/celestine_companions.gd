## Only the guest's crystal builder is used. Neither companion ever
## constructs a new rock, draws its own guests or registers extra genes.
extends RefCounted

const Calcite := preload("res://scripts/astra/calcite.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const Sulphur := preload("res://scripts/astra/sulphur_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Growth := preload("res://scripts/astra/celestine_growth.gd")
const EYE := Vector3(0,0.17,0.985)
const UP := Vector3(0,0.985,-0.17)
var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var sulphur: bool
var growth: Growth

func _init(g: Growth, seed_v: int) -> void:
    growth = g
    sulphur = g.guest==Growth.Guest.SULPHUR
    rng.seed = seed_v ^ 0x694fa

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _axis(q: Vector2) -> Vector3:
    var bed := growth.bed
    if bed.hollow:
        return (bed.frame*Vector3(-q.x*0.86,1.21,-q.y*0.86)).normalized()
    var incline := smoothstep(0.94,1.13,q.length())
    return (bed.frame*Vector3(q.x*0.54,1.0-incline*0.49,0.64*q.y+0.21)).normalized()

# Score both clearance along the camera ray and proximity to the host.
func _ledge() -> Vector2:
    var best := -INF
    var choice := Vector2(0,0.8)
    var bed := growth.bed
    var preferred := -1.0 if rng.randf()<0.5 else 1.0
    var start := f(-0.15,0.16)
    for i in 42:
        var a := start+TAU*i/42.0 if bed.hollow else PI*(i+0.4)/42.0
        var q := Vector2.from_angle(a)*f(0.879,0.932) if bed.hollow else Vector2.from_angle(a)*f(0.752,0.945)
        if not bed.hollow and (i%2):
            q = Vector2.from_angle(a)*f(1.012,1.14)
        var foot := bed.surface(q)
        var spot := foot+_axis(q)*(0.081 if sulphur else 0.145)
        var space := INF
        for c in growth.cells:
            # Intersect a line with the box expanded by the companion's
            # half width. A tall and oblique tablet can hide a site even
            # where its centre is far away from the line of sight.
            var inv := c.axes.transposed()
            var local := inv*(spot-c.centre)
            var aim := inv*EYE
            var half := Vector3(1,c.h,c.t)*c.width
            var closest := maxf(0.0,EYE.dot(c.centre-spot))
            var gap := (local+aim*closest).abs()-half
            space = minf(space,gap[gap.max_axis_index()])
            var cube := AABB(-half,half*2.0).grow(0.052)
            if cube.intersects_segment(local,local+aim*2.8)!=null:
                space = minf(space,-0.27)
        var score := clampf(space,-0.46,0.204)*4.0+f(-0.15,0.15)
        if q.length()>1.0: score -= 0.51
        score += 1.02*EYE.dot(spot)+preferred*spot.x*0.27
        if not bed.hollow:
            score += smoothstep(0.18,0.56,absf(spot.x))*0.28
            score -= smoothstep(0.79,1.08,absf(spot.x))*0.82
        else:
            score -= 0.39*UP.dot(spot)
        if score>best:
            best = score
            choice = q
    return choice

# Use a triangle centroid on the near side of the fitted mesh. Calcite
# retains its original local optical frame, so choose the pin after fit.
func _pin(faces: PackedVector3Array) -> Array:
    var best := -INF
    var where := []
    for i in range(0,faces.size(),3):
        var a := faces[i]
        var b := faces[i+1]
        var c := faces[i+2]
        var normal := (c-a).cross(b-a).normalized()
        var centre := (a+b+c)/3.0
        var score := EYE.dot(centre)+0.30*UP.dot(centre)+0.079*EYE.dot(normal)
        if score>best:
            best = score
            where = [centre,normal]
    return where

func emit(root: Node3D) -> Batch:
    var bed := growth.bed
    var q := _ledge()
    var anchor := bed.surface(q)
    var axis := _axis(q)
    if not sulphur:
        var size := f(0.223,0.30)*(0.93 if bed.hollow else 1.0)
        var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,f(-0.88,0.88))
        var sample := Piece.new(Calcite,growth.sd,size,Transform3D(frame,anchor-axis*(size*0.12)))
        sample.finish(root,"Calcite","calcite",false)
        bed.shadow(anchor,size*1.41)
        growth.pins.calcite = [_pin(sample.batch.positions)]
        return sample.batch
    var tangent := q.orthogonal().normalized()
    var size := f(0.137,0.189)*(0.92 if bed.hollow else 1.0)
    var gems: Array[Sulphur] = []
    for i in rng.randi_range(10,16):
        var side := f(-1,1) if i else 0.0
        var uv := q
        if i>0:
            var offset := q*f(-0.09,0.11)+tangent*side*0.36
            uv = (q+offset).limit_length(1.12 if q.length()>1.0 else 0.965)
            if bed.hollow: uv = uv.normalized()*maxf(0.857,uv.length())
        var r := size if i==0 else size*(f(0.49,0.81) if i<6 else f(0.21,0.41))
        var p := bed.surface(uv)
        var y := (_axis(uv)+bed.frame*Vector3(0.56*side,0,0.13)).normalized()
        var axes := Basis(Quaternion(Vector3.UP,y))*Basis(Vector3.UP,f(-PI,PI))
        var gem := Sulphur.new(p+y*r*0.53,axes,r)
        var rise := f(1.24,1.67)
        var waist := f(0.19,0.36)
        var thickness := f(0.68,0.89)
        gem.shape(rise,waist,thickness,(rise+waist)*f(0.79,0.99),
                f(0.78,1.02),thickness*f(0.63,0.99),f(1.02,1.21))
        gem.finish(rng,0.14+0.12*growth.damage)
        gems.append(gem)
        gem.emit(mesh,i,i<6)
        bed.shadow(p,r*1.88)
    growth.pins.sulphur = [_pin(mesh.positions)]
    mesh.finish(root,"Sulphur",_sulphur_glass(gems),"sulphur")
    return mesh

# Same optical hulls and refraction as the sulphur druse. The on_bone
# path seats a small group on an arbitrary surface with no second bed.
func _sulphur_glass(gems: Array[Sulphur]) -> ShaderMaterial:
    var habit := PackedVector4Array()
    var stops := PackedVector4Array()
    var inclusions := PackedVector4Array()
    var centres := PackedVector4Array()
    var turns := PackedVector4Array()
    var neighbours := PackedVector4Array()
    var scars := PackedVector3Array()
    var paths := PackedVector4Array()
    paths.resize(48)
    for gem in gems:
        habit.append(gem.main)
        stops.append(gem.stops)
        inclusions.append(Vector4(f(0.045,0.26),f(0.05,0.31),f(0,1),0))
        centres.append(Vector4(gem.at.x,gem.at.y,gem.at.z,gem.radius))
        var q := gem.frame.get_rotation_quaternion().inverse()
        turns.append(Vector4(q.x,q.y,q.z,q.w))
        for i in 3:
            var id := gem.plane_count+i
            scars.append(gem.cuts[id] if id<gem.cuts.size() else Vector3.ZERO)
        var scores: Array[float] = []
        for other in gems:
            var d2 := other.at.distance_squared_to(gem.at)
            scores.append(other.radius*other.radius/(0.0001+d2) if gem!=other else 0.0)
        var nearest := Vector4.ZERO
        for i in 4:
            var ix := scores.find(scores.max())
            nearest[i] = ix
            scores[ix] = 0.0
        neighbours.append(nearest)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    mat.set_shader_parameter("on_bone",true)
    mat.set_shader_parameter("habit",habit)
    mat.set_shader_parameter("trims",stops)
    mat.set_shader_parameter("inclusions",inclusions)
    mat.set_shader_parameter("centers",centres)
    mat.set_shader_parameter("axes",turns)
    mat.set_shader_parameter("neighbours",neighbours)
    mat.set_shader_parameter("scars",scars)
    mat.set_shader_parameter("path_frame",paths)
    return mat
