## Headless inspection. Run with -- roll [2000] or -- audit first last
## or -- damage|guest|repeat|tiers first last. No game state is changed.
extends SceneTree

const Q := preload("res://scripts/astra/cuprite.gd")
const S := 32.0
const EYE := Vector3(0,1.42,7)
var errors := 0
var count := {}
var hidden := {}
var rocks := {}
var no_seat := 0
var max_tris := 0
var max_ms := 0.0
var num_pins := 0
var num_sites := 0
var lowest := 9999
var sum_ms := 0.0
var builds := 0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var what := args[0] if not args.is_empty() else "roll"
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 48
    if what=="roll":
        _census(first if args.size()>1 else 2000)
    elif what in ["guest","repeat","tiers"]:
        for sd in range(first,last+1):
            if what=="guest": _guest(sd)
            elif what=="tiers": _tiers(sd)
            else: _repeat(sd)
        print("CHECK ",what," seeds=",last-first+1," errors=",errors)
    else:
        for sd in range(first,last+1):
            var before := INF
            var levels := [100,77,58,25] if what=="damage" else [100]
            for integ: int in levels:
                var t := Time.get_ticks_usec()
                var obj := Q.build(sd,{integ=integ})
                var ms := 0.001*(Time.get_ticks_usec()-t)
                builds += 1
                sum_ms += ms
                max_ms = maxf(max_ms,ms)
                var volume: float = obj.get_meta("mass").units
                check(sd,volume>0.0 and volume<before+0.00001,"mineral volume")
                before = volume
                _inspect(sd,obj,ms,integ==100)
                obj.free()
            if sd%16==0: print("PROGRESS ",sd," errors=",errors," worst=",max_ms)
        for key in rocks:
            var r: Vector2 = rocks[key]
            print("EXPOSED ",key," ",r.x/r.y," n=",r.y)
        check(first,hidden.is_empty(),"occluded callouts")
        check(first,no_seat==0,"missing companion seat")
        print("CHECK builds=",builds," errors=",errors," missing_seat=",no_seat," pins=",num_pins,
            " sites=",num_sites," min=",lowest," hidden=",hidden," worst_ms=",max_ms," mean_ms=",sum_ms/builds," triangles=",max_tris)
    quit(int(errors!=0))

func check(sd: int, yes: bool, label: String) -> void:
    if yes: return
    print("FAILED ",sd," ",label)
    errors+=1

# Test every threshold from both sides, including the two endpoints.
# Face fans share positions at their bevels even where normals differ.
func _tiers(sd: int) -> void:
    var before := INF
    var host := PackedVector3Array()
    for pair in [[100,88],[87,70],[69,50],[49,0]]:
        var first := Q.build(sd,{integ=pair[0]})
        var last := Q.build(sd,{integ=pair[1]})
        var body: MeshInstance3D = first.get_node("Cuprite")
        var twin: MeshInstance3D = last.get_node("Cuprite")
        var bed: MeshInstance3D = first.get_node("Ironstone")
        var rock: PackedVector3Array = bed.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var pts: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var mass: Dictionary = first.get_meta("mass")
        if host.is_empty():
            host = rock
            check(sd,_closed(host),"open slab")
        check(sd,host==rock,"shifted rock")
        check(sd,pts==twin.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] and mass==last.get_meta("mass"),"tier limits")
        check(sd,mass.units<before and mass.units>0.0,"tier loss")
        check(sd,_closed(pts),"open edges at "+str(pair[0]))
        before = mass.units
        first.free()
        last.free()

func _closed(points: PackedVector3Array) -> bool:
    var open := {}
    for i in range(0,points.size(),3):
        for j in 3:
            var a := points[i+j]
            var b := points[i+(j+1)%3]
            if not open.erase([b,a]): open[[a,b]]=true
    return open.is_empty()

func _guest(sd: int) -> void:
    var width := 0.035+float(sd%31)*0.007
    var obj := Q.companion_piece(sd,width)
    var part := obj.get_node("Octahedra") as MeshInstance3D
    var surface := part.mesh.surface_get_arrays(0)
    var positions: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
    var coords: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
    var low := [INF,INF,INF]
    var high := [-INF,-INF,-INF]
    var radius := 0.0
    for i in positions.size():
        var id := int(coords[i].x)
        var p := positions[i]
        low[id]=minf(low[id],p.y)
        high[id]=maxf(high[id],p.y)
        radius=maxf(radius,Vector2(p.x,p.z).length())
    check(sd,radius<=width and low.max()<0.0 and high.min()>0.0,"guest footprint")
    obj.free()

