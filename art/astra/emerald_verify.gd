## Headless integration audit. -- first last [condition] [verbose] [gene=...] [grades|host]
## All mesh inspection here is a test of the result, outside build().
extends SceneTree

const Stone := preload("res://scripts/astra/emerald.gd")
const SCALE := 32.0
const UP := Vector3.UP*4.0*SCALE

var errors := 0
var checked := 0
var wet := 0
var sites := 0
var max_faces := Vector2i.ZERO
var max_time := Vector2.ZERO
var total := 0.0
var narrow := Vector2(1.0,0.0)
var sd := 0

func _require(test: bool,reason: String) -> void:
    if test: return
    print("FAIL ",sd," ",reason)
    errors+=1

func _faces(mesh: Mesh) -> int:
    var count := 0
    for i in mesh.get_surface_count():
        var data := mesh.surface_get_arrays(i)
        var indices = data[Mesh.ARRAY_INDEX]
        count+=indices.size() if indices!=null else data[Mesh.ARRAY_VERTEX].size()
    return count/3

func _on_rock(top: TriangleMesh,p: Vector3,n: Vector3) -> void:
    var ray := p*SCALE
    var hit := top.intersect_segment(ray+UP,ray-UP)
    _require(not hit.is_empty() and p.distance_squared_to(hit.position/SCALE)<0.00000001
            and n.is_normalized() and n.y>0.0,"root misses rock")
    sites+=1

func _slot() -> void:
    var piece := Stone.companion_piece(sd,0.154)
    var item := piece.get_child(0) as MeshInstance3D
    var positions: PackedVector3Array=item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var box := item.get_aabb()
    _require(box.position.y<0.0 and box.end.y>0.1 and box.end.y<=2.1*0.1541,"companion height")
    for p in positions:
        if not p.is_finite() or Vector2(p.x,p.z).length()>0.1541:
            _require(false,"companion width")
            break
    piece.free()

func _liquid(stone: Stone.Enhydro) -> void:
    wet+=1
    var salt := stone.salt
    var at := Vector3(salt.x,salt.y,salt.z)
    var guard := stone.channel[-1]
    _require(guard.d>0.0 and stone.corners.size()>3 and salt.w>0.0,"brine channel")
    for x: float in [-1,1]:
        for y: float in [-1,1]:
            for z: float in [-1,1]:
                var corner := at+stone.crystal*Vector3(x,y,z)*salt.w
                _require(guard.distance_to(corner)>stone.radius,"salt touches gas")
                for i in stone.channel.size()-1:
                    var wall := stone.channel[i]
                    _require(wall.distance_to(corner)<stone.radius+0.00001,"salt outside the pocket")
    for i in 48:
        var y := (i+0.5)/24.0-1.0
        var angle := 2.399963*i
        var up := Vector3(cos(angle)*sqrt(1.0-y*y),y,sin(angle)*sqrt(1.0-y*y))
        var gas := stone._ceiling(up)
        _require(gas.is_finite(),"unstable pocket")
        for wall in stone.channel: _require(wall.distance_to(gas)<0.00001,"gas crossed a wall")

