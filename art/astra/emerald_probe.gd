## Distinguish an overhanging crystal from real edge crossings.
extends SceneTree
const Stone := preload("res://scripts/astra/emerald.gd")
const SCALE := 256.0
const UP := Vector3.UP*10*SCALE

func _init() -> void:
    run.call_deferred()

func _faces(mesh: Mesh) -> PackedVector3Array:
    var faces := PackedVector3Array()
    for i in mesh.get_surface_count():
        var arr := mesh.surface_get_arrays(i)
        var points: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
        if arr[Mesh.ARRAY_INDEX]==null: faces.append_array(points)
        else:
            for j in arr[Mesh.ARRAY_INDEX]: faces.append(points[j])
    return faces

func run() -> void:
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    life.set("kinds",["moss","lichen","fern","flowers","fungi","flies"])
    for key in OS.get_cmdline_user_args():
        var sd := int(key)
        var specimen := Stone.build(sd)
        life.call("grow",specimen,sd)
        var solids := PackedVector3Array()
        var plants := {}
        for node in specimen.get_children():
            var target := String(node.get_meta("gene",node.name))
            var points := PackedVector3Array()
            if node is MeshInstance3D:
                points=node.transform*_faces(node.mesh)
                if node.has_meta("base"): continue
                if not node.has_meta("our_life"):
                    solids.append_array(points)
                    continue
            elif node is MultiMeshInstance3D:
                var mm: MultiMesh=node.multimesh
                var faces := _faces(mm.mesh)
                for i in mm.instance_count: points.append_array(node.transform*mm.get_instance_transform(i)*faces)
                if target=="bubbles": continue
            else: continue
            if not plants.has(target): plants[target]=PackedVector3Array()
            plants[target].append_array(points)
        var stones := TriangleMesh.new()
        stones.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*solids)
        for k in plants:
            var points: PackedVector3Array=plants[k]
            var sky := 0
            var cross := 0
            var worst := 10000.0
            for i in range(0,points.size(),3):
                var a := points[i]*SCALE
                var b := points[i+1]*SCALE
                var c := points[i+2]*SCALE
                var hit := stones.intersect_segment(a,a+UP)
                if not hit.is_empty():
                    var gap := a.distance_to(hit.position)/SCALE
                    worst=minf(worst,gap)
                    sky+=1
                if not stones.intersect_segment(a,b).is_empty() or not stones.intersect_segment(b,c).is_empty() or not stones.intersect_segment(c,a).is_empty(): cross+=1
            print("PROBE ",sd," ",k," sky=",sky," cross=",cross," gap=",worst," tris=",points.size()/3)
        specimen.free()
    quit()