func _repeat(sd: int) -> void:
    var a := Q.build(sd)
    var b := Q.build(sd)
    for key in ["astra_genes","mass","grown","rock_share","companion_slot","life_area"]:
        check(sd,a.get_meta(key)==b.get_meta(key),key)
    for node in a.get_children():
        if not node is MeshInstance3D: continue
        var twin: MeshInstance3D = b.get_node(NodePath(node.name))
        check(sd,node.mesh.surface_get_arrays(0)==twin.mesh.surface_get_arrays(0),"mesh")
        check(sd,node.mesh.surface_get_material(0)!=twin.mesh.surface_get_material(0),"shared material")
    a.free()
    b.free()

func _census(total: int) -> void:
    var rows := []
    var distribution := {}
    var time := Time.get_ticks_usec()
    for sd in range(1,total+1): rows.append(Q.genes(sd))
    print("ROLL_US ",Time.get_ticks_usec()-time)
    for sd in range(1,total+1):
        var genes: Dictionary = rows[sd-1]
        var plan := Q.Plan.new(sd,true,true)
        for flags in 3:
            var expected := genes.duplicate()
            if not (flags&1): expected.erase("nativecu")
            if not (flags&2): expected.erase("malachite")
            check(sd,expected==Q.Plan.new(sd,bool(flags&1),bool(flags&2)).badges,"flags")
        var shape: String = Q.Plan.NAMES[plan.habit]
        var kind: String = Q.rock_share(sd).kind
        for key in genes.keys()+[shape,kind]:
            count[key] = count.get(key,0)+1
        distribution[genes.size()] = distribution.get(genes.size(),0)+1
        print("PALETTE ",sd,",",Q.Plan.TONES[plan.tone],",",int(plan.limonite))
        print("ROW ",sd,",",shape,",",kind,",",",".join(genes.keys()))
    for key in count:
        print("FREQUENCY ",key," ",count[key]," ",snappedf(100.0*count[key]/total,0.001))
    print("DISTRIBUTION ",distribution)
    print("CHECK census=",total," errors=",errors)

