## Godot --headless --path godot --script <absolute path> -- cuts
extends SceneTree

const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Batch := preload("res://scripts/astra/batch.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("cuts"):
        quit(test_cuts())
        return
    quit(1)

func test_cuts() -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7831602
    var breaks := 0
    var max_gap := 0.0
    var smallest := 1.0
    var worst := 0.0
    var failures := 0
    for i in 256:
        var batch := Batch.new()
        var axis := Vector3(rng.randf_range(-1,1),rng.randf(),rng.randf_range(-1,1)).normalized()
        var cut := Cut.new(Vector3.ZERO,axis,1.0,rng.randf_range(3.1,7.6),rng.randf()*TAU,
                i%Cut.LIMIT,rng,rng.randf(),i%3==0,rng.randf_range(0.52,1.0))
        cut.emit(batch)
        if cut.strike.y>0: breaks += 1
        # The signed vector area of a closed mesh is zero, independent of shape.
        var area := Vector3.ZERO
        for j in range(0,batch.positions.size(),3):
            var a := batch.positions[j]
            var b := batch.positions[j+1]
            var c := batch.positions[j+2]
            var normal := batch.normals[j]
            var face := (c-a).cross(b-a)
            if not face.is_finite() or not normal.is_normalized(): failures += 1
            smallest = minf(smallest,face.normalized().dot(normal))
            area += face
        max_gap = maxf(area.length(),max_gap)
        for k in cut.faces.size():
            for p in cut.faces[k]:
                for plane in cut.planes:
                    worst = maxf(worst,plane.distance_to(p))
        var pin := cut.pin(0.65)
        if not pin[0].is_finite() or not pin[1].is_normalized(): failures += 1
    print("CUTS 256, struck ",breaks,", invalid ",failures,", max area residual ",max_gap,
        ", min winding dot ",smallest,", max overflow ",worst)
    return int(failures>0 or max_gap>0.0005 or smallest<0.98 or worst>0.0001)
