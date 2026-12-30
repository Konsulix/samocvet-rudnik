## A small pocket of native sulphur. Choose an exposed ledge from the
## actual relief, then grow squat, truncated orthorhombic bipyramids.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Blade := preload("res://scripts/astra/selenite_blade.gd")
const Bed := preload("res://scripts/astra/selenite_bed.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
var crust: Array[Habit] = []
var crystals := Batch.new()
var rng := RandomNumberGenerator.new()
var pin: Array
var pocket: Vector4

func roll(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func ledge(bed: Bed, blades: Array[Blade]) -> Vector3:
    var best := Vector3.ZERO
    var best_score := -10.0
    var bias := 1.0 if rng.randf()<0.5 else -1.0
    for i in 42:
        var s := bias if i%2 else -bias
        var p := bed.seat(roll(0.26,0.66)*s,roll(0.48,0.84))
        var space := 1.0
        var sight := 1.0
        for b in blades:
            var relative := b.frame.transposed()*(p+Vector3.UP*0.12-b.foot)
            var advance := b.frame.transposed()*Vector3(0.0,0.022,0.117)
            for step in 5:
                var sep := maxf(absf(relative.x)-b.radius,absf(relative.z)-b.radius*b.depth)
                sep = maxf(sep,maxf(-relative.y,relative.y-b.radius*b.high))
                if step==0: space = minf(space,sep)
                sight = minf(sight,sep)
                relative += advance
        var score := p.y*0.84+p.z*0.56+clampf(space,-0.2,0.095)+0.087*s*bias
        score += clampf(sight,-0.24,0.13)*2.6
        if score>best_score:
            best=p
            best_score=score
    return best

func build(sd: int,bed: Bed,blades: Array[Blade]) -> void:
    rng.seed = sd ^ 0x7E321
    var p := ledge(bed,blades)
    var scale := roll(0.094,0.126)
    pocket = Vector4(p.x,p.y,p.z,scale)
    var axis := Basis(Vector3.UP,roll(-1.3,1.3))*Basis(Vector3.RIGHT,roll(0.05,0.43))
    grow(p,axis,scale)
    pin = [p+axis.y*scale*1.35,axis.y]
    var count := rng.randi_range(10,22)
    var sweep := roll(-0.49,0.46)
    for i in count:
        var size := scale*pow(0.91-0.72*i/float(count),1.39)
        var angle := roll(0.0,TAU)
        var r := roll(0.94,1.79)+0.67*i/count
        var x := r*cos(angle)
        var z := r*sin(angle)*0.43+sweep*x
        var point := bed.seat((p.x+x*scale)/bed.span.x,(p.z+z*scale)/bed.span.y)
        if absf(point.y-p.y)>0.144: continue
        grow(point,axis*Basis(Vector3.UP,angle)*Basis(Vector3.BACK,roll(-0.86,0.85)),size)

func grow(p: Vector3,frame: Basis,radius: float) -> void:
    # The same closed {111}/{110} shell and ray data as native Sulphur.
    # Instantiate only its habit, never the distribution of guests on it.
    var gem := Habit.new(p+frame.y*radius*0.32,frame,radius)
    var rise := roll(1.13,1.58)
    var waist := roll(0.13,0.28)
    var thick := roll(0.66,0.89)
    gem.shape(rise,waist,thick,(rise+waist)*roll(0.82,0.98),roll(0.79,1.0),
            thick*roll(0.68,0.95),roll(1.02,1.19))
    gem.haze = roll(0.04,0.24)
    gem.honey = roll(0.08,0.29)
    gem.finish(rng,roll(0.05,0.48))
    gem.emit(crystals,crust.size(),radius>0.065)
    crust.append(gem)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    mat.set_shader_parameter("free_growth",true)
    var habit := PackedVector4Array()
    var stops := PackedVector4Array()
    var traits := PackedVector4Array()
    var scars := PackedVector3Array()
    var centers := PackedVector4Array()
    var axes := PackedVector4Array()
    var neighbours := PackedVector4Array()
    var paths := PackedVector4Array()
    for gem in crust:
        habit.append(gem.main)
        stops.append(gem.stops)
        traits.append(Vector4(gem.honey,gem.haze,gem.phase,0.0))
        centers.append(Vector4(gem.at.x,gem.at.y,gem.at.z,gem.radius))
        var q := gem.frame.get_rotation_quaternion().inverse()
        axes.append(Vector4(q.x,q.y,q.z,q.w))
        paths.append(Vector4.ZERO)
        for i in 3:
            var k := gem.plane_count+i
            scars.append(gem.cuts[k] if k<gem.cuts.size() else Vector3.ZERO)
        # Largest solid angles first. The same four neighbours drive
        # contact shading and the refracted exit ray.
        var candidates: Array[Vector2] = []
        for i in crust.size():
            var peer := crust[i]
            if gem==peer: continue
            candidates.append(Vector2(gem.at.distance_squared_to(peer.at)/pow(peer.radius,2.0),i))
        candidates.sort()
        var ids := Vector4(-1,-1,-1,-1)
        for i in mini(4,candidates.size()): ids[i]=candidates[i].y
        neighbours.append(ids)
    mat.set_shader_parameter("habit",habit)
    mat.set_shader_parameter("trims",stops)
    mat.set_shader_parameter("inclusions",traits)
    mat.set_shader_parameter("scars",scars)
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("neighbours",neighbours)
    mat.set_shader_parameter("path_frame",paths)
    crystals.finish(parent,"Sulphur",mat,"sulphur")
