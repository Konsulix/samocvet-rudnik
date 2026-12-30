## One controller per moving stone. No shared material state and no scene
## access on the build thread. All directions are in the specimen frame.
extends Node3D

var glass: ShaderMaterial
var up := Vector3.UP
var velocity := Vector3.ZERO
var last_frame := Basis.IDENTITY
var ripple := 0.0
var time := 0.0
var is_reunion := false
var rng := RandomNumberGenerator.new()
var wait := 0.0
var opening := false
var travel := 0.0

func countertide(mat: ShaderMaterial) -> void:
    name = "Countertide"
    glass = mat
    _water()

func reunion(mat: ShaderMaterial,sd: int) -> void:
    name = "Cleavage"
    glass = mat
    rng.seed = sd ^ 0x7B99A
    is_reunion = true
    glass.set_shader_parameter("opening",1.0)
    _cycle(1.05)

func _cycle(pause: float) -> void:
    # All sections share a clock and twist. Staggered travel lets a
    # closing outer blade pass through its still-open neighbour.
    wait = pause
    travel = rng.randf_range(1.48,2.65)
    time = 0.0

func _ribbons(delta: float) -> void:
    if wait>0.0:
        wait -= delta
        if wait>0.0: return
        delta = -wait
    time += delta
    var progress := smoothstep(0.0,travel,time)
    glass.set_shader_parameter("opening",progress if opening else 1.0-progress)
    if time>=travel:
        opening = not opening
        _cycle(rng.randf_range(0.75,2.65) if opening else rng.randf_range(1.25,3.8))

func _ready() -> void:
    if is_reunion: return
    last_frame = global_transform.basis.orthonormalized()
    up = last_frame.transposed()*Vector3.UP
    _water()

func _water() -> void:
    glass.set_shader_parameter("free_surface",Vector4(up.x,up.y,up.z,ripple))
    glass.set_shader_parameter("current_time",time)

func _process(delta: float) -> void:
    if delta<=0.0: return
    if is_reunion:
        _ribbons(delta)
        return
    var frame := global_transform.basis.orthonormalized()
    var target := frame.transposed()*Vector3.UP
    var q := (last_frame.transposed()*frame).get_rotation_quaternion()
    last_frame = frame
    var turn := Vector3(q.x,q.y,q.z)*(-2.0 if q.w<0.0 else 2.0)
    # A yaw still tugs at a shallow pool, even without changing its roof.
    var yaw := clampf(turn.dot(target)/delta,-4.0,4.0)
    target = (target+Vector3.RIGHT.slide(target)*yaw*0.047).normalized()
    if turn.length()>0.001 and ripple<0.035 and turn.length()/delta>0.29:
        time = 0.0
    ripple = minf(1.0,ripple*exp(-2.65*delta)+turn.length()*0.95)
    if up.distance_squared_to(target)<1e-9 and velocity.length_squared()<1e-7 and ripple<0.0004:
        if ripple==0.0 and up==target: return
        up=target
        velocity=Vector3.ZERO
        ripple=0.0
        _water()
        return
    # Second-order angular spring on the unit sphere. Unlike a Cartesian
    # lerp it has a well-defined trajectory even for a sudden half-turn.
    var dt := minf(0.24,delta)
    time += dt
    while dt>0.0:
        var step := minf(1.0/120.0,dt)
        var axis := up.cross(target)
        var angle := atan2(axis.length(),up.dot(target))
        if axis.length_squared()<1e-12 and angle>PI*0.5:
            axis = turn.slide(up)
            if axis.length_squared()<1e-12:
                axis = up.cross(Vector3.RIGHT if absf(up.x)<0.9 else Vector3.BACK)
        velocity += (axis.normalized()*(angle*68.0)-velocity*8.15)*step
        velocity = velocity.slide(up).limit_length(7.5)
        if velocity.length_squared()>1e-12:
            up = up.rotated(velocity.normalized(),velocity.length()*step).normalized()
        dt -= step
    _water()
