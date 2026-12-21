## Headless integration audit. -- first last [condition] [verbose]
## All mesh inspection here is a test of the result, outside build().
extends SceneTree

const Stone := preload("res://scripts/astra/emerald.gd")
const SCALE := 32.0
const UP := Vector3.UP*4.0*SCALE

var errors := 0
var checked := 0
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
    var crystals := 0
    for node in obj.get_children():
        if node is MeshInstance3D:
            tris+=_faces(node.mesh)
            if node.has_meta("base"): bases+=1
            if node.has_meta("crystal"): crystals+=1
        elif node is MultiMeshInstance3D:
            tris+=node.multimesh.instance_count*_faces(node.multimesh.mesh)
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
    if verbose or sd%100==0: print("TEST ",sd," ms ",ms," tris ",tris," area ",area.size()," sites ",spots.size())
    obj.free()
    _slot()

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size()>0 else 1
    var last := int(args[1]) if args.size()>1 else 48
    for i in range(first,last+1):
        sd=i
        _test(int(args[2]) if args.size()>2 else 100,args.has("verbose"))
    print("CHECKED ",checked," MAX_TRIANGLES ",max_faces," MAX_MS ",max_time,
            " MEAN_MS ",total/maxi(checked,1)," MIN_SLOT ",narrow," SUPPORTS ",sites," ERRORS ",errors)
    quit(int(errors>0))
