## Check the returned meshes, not a second approximation to the recipe.
## --script <absolute path> -- 1-48,100,203
extends SceneTree

const Barite := preload("res://scripts/astra/barite.gd")
const FACTOR := 24.0
const STUDIO := Vector3(0,0.204,1)
const CARD := Vector3(-0.1584,0.046,1)
var directions := [STUDIO,CARD]
var integ := 100

class Part:
    var points := PackedVector3Array()
    var box: AABB
    var surface := TriangleMesh.new()

    func prepare() -> void:
        points = Transform3D.IDENTITY.scaled(Vector3.ONE*FACTOR)*points
        box = AABB(points[0],Vector3.ZERO)
        for v in points:
            box = box.expand(v)
        surface.create_from_faces(points)

    func edges_hit(other: Part) -> bool:
        for i in range(0,points.size(),3):
            var a := points[i]
            var b := points[i+1]
            var c := points[i+2]
            if not other.surface.intersect_segment(a,b).is_empty(): return true
            if not other.surface.intersect_segment(b,c).is_empty(): return true
            if not other.surface.intersect_segment(c,a).is_empty(): return true
        return false

    func meets(other: Part, test_reverse: bool) -> bool:
        if not box.intersects(other.box): return false
        if edges_hit(other): return true
        if test_reverse and other.edges_hit(self): return true
        # A completely buried crystal also has support.
        var p := points[0]
        if not other.box.has_point(p): return false
        for sign_y: float in [-1.0,1.0]:
            if other.surface.intersect_segment(p,p+Vector3.UP*sign_y*9.0*FACTOR).is_empty():
                return false
        return true


func verify(sd: int) -> Vector4i:
    var n := Barite.build(sd,{"integ":integ})
    var parts := {}
    var issues := 0
    var badges: Dictionary = n.get_meta("astra_genes")
    var grown: Dictionary = n.get_meta("grown")
    var errors := {}
    var hidden := []
    var loose := []
    if n.name!=Barite.TITLE or badges!=Barite.genes(sd) or badges.size()>5 or n.get_meta("mass").units<=0:
        issues += 1
    if n.get_meta("rock_share")!=Barite.rock_share(sd) or not n.has_meta("palette") or grown.size()!=badges.size():
        issues += 1
    for m in n.get_children():
        # Hidden buds expose a root on the actual support rock.
        if not m is MeshInstance3D or m.has_meta("sprout"): continue
        var arr: Array = m.mesh.surface_get_arrays(0)
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        for p in v:
            if not p.is_finite(): issues += 1
        if m.name=="Tablets":
            var attr: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
            for i in range(0,v.size(),3):
                var id := roundi(attr[i*4+3])
                if not parts.has(id): parts[id] = Part.new()
                for j in 3: parts[id].points.append(v[i+j])
        elif m.name=="Druzy":
            parts[-777] = Part.new()
            parts[-777].points = v
        elif m.name=="Guests":
            var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
            for i in range(0,v.size(),3):
                var id := -2-roundi(uv[i].y)
                if not parts.has(id): parts[id] = Part.new()
                for j in 3: parts[id].points.append(v[i+j])
        else:
            var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
            for i in range(0,v.size(),3):
                var ledge := roundi(uv[i].y)
                var id := -1 if ledge==0 else -1000-ledge
                if not parts.has(id): parts[id] = Part.new()
                for j in 3: parts[id].points.append(v[i+j])
    for part: Part in parts.values():
        part.prepare()
    var start := -1 if parts.has(-1) else 0
    var group := [start]
    var rest := parts.keys()
    rest.erase(start)
    var cursor := 0
    while cursor < group.size() and not rest.is_empty():
        var touch: int = group[cursor]
        cursor += 1
        for long_id: int in rest.duplicate():
            if parts[long_id].meets(parts[touch],touch!=-1 and touch> -1000):
                group.append(long_id)
                rest.erase(long_id)
    for id: int in rest:
        loose.append([id,parts[id].box.get_center()/FACTOR,parts[id].box.size/FACTOR])
    var failed := 0
    for key in badges:
        if not grown.has(key) or grown[key].is_empty():
            errors[key] = "missing"
            continue
        var visible := 0
        var found := false
        for mark in grown[key]:
            var p: Vector3 = mark[0]*FACTOR
            var normal: Vector3 = mark[1]
            if not p.is_finite() or not normal.is_normalized():
                errors[key] = "invalid"
            for part: Part in parts.values():
                if not part.surface.intersect_segment(p+normal*0.036,p-normal*0.036).is_empty():
                    found = true
                    break
            for i in directions.size():
                var direction: Vector3 = directions[i].normalized()
                if normal.dot(direction)<=0.0: continue
                var blocked := false
                for part: Part in parts.values():
                    if not part.surface.intersect_segment(p+direction*0.075,p+direction*6.0*FACTOR).is_empty():
                        blocked = true
                        break
                if not blocked: visible |= (1<<i)
        if not found: errors[key] = "off surface"
        if visible!=(1<<directions.size())-1:
            failed += 1
            hidden.append([key,visible])
    if not errors.is_empty() or not loose.is_empty() or not hidden.is_empty() or issues>0:
        print("INSPECT ",sd," ",n.get_meta("composition")," ",parts.size(),
            " errors ",issues," ",errors," hidden ",hidden," loose ",loose)
    n.free()
    return Vector4i(parts.size(),issues+errors.size(),failed,loose.size())


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()>1: integ = int(args[1])
    var sets := args[0] if not args.is_empty() else "1-48"
    var all := Vector4i.ZERO
    var count := 0
    for key in sets.split(","):
        var rg := key.split("-")
        for sd in range(int(rg[0]),int(rg[-1])+1):
            all += verify(sd)
            count += 1
    print("BAR checked ",count," · parts ",all.x," · errors ",all.y," · hidden ",all.z," · detached ",all.w)
    quit(int(all.y+all.w>0))
