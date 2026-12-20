## --headless --path godot --script <absolute path> -- 1-48
## or a comma-separated seed list plus "repeat" for a worker replay.
extends SceneTree

const Alex := preload("res://scripts/astra/alexandrite.gd")
const Matrix := preload("res://scripts/astra/alex_matrix.gd")

var failures := 0

func _init() -> void:
    _run.call_deferred()

func _validate(ok: bool, note: String) -> void:
    if not ok:
        print("FAIL ",note)
        failures += 1

# Test actual vertical rays against all clipped faces. Disregard the
# underside and the sloped outer skirt in this estimate of open top area.
func _open(g: Alex) -> float:
    var bed := g.bed
    var upper := 0
    var free := 0
    var samples := Matrix.RES
    var hits: Array[Vector3] = []
    for gem in g.gems:
        hits.append((gem.axes.transposed()*bed.frame.y)/gem.abc)
    for j in range(0,samples,2):
        for i in range(0,samples,2):
            var h := bed.heights[i+j*samples]
            if h<143:
                continue
            upper += 1
            var p := bed.frame*Vector3(((i+0.5)/samples-0.5)*2.52*bed.size.x,(h-184)/255.0,
                    ((j+0.5)/samples-0.5)*2.52*bed.size.z)
            var covered := false
            for index in g.gems.size():
                var gem := g.gems[index]
                var local := (gem.axes.transposed()*(p-gem.centre))/gem.abc
                var ray := hits[index]
                var entry := 0.0
                var leave := 4.0
                for plane in gem.cut.planes:
                    var rate := plane.normal.dot(ray)
                    var d := -plane.distance_to(local)
                    if absf(rate)<0.00001:
                        if d<0.0:
                            leave = -1
                    elif rate>0:
                        leave = minf(leave,d/rate)
                    else:
                        entry = maxf(entry,d/rate)
                    if leave<entry:
                        break
                if leave>=entry:
                    covered = true
                    break
            if not covered:
                free += 1
    return free/float(maxi(1,upper))

func _fingerprint(root_3d: Node3D) -> Array:
    var parts := [root_3d.get_meta("astra_genes"),root_3d.get_meta("grown"),
        root_3d.get_meta("rock_share"),root_3d.get_meta("composition"),root_3d.get_meta("mass")]
    for item in root_3d.get_children():
        if item is MeshInstance3D:
            var data: Array = item.mesh.surface_get_arrays(0)
            parts.append([item.name,item.get_aabb(),hash(data)])
    return parts

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var spec := args[0] if not args.is_empty() else "1-48"
    var seeds := PackedInt64Array()
    if spec.contains("-"):
        for i in range(int(spec.get_slice("-",0)),int(spec.get_slice("-",1))+1):
            seeds.append(i)
    else:
        for i in spec.split(","):
            seeds.append(int(i))
    var counts := {"compact":0,"medium":0,"wide":0}
    var measured := {"compact":Vector2.ZERO,"medium":Vector2.ZERO,"wide":Vector2.ZERO}
    for seed_v in range(1,4097):
        counts[Alex.rock_share(seed_v).kind] += 1
    print("AREA ",counts)
    for n in seeds:
        var g := Alex.new()
        var rock := g._grow(n)
        var share := Alex.rock_share(n)
        _validate(rock.get_meta("rock_share")==share,str(n)+" share mismatch")
        var badges: Dictionary = rock.get_meta("astra_genes")
        var pins: Dictionary = rock.get_meta("grown")
        _validate(badges.size()<=5 and badges.size()==pins.size(),str(n)+" gene count")
        for key in badges:
            _validate(pins.has(key) and pins[key][0][0].is_finite()
                and pins[key][0][1].is_normalized(),str(n)+" anchor "+key)
        var actual := _open(g) if not args.has("quick") else 0.0
        measured[share.kind] += Vector2(actual,1.0)
        print("FIND ",n," ",share.kind," ",snappedf(actual,0.001)," ",rock.get_meta("composition"),
            " ",rock.get_meta("matrix")," ",badges.keys()," wear ",snappedf(g.age,0.01))
        if args.has("repeat"):
            var worker := Thread.new()
            worker.start(Alex.build.bind(n))
            var second: Node3D = worker.wait_to_finish()
            _validate(_fingerprint(rock)==_fingerprint(second),str(n)+" worker result differs")
            var mat := rock.get_meta("alex_glass") as ShaderMaterial
            var other := second.get_meta("alex_glass") as ShaderMaterial
            Alex.set_lamp(rock,0.0)
            for value: float in [1.0,0.37,-0.1,1.2,0.0]:
                Alex.set_lamp(second,value)
                _validate(is_equal_approx(other.get_shader_parameter("lamp"),clampf(value,0,1))
                    and is_zero_approx(mat.get_shader_parameter("lamp")),str(n)+" shared lamp")
            second.free()
        rock.free()
    for kind in measured:
        var m: Vector2 = measured[kind]
        if m.y>0:
            print("OPEN ",kind," ",m.x/m.y," n ",int(m.y))
    print("CHECK ",seeds.size()," specimens, ",failures," failures")
    quit(0 if failures==0 else 1)
