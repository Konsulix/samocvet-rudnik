## Godot --headless --path godot --script <absolute path> -- cuts
extends SceneTree

const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("cuts"):
        quit(test_cuts())
        return
    if args.has("list"):
        quit(census(int(args[1]) if args.size()>1 else 48))
        return
    if args.has("rock"):
        quit(rocks())
        return
    quit(1)

func rocks() -> int:
    var failures := 0
    for seed_v in [1,6,9,10,11,15,21,24,30]:
        var plan := Layout.new(seed_v)
        plan.grow()
        var matrix := Matrix.new()
        var t := Time.get_ticks_usec()
        matrix.make(seed_v,plan)
        var vertices := matrix.batch.positions
        var elapsed := (Time.get_ticks_usec()-t)*0.001
        var residual := Vector3.ZERO
        var volume := 0.0
        for i in range(0,vertices.size(),3):
            var a := vertices[i]
            var area := (vertices[i+2]-a).cross(vertices[i+1]-a)
            residual += area
            volume += a.dot(area)/6.0
        if residual.length()>0.0001 or volume<0.1: failures += 1
        print("ROCK ",seed_v," ",plan.share.kind," ",vertices.size()/3,
                " triangles, volume %.3f, residual %.8f, %.1f ms" % [volume,residual.length(),elapsed])
    return int(failures>0)

func census(count: int) -> int:
    var counts := {}
    var failures := 0
    var min_gems := 9999
    var max_gems := 0
    for seed_v in range(1,count+1):
        var plan := Layout.new(seed_v)
        var tags := [Layout.HABITS[plan.habit],plan.share.kind,"rock%d"%plan.rock]
        if plan.inside>0: tags.append(Layout.INCLUSIONS[plan.inside])
        if plan.guest>0: tags.append(Layout.GUESTS[plan.guest])
        if plan.morion: tags.append("Morion")
        for tag in tags: counts[tag] = counts.get(tag,0)+1
        if seed_v<=256:
            plan.grow()
            var other := Layout.new(seed_v)
            other.share = {"kind":"test","open":0.0}
            other.size = Vector2(2,2)
            other.grow()
            min_gems = mini(min_gems,plan.prisms.size())
            max_gems = maxi(max_gems,plan.prisms.size())
            if other.prisms.size()!=plan.prisms.size(): failures += 1
            for k in plan.prisms.size():
                var a := plan.prisms[k]
                var b := other.prisms[k]
                if a.origin!=b.origin or a.frame!=b.frame or a.height!=b.height or a.radius!=b.radius:
                    failures += 1
        if seed_v<=64:
            print("%3d  %-47s  tint %.2f  depth %.2f  wear %.2f  %d" % [
                    seed_v," / ".join(tags),plan.warm,plan.opacity,plan.wear,plan.prisms.size()])
    print("CENSUS ",count," ",counts)
    print("Growth across rock sizes ",mini(count,256)," seeds, ",min_gems,"–",max_gems," crystals, ",failures," mismatches")
    return int(failures>0)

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
