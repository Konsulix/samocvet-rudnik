## Headless integration audit. Check roots and empty planting columns
## BEFORE the optional life pass, then let the game's own growers use them.
## -- <comma-separated seeds or first-last> [integrity list] [life]
extends SceneTree

const Stone := preload("res://scripts/astra/realgar.gd")
var failures := 0
var checks := 0
var trees := 0
var high := 0.0
var max_faces := 0
var open := {}
var seats := 0
var collisions := 0

func _init() -> void:
    _check.call_deferred()

func _check() -> void:
    var args := OS.get_cmdline_user_args()
    var ids := args[0].split(",")
    if args[0].contains("-"):
        var bounds := args[0].split("-")
        ids.clear()
        for i in range(int(bounds[0]),int(bounds[1])+1): ids.append(str(i))
    var bands := args[1].split(",") if args.size()>1 else "100".split(",")
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    for sd in ids:
        var last := INF
        for cond in bands:
            var t := Time.get_ticks_usec()
            var root_v := Stone.build(int(sd),{integ=int(cond)})
            var ms := (Time.get_ticks_usec()-t)*0.001
            high = maxf(high,ms)
            var genes := Stone.genes(int(sd))
            var pins: Dictionary = root_v.get_meta("grown")
            var m: Dictionary = root_v.get_meta("mass")
            var share := Stone.rock_share(int(sd))
            var okay: bool = genes==root_v.get_meta("astra_genes") and genes.size()==pins.size()
            if genes.has("floater") and int(cond)<88:
                # Damage at the tip used to restore volume at the opposite end.
                var whole := Stone.Group.new(int(sd),true,100)
                var worn := Stone.Group.new(int(sd),true,int(cond))
                for j in whole.major:
                    var hull := whole.bodies[j].planes
                    if hull.size()<17: continue
                    for k in [15,16]:
                        if not hull[k].is_equal_approx(worn.bodies[j].planes[k]):
                            print("LOST TERMINATION ",sd," ",cond," ",j," ",k)
                            okay = false
            for id in genes:
                if not pins.has(id) or pins[id].is_empty():
                    print("MISSING ",sd," ",cond," ",id)
                    okay = false
                    continue
                var pin: Array = pins[id][0]
                okay = okay and pin[0].is_finite() and pin[1].is_normalized()
            okay = okay and share==root_v.get_meta("rock_share") and root_v.has_meta("palette")
            okay = okay and m.min>0 and m.span>0 and m.units>0 and is_finite(m.min)
            if m.units>last*1.001: print("INCREASE ",sd," ",cond," ",last," -> ",m.units)
            last = m.units
            var areas: Array = root_v.get_meta("life_area")
            var parts: Array = root_v.get_meta("life_geometry")
            var buds := 0
            var tris := 0
            for part in root_v.find_children("*","MeshInstance3D",true,false):
                if part.has_meta("sprout"): buds += 1
                var mesh: Mesh = part.mesh
                for i in mesh.get_surface_count():
                    var a := mesh.surface_get_arrays(i)
                    var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
                    tris += (idx.size() if idx.size() else a[Mesh.ARRAY_VERTEX].size())/3
            max_faces = maxi(tris,max_faces)
            if "sprout" in genes:
                okay = okay and buds>0 and root_v.has_meta("sprout")
                trees += buds
            okay = okay and tris<200000
            if share.kind=="none":
                okay = okay and areas.is_empty() and m.rock==0.0 and not root_v.has_node("Matrix")
            else:
                okay = okay and m.rock>0 and root_v.get_node("Matrix").has_meta("base")
                var all := PackedVector3Array()
                for j in parts.size():
                    if j!=1: all.append_array(parts[j])
                var blocked := TriangleMesh.new()
                blocked.create_from_faces(all)
                var ground: Array = root_v.get_meta("life_top")
                for row: Array in areas:
                    var p: Vector3 = row[0]
                    var hit := blocked.intersect_segment(p-Vector3.UP*0.003,p+Vector3.UP*5.0)
                    var on: Dictionary = ground[0].intersect_segment((p+Vector3.UP*0.02)*ground[1],(p-Vector3.UP*0.02)*ground[1])
                    if not hit.is_empty() or on.is_empty():
                        collisions += 1
                        okay = false
                    seats += 1
                var tally: Vector3 = open.get(share.kind,Vector3.ZERO)
                var rim: AABB = root_v.get_node("Matrix").get_aabb()
                var free := 0
                var total := 0
                for x in 24:
                    for z in 24:
                        var p: Vector3 = rim.position+rim.size*Vector3((x+0.5)/24.0,1.1,(z+0.5)/24.0)
                        var on: Dictionary = ground[0].intersect_segment(p*ground[1],(p-Vector3.UP*4.0)*ground[1])
                        if on.is_empty(): continue
                        total += 1
                        var at: Vector3 = on.position/ground[1]
                        if blocked.intersect_segment(at,at+Vector3.UP*6).is_empty(): free += 1
                if total: open[share.kind] = tally+Vector3(1,float(free)/total,areas.size())
            if not okay: failures += 1
            checks += 1
            print("AUDIT ",sd,"/",cond," ok=",okay," ms=",snappedf(ms,0.1)," tris=",tris,
                    " sites=",areas.size()," buds=",buds," ",genes.keys())
            if "life" in args:
                life.call("grow_rolled",root_v,int(sd))
                print("GROWN ",sd," ",root_v.get_meta("astra_genes"))
            root_v.free()
    for key in open:
        var v: Vector3 = open[key]
        print("ROCK %s n=%d open=%.3f mean_sites=%.1f" % [key,v.x,v.y/v.x,v.z/v.x])
    print("AUDITED ",checks," failures=",failures," peak=",snappedf(high,0.1)," tris=",max_faces,
            " buds=",trees," tested_sites=",seats," collisions=",collisions)
    quit(1 if failures else 0)
