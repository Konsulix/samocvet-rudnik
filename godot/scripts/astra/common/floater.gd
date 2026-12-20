extends RefCounted

static func occurs(sd: int, chance: float) -> bool:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x4ab72e03
    return rng.randf()<chance

# emit(foot, axis, length, radius, roll, double_ended)
static func grow(rng: RandomNumberGenerator, emit: Callable, length: float, radius: float, brood: int) -> void:
    var angle := rng.randf_range(0.35,1.04)*(-1 if rng.randf()<0.5 else 1)
    var axis := Vector3(sin(angle),cos(angle),rng.randf_range(-0.2,0.2)).normalized()
    emit.call(-0.5*length*axis,axis,length,radius,rng.randf()*TAU,true)
    var side := Vector3.BACK.cross(axis).normalized()
    var start := rng.randf_range(-0.85,0.85)
    for i in brood:
        var radial := side.rotated(axis,start+2.52*i+rng.randf_range(-0.43,0.43))
        var along := rng.randf_range(-0.18,0.18)
        var foot := axis*length*along+radial*radius*0.57
        var dir := (radial+axis*rng.randf_range(-1.6,1.8)).normalized()
        emit.call(foot,dir,radius*rng.randf_range(1.22,2.13),radius*rng.randf_range(0.21,0.42),rng.randf()*TAU,true)

static func publish(root: Node3D) -> void:
    root.set_meta("life_spots",[])
    root.set_meta("life_area",[])
    root.set_meta("companion_slot",{})
