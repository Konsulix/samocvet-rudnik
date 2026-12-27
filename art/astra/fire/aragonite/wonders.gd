## CPU checks for the three new compositions. Pass the census limit
## and optionally an additional comma-separated list of wonder seeds.
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")
const SCALE := Stone.Bed.SCALE
var failed := 0
var counts := {}
var anchors := 0
var roots := 0
var welded := 0
var smallest := 10.0
var triangles := 0
var largest := 0
var issues := {}

func _issue(what: String,sd: int,details: Variant) -> void:
    issues[what]=issues.get(what,0)+1
    if issues[what]<=3: print("MISMATCH ",sd," ",what," ",details)
    failed+=1

func _closed(points: PackedVector3Array,sd: int,label: String) -> void:
    var ids := {}
    var edges := {}
    var reversed := 0
    var open := 0
    for i in range(0,points.size(),3):
        var last: int = -1
        for k in 4:
            var p := points[i+k%3]
            if not ids.has(p): ids[p]=ids.size()
            var at: int = ids[p]
            if k:
                var pair := Vector2i(mini(last,at),maxi(last,at))
                edges[pair]=edges.get(pair,Vector2i.ZERO)+Vector2i(1,signi(at-last))
            last=at
    for e in edges.values():
        if e.x!=2: open+=1
        elif e.y!=0: reversed+=1
    if open: _issue(label+" open",sd,open)
    if reversed: _issue(label+" reversed",sd,reversed)

func _surface(points: PackedVector3Array) -> TriangleMesh:
    var mesh := TriangleMesh.new()
    mesh.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*points)
    return mesh

func _pinned(surface: TriangleMesh,pin: Array) -> bool:
    var p: Vector3 = pin[0]
    var n: Vector3 = pin[1]
    return not surface.intersect_segment((p-n*0.002)*SCALE,(p+n*0.002)*SCALE).is_empty()

func _pearl(s: Stone,sd: int) -> void:
    var q := s.molt.shape.inverse()
    var g := s.growth.glass
    var checked := {}
    for i in g.positions.size():
        # Basal centre is encoded in the local optical frame of each shaft.
        if g.optical[4*i]!=0.0 or g.optical[4*i+1]!=0.0 or g.optical[4*i+2]!=0.0: continue
        var p := g.positions[i]
        if checked.has(p): continue
        checked[p]=true
        var n := (q*p).normalized()
        var depth := s.molt._point(n).length()-p.length()
        if depth<0.003: _issue("nacre root",sd,depth)
        smallest=minf(smallest,depth)
        roots+=1

func _welds(s: Stone,sd: int,part: MeshInstance3D,arr: Array) -> void:
    var mat := part.get_active_material(0) as ShaderMaterial
    var joints: PackedVector4Array = mat.get_shader_parameter("welds")
    var colours: PackedColorArray = arr[Mesh.ARRAY_COLOR]
    var g := s.breath.spurs.glass
    var gaps := {}
    for i in colours.size():
        var index := roundi(colours[i].a*255.0)
        if index>=joints.size() or index!=roundi(g.tints[i].a*255.0):
            _issue("joint packing",sd,index)
            return
        if g.optical[4*i]!=0.0 or g.optical[4*i+1]!=0.0 or g.optical[4*i+2]!=0.0: continue
        var joint := joints[index]
        var p := Vector3(joint.x,joint.y,joint.z)
        var k := floori(index/25.0)
        if p!=s.breath.paths[k][index%25] or absf(joint.w-(index%25)/24.0)>0.00001:
            _issue("joint position",sd,index)
        gaps[index]=minf(gaps.get(index,INF),p.distance_to(g.positions[i]))
    # Even the thinnest central prism has apothem >= 0.055 at all
    # cross sections. Each welded tuft includes a root inside that radius.
    for distance in gaps.values():
        if distance>0.047: _issue("unsupported joint",sd,distance)
        welded+=1

func _test(sd: int) -> void:
    var s := Stone.new()
    var item := s._grow(sd,{})
    counts[s.form]=counts.get(s.form,0)+1
    var total := 0
    for part in item.get_children():
        var arr: Array = part.mesh.surface_get_arrays(0)
        var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        total+=int(verts.size()/3.0)
        if part.name in [&"Nacre",&"Lamellae",&"TwinDepth"]:
            _closed(verts,sd,part.name)
        if part.name==&"Spurs": _welds(s,sd,part,arr)
    largest=maxi(largest,total)
    triangles+=total
    if total>199999: _issue("triangle count",sd,total)
    var fixed := PackedVector3Array()
    var extra := PackedVector3Array()
    if s.molt:
        _pearl(s,sd)
        for i in s.growth.glass.positions.size():
            if s.growth.glass.tints[i].a>0.999: fixed.append(s.growth.glass.positions[i])
        extra=s.molt.shell.positions.slice(0,s.molt.skin_vertices)
    elif s.well:
        fixed=s.growth.glass.positions
        extra=s.well.core.positions
    else:
        fixed=s.growth.glass.positions
    var static_mesh := _surface(fixed)
    var second := _surface(extra) if not extra.is_empty() else null
    for key in s.pins:
        if key=="ar_marcasite": continue
        var pin: Array = s.pins[key][0]
        if key in ["ar_molt","ar_well"]:
            if not _pinned(second,pin): _issue("off "+key,sd,pin)
        elif not _pinned(static_mesh,pin) and not (s.well and _pinned(second,pin)):
            _issue("moving pin "+s.form,sd,[key,pin])
        anchors+=1
    item.free()

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var last := int(args[0])
    var list := range(1,last+1)
    if args.size()>1:
        for key in args[1].split(",",false):
            if int(key)>last: list.append(int(key))
    for sd in list:
        if Stone.roll(sd).form in ["well","breath","molt"]: _test(sd)
    print("CHECK ",counts," ",anchors," pins, ",welded," welds, ",roots," pearl roots, min ",smallest,", max ",largest,
        " tris, total ",triangles,", failures ",failed," ",issues)
    quit(1 if failed>0 else 0)