func _test(integ: int,verbose: bool) -> void:
    var keys := Stone.genes(sd)
    var t0 := Time.get_ticks_usec()
    var obj := Stone.build(sd,{"integ":integ})
    var ms := (Time.get_ticks_usec()-t0)*0.001
    total+=ms
    if ms>max_time.x: max_time=Vector2(ms,sd)
    var badges: Dictionary=obj.get_meta("astra_genes")
    var grown: Dictionary=obj.get_meta("grown")
    var mass: Dictionary=obj.get_meta("mass")
    var free := keys.has("floater")
    if obj is Stone.Enhydro: _liquid(obj)
    var share := Stone.rock_share(sd)
    _require(share==obj.get_meta("rock_share") and (share.kind=="none")==free,"rock share")
    _require(badges.size()<=5 and badges.size()==keys.size() and keys.size()==grown.size(),"badge count")
    for k: String in keys:
        _require(badges.has(k) and grown.has(k) and not grown.get(k,[]).is_empty(),"missing "+k)
        if k=="irid":
            var area: float=obj.get_meta("irid_area")
            _require(area>0.0 and area<=1.0 and badges[k]=="Rainbow film %d%%"%roundi(100.0*area),"film")
        else: _require(badges.get(k,"")==keys[k],"label "+k)
        for pin: Array in grown.get(k,[]):
            _require(pin.size()==2 and pin[0].is_finite() and pin[1].is_normalized(),"invalid pin "+k)
    _require(mass.span>0.0 and mass.units>0.0 and mass.min>0.0 and
            ((mass.rock>0.0)!=free) and is_finite(mass.span+mass.units+mass.min+mass.rock),"mass")
    var tris := 0
    var bases := 0
    var coating := 0
    var crystals := 0
    for node in obj.get_children():
        if node is MeshInstance3D:
            var solid := _faces(node.mesh)
            tris+=solid
            if node.get_meta("gene","") in ["druzy","silver"]: coating+=solid
            if node.has_meta("base"): bases+=1
            if node.has_meta("crystal"): crystals+=1
        elif node is MultiMeshInstance3D:
            tris+=node.multimesh.instance_count*_faces(node.multimesh.mesh)
    if keys.has("druzy") or keys.has("silver"):
        _require(coating>0,"empty coating")
    _require(bases==int(not free) and crystals>=1,"base and crystal tags")
    _require(tris>0 and tris<200000,"triangle budget "+str(tris))
    if tris>max_faces.x: max_faces=Vector2i(tris,sd)
    var area: Array=obj.get_meta("life_area")
    var spots: Array=obj.get_meta("life_spots")
    var slot: Dictionary=obj.get_meta("companion_slot")
    if free:
        _require(area.is_empty() and spots.is_empty() and slot.is_empty(),"free standing stone")
    else:
        _require(not area.is_empty() and not spots.is_empty() and not slot.is_empty(),"room")
        var top: TriangleMesh=obj.get_meta("life_top")[0]
        if not slot.is_empty():
            _on_rock(top,slot.pos,slot.normal)
            if slot.size<narrow.x: narrow=Vector2(slot.size,sd)
        for row: Array in spots:
            _on_rock(top,row[0],row[1])
            _require(row[2]>0.0,"clearance")
    checked+=1
    if verbose or sd%100==0: print("TEST ",sd," ms ",ms," tris ",tris," area ",area.size()," sites ",spots.size()," coat ",coating)
    obj.free()
    _slot()

# Exercise the external partner contract against real, unmodified
# alexandrites. Only a detached test instance ever receives the guest.
func _host(first: int,last: int) -> void:
    var alex := load("res://scripts/astra/alexandrite.gd") as GDScript
    for i in range(first,last+1):
        sd=i
        var host: Node3D=alex.call("build",sd)
        var slot: Dictionary=host.get_meta("companion_slot",{})
        if slot.is_empty():
            _require(host.get_meta("rock_share").kind=="none","missing host slot")
            host.free()
            continue
        var rock := TriangleMesh.new()
        var glass := TriangleMesh.new()
        for node in host.get_children():
            if not node is MeshInstance3D: continue
            var surface: TriangleMesh
            if node.has_meta("base"): surface=rock
            elif node.has_meta("crystal"): surface=glass
            else: continue
            surface.create_from_faces(node.transform.scaled(Vector3.ONE*SCALE)*node.mesh.get_faces())
        var piece := Stone.companion_piece(sd,slot.size)
        piece.transform=Transform3D(Basis(Quaternion(Vector3.UP,slot.normal)),slot.pos)
        host.add_child(piece)
        var item := piece.get_child(0) as MeshInstance3D
        var frame := (piece.transform*item.transform).scaled(Vector3.ONE*SCALE)
        var verts: PackedVector3Array=frame*item.mesh.get_faces()
        var seated := false
        var hits := 0
        for j in range(0,verts.size(),3):
            for k in 3:
                var a := verts[j+k]
                var b := verts[j+(k+1)%3]
                if not seated and not rock.intersect_segment(a,b).is_empty(): seated=true
                if not glass.intersect_segment(a,b).is_empty(): hits+=1
        _require(seated,"unseated companion")
        _require(hits==0,"companion crosses chrysoberyl")
        _require(item.get_meta("gene","")=="emerald","companion label")
        checked+=1
        host.free()
    print("HOSTS ",last-first+1," SEATED_TESTS ",checked," ERRORS ",errors)
    quit(int(errors>0))

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size()>0 else 1
    var last := int(args[1]) if args.size()>1 else 48
    if args.has("host"):
        _host.call_deferred(first,last)
        return
    var only := ""
    for arg in args:
        if arg.begins_with("gene="): only=arg.trim_prefix("gene=")
    for i in range(first,last+1):
        sd=i
        if only!="" and not Stone.genes(sd).has(only): continue
        if args.has("wet") and not Stone.genes(sd).has("enhydro"): continue
        if args.has("grades"):
            for integ: int in [100,80,60,30]: _test(integ,args.has("verbose"))
        else: _test(int(args[2]) if args.size()>2 else 100,args.has("verbose"))
    print("CHECKED ",checked," MAX_TRIANGLES ",max_faces," MAX_MS ",max_time,
            " MEAN_MS ",total/maxi(checked,1)," MIN_SLOT ",narrow," SUPPORTS ",sites," WET ",wet," ERRORS ",errors)
    quit(int(errors>0))
