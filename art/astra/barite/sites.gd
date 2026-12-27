## Independent vertical ray test of the exposed rock and the clearance
## offered to the game. Rays also sample the perimeter of every root disk.
extends SceneTree

const Barite := preload("res://scripts/astra/barite.gd")
const SCALE := 24.0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 48
    var use := {}
    var errors := 0
    var centers := 0
    var sparse := 0
    var missing := []
    for sd in range(1,total+1):
        var model := Barite.build(sd)
        var parts: Array = model.get_meta("life_geometry")
        var kind: String = model.get_meta("rock_share").kind
        var sites: Array = model.get_meta("life_area")
        var spots: Array = model.get_meta("life_spots")
        if kind=="none":
            if parts[1].size() or model.get_meta("mass").rock or sites.size() or spots.size(): errors += 1
            model.free()
            continue
        if sites.is_empty(): missing.append(sd)
        var ground: Array = model.get_meta("life_top")
        var host: TriangleMesh = ground[0]
        var height: Vector3 = Vector3.UP*ground[1]*4.0
        var solids := TriangleMesh.new()
        var cloud := PackedVector3Array()
        for i in parts.size():
            if i!=1: cloud.append_array(parts[i])
        solids.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*cloud)
        var up := Vector3.UP*SCALE*4.0
        var count := 0
        var free := 0
        for z in 38:
            for x in 48:
                var origin := Vector3((x-23.5)/15.0,0,(z-18.5)/15.0)
                var p: Vector3 = origin*ground[1]
                var hit := host.intersect_segment(p+height,p-height)
                if hit.is_empty(): continue
                count += 1
                if solids.intersect_segment(origin*SCALE+up,origin*SCALE-up).is_empty():
                    free += 1
        var ratio := float(free)/maxi(1,count)
        var stats: Vector4 = use.get(kind,Vector4.ZERO)
        use[kind] = stats+Vector4(1,ratio,sites.size(),spots.size())
        var start := errors
        for row: Array in sites+spots:
            var p: Vector3 = row[0]*SCALE
            var point: Vector3 = row[0]*ground[1]
            var hit := host.intersect_segment(point+height,point-height)
            if hit.is_empty() or point.distance_to(hit.position)>0.003: errors += 1
            for j in 9:
                var x := p
                if j: x += Vector3.RIGHT.rotated(Vector3.UP,TAU*j/8.0)*row[2]*SCALE
                if not solids.intersect_segment(x+up,x-up).is_empty():
                    errors += 1
                    break
        if errors>start: print("BAR clearance seed ",sd," ",errors-start," failed")
        centers += sites.size()
        sparse += spots.size()
        model.free()
    for key in use:
        var stat: Vector4 = use[key]
        print("BAR ",key," ",int(stat.x)," open ",stat.y/stat.x," area ",stat.z/stat.x," spots ",stat.w/stat.x)
    print("BAR ",total," finds, ",centers," dense, ",sparse," sparse, ",errors," issues, empty ",missing)
    quit(int(errors>0))
