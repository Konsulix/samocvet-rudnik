## Headless inspection. Test the actual triangles, including inclined,
## clipped and partly hollow bodies, instead of their bounding spheres.
extends SceneTree

const Galena := preload("res://scripts/astra/galena.gd")

class Tracker extends "res://scripts/astra/galena_mesh.gd":
    var starts := PackedInt32Array()
    var names := PackedStringArray()

    func place(p: Vector3, axes: Basis, size: Vector3, number: int) -> void:
        starts.append(indices.size())
        var key := "block"+str(number) if number>=0 else "grain"+str(starts.size())
        names.append(key)
        super.place(p,axes,size,number)

class Hull:
    var tris := PackedVector3Array()
    var bvh := TriangleMesh.new()
    var bounds: AABB
    var name: String

    func _init(key: String) -> void:
        name = key

    func prepare(factor: float) -> void:
        # A sub-millimetre spark has edge determinants below Godot's
        # triangle epsilon at model scale. Also allow a second scale.
        if factor!=1.0:
            for i in tris.size(): tris[i] *= factor
        bounds = AABB(tris[0],Vector3.ZERO)
        for v in tris: bounds = bounds.expand(v)
        bvh.create_from_faces(tris)

    func contact(other: Hull) -> bool:
        if not bounds.intersects(other.bounds): return false
        if tris.size()>other.tris.size():
            return other.contact(self)
        for i in range(0,tris.size(),3):
            var a := tris[i]
            var b := tris[i+1]
            var c := tris[i+2]
            if not other.bvh.intersect_segment(a,b).is_empty(): return true
            if not other.bvh.intersect_segment(b,c).is_empty(): return true
            if not other.bvh.intersect_segment(c,a).is_empty(): return true
        for i in range(0,other.tris.size(),3):
            var a := other.tris[i]
            var b := other.tris[i+1]
            var c := other.tris[i+2]
            if not bvh.intersect_segment(a,b).is_empty(): return true
            if not bvh.intersect_segment(b,c).is_empty(): return true
            if not bvh.intersect_segment(c,a).is_empty(): return true
        # A small grain wholly inside a larger body never crosses it.
        var start := tris[0]
        if other.bounds.has_point(start):
            var count := 0
            var ray := Vector3(.465,.866,.15)
            for i in 23:
                var hit := other.bvh.intersect_ray(start,ray)
                if hit.is_empty(): break
                count += 1
                start = hit.position + ray*.0002
            if count%2==1: return true
        return false

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size()>0 else 1
    var last := int(args[1]) if args.size()>1 else 48
    var small := args.has("all")
    var errors := 0
    var seen_count := 0
    var need := ""
    var integ := 100
    for arg in args:
        if arg.begins_with("gene="): need = arg.get_slice("=",1)
        if arg.begins_with("integ="): integ = int(arg.get_slice("=",1))
    for sd in range(first,last+1):
        if not need.is_empty() and not Galena.genes(sd).has(need): continue
        var g := Galena.new()
        if args.has("seam"):
            g.roll_find(sd)
            if g.layout!=2 or g.floating or not g.broad_seam: continue
        seen_count += 1
        var metal := Tracker.new()
        g.metal = metal
        var node := g._make(sd,integ)
        if not g.hidden.is_empty(): print("HIDDEN ",sd," ",g.hidden)
        var parts: Array[Hull] = []
        if g.bed:
            var stone := Hull.new("bed")
            stone.tris = g.bed.mesh.positions
            parts.append(stone)
        metal.starts.append(metal.indices.size())
        for j in metal.names.size():
            if not small and not metal.names[j].begins_with("block"): continue
            if metal.starts[j]==metal.starts[j+1]: continue
            var part := Hull.new(metal.names[j])
            for i in range(metal.starts[j],metal.starts[j+1]):
                part.tris.append(metal.pos[metal.indices[i]])
            parts.append(part)
        if g.guest==2:
            var tooth := Hull.new("calcite")
            tooth.tris = g.company.mesh.positions
            parts.append(tooth)
        elif g.guest==1:
            var prev := -999.0
            var j := 0
            for i in range(0,g.company.mesh.positions.size(),3):
                var m := g.company.mesh
                var q := m.rotations[4*i]
                if q!=prev:
                    parts.append(Hull.new("guest"+str(j)))
                    j += 1
                    prev = q
                for l in 3: parts[-1].tris.append(m.positions[i+l])
        for h in parts: h.prepare(1.0 if args.has("original") else 48.0)
        var seen := {0:true}
        var todo := [0]
        while not todo.is_empty():
            var k: int = todo.pop_back()
            for j in range(1,parts.size()):
                if seen.has(j): continue
                if parts[j].contact(parts[k]):
                    todo.append(j)
                    seen[j] = true
        if seen.size()!=parts.size():
            var names := []
            for j in parts.size():
                if not seen.has(j):
                    names.append(parts[j].name)
                    errors += 1
                    if args.has("inspect"):
                        var loose := parts[j]
                        print("LOOSE ",sd," ",loose.name," ",loose.bounds)
                        for k in parts.size():
                            if k==j: continue
                            if loose.bounds.grow(.057).intersects(parts[k].bounds):
                                print("NEAR ",parts[k].name," ",parts[k].bounds," ",parts[k].bounds.get_center().distance_to(loose.bounds.get_center()))
            print("OFF ",sd," ",node.get_meta("composition")," ",g.guest," ",names)
        node.free()
        if sd%16==0: print("DONE ",sd)
    print("CONTACTS ",first,"-",last," tested ",seen_count," integ ",integ," unattached ",errors)
    quit(1 if errors or not seen_count else 0)