func _inspect(sd: int, obj: Node3D, ms: float, measure: bool) -> void:
    var badges: Dictionary = obj.get_meta("astra_genes")
    var grown: Dictionary = obj.get_meta("grown")
    var share: Dictionary = obj.get_meta("rock_share")
    var mass: Dictionary = obj.get_meta("mass")
    var rolled := Q.genes(sd)
    check(sd,badges.keys()==rolled.keys() and badges.keys()==grown.keys(),"gene mismatch")
    check(sd,badges.size()<=5,"chip count")
    var plan := Q.Plan.new(sd,true,true)
    check(sd,obj.get_meta("composition")==Q.Plan.NAMES[plan.habit],"layout")
    check(sd,obj.get_meta("limonite")==plan.limonite,"limonite metadata")
    check(sd,obj.get_meta("palette")==Q.Plan.TONES[plan.tone],"colour")
    check(sd,obj.get_meta("astra_palette")==Q.Plan.LABELS[plan.tone],"colour label")
    for key in Q.Plan.TONES+["limonite","cuprite_halls","cuprite_tide","cuprite_chalcotrichite"]:
        check(sd,not badges.has(key) and not grown.has(key),"removed chip "+key)
    for key in badges:
        var label: String = rolled[key]
        if key=="irid": label += " %d%%" % roundi(obj.get_meta("irid_area")*100)
        check(sd,label==badges[key],"wrong label "+key)
    if "tufts" in badges:
        check(sd,obj.has_node("Tufts") and obj.get_meta("tuft_style")=="needles-rust","tuft geometry")
    check(sd,share==Q.rock_share(sd),"rock share")
    var n: MeshInstance3D = obj.get_node("Ironstone")
    var crystal: MeshInstance3D = obj.get_node("Cuprite")
    var mat_body: ShaderMaterial = crystal.mesh.surface_get_material(0)
    check(sd,mat_body.get_shader_parameter("variety")==plan.tone,"body colour")
    check(sd,mat_body.get_shader_parameter("limonite")==plan.limonite,"body stain")
    var effects := {"tide":"living_tide","halls":"malachite_mirage","casket":"cuprite_casket","zoned":"zoned"}
    for option: String in effects:
        check(sd,mat_body.get_shader_parameter(option)==badges.has(effects[option]),option)
    var rock_mat: ShaderMaterial = n.mesh.surface_get_material(0)
    check(sd,rock_mat.get_shader_parameter("limonite")==plan.limonite,"rock stain")
    check(sd,n.has_meta("base") and mass.rock>0 and mass.min>0 and mass.span>0,"mass")
    var surfaces: Array = obj.get_meta("life_geometry")
    var vertices := PackedVector3Array()
    var tris := 0
    var volume := 0.0
    for part in obj.get_children():
        if part is MeshInstance3D:
            # get_faces() snaps neighbouring vertices when it welds the
            # collision mesh. Use the actual, non-indexed render positions.
            var vs: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            tris+=vs.size()/3
            if part.has_meta("crystal"):
                for j in range(0,vs.size(),3): volume+=vs[j].dot(vs[j+1].cross(vs[j+2]))/6.0
    check(sd,is_equal_approx(absf(volume),float(mass.units)),"mass mismatch")
    check(sd,tris<200000,"triangle budget")
    max_tris = maxi(tris,max_tris)
    for i in surfaces.size():
        if i!=1: vertices.append_array(surfaces[i])
    var solids := TriangleMesh.new()
    solids.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*S)*vertices)
    var bed: TriangleMesh = obj.get_meta("life_top")[0]
    for key in badges:
        num_pins+=1
        var q: Array = grown[key][0]
        if q.size()!=2 or not q[0].is_finite() or not q[1].is_normalized():
            check(sd,false,"invalid pin "+key)
            continue
        var p: Vector3 = q[0]+q[1]*0.0007
        if not solids.intersect_segment(p*S,EYE*S).is_empty() or not bed.intersect_segment(p*S,EYE*S).is_empty():
            hidden[key] = hidden.get(key,0)+1
            print("OBSCURED ",sd," ",key)
    var slot: Dictionary = obj.get_meta("companion_slot")
    if slot.is_empty(): no_seat+=1
    var area: Array = obj.get_meta("life_area")
    var spots: Array = obj.get_meta("life_spots")
    check(sd,not spots.is_empty() and not area.is_empty(),"empty growth surface")
    num_sites+=area.size()
    lowest = mini(lowest,spots.size())
    for row in area:
        var p: Vector3 = row[0]*S
        var above := p+Vector3.UP*S*5
        var hit := bed.intersect_segment(above,p-Vector3.UP*S*0.003)
        check(sd,not hit.is_empty() and p.distance_to(hit.position)<0.0004*S,"root off rock")
        check(sd,row[2]>0 and solids.intersect_segment(above,p-Vector3.UP*S*4).is_empty(),"covered root")
    if not slot.is_empty():
        check(sd,slot.size>0 and slot.normal.is_normalized(),"slot")
    if measure:
        var mat: ShaderMaterial = n.mesh.surface_get_material(0)
        var axes: Basis = mat.get_shader_parameter("strata")
        var frame := axes.transposed()
        var hits := 0
        var free := 0
        for x in range(-18,19):
            for z in range(-15,16):
                var sky := frame*Vector3(x*0.113,4.0,z*0.113)*S
                var q := bed.intersect_segment(sky,sky-frame.y*8*S)
                if q.is_empty() or q.normal.dot(frame.y)<0.31: continue
                hits+=1
                if solids.intersect_segment(sky,q.position).is_empty(): free+=1
        rocks[share.kind] = rocks.get(share.kind,Vector2.ZERO)+Vector2(float(free)/maxi(1,hits),1)
    print("STONE ",sd," ",obj.get_meta("composition")," ",obj.get_meta("rock_mineral"),
        " ",share.kind," ",spots.size()," ",area.size()," ",tris," ",ms," ",mass.units)
