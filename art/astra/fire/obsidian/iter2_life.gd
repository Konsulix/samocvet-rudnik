## After autoloads, run --headless --path godot -s <absolute path>/iter2_life.gd
## Reconstruct the final game plant copies from the bridge's CPU buffers.
extends SceneTree

var solid := TriangleMesh.new()
var tested := 0
var collisions := 0
var copies := 0
var halos := 0
var group := ""
var precise := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*24.0),Vector3.ZERO)

func _init() -> void: run.call_deferred()

func inspect(vertices: PackedVector3Array, pose: Transform3D) -> void:
    var points := precise*pose*vertices
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        if not solid.intersect_segment(a,b).is_empty() or not solid.intersect_segment(b,c).is_empty() or not solid.intersect_segment(c,a).is_empty():
            if collisions<10: print("CROSS ",group," ",a/24.0," ",b/24.0," ",c/24.0)
            collisions+=1
        tested+=1
    copies+=1

func plants(stone: Node3D) -> void:
    for child in stone.get_children():
        if not child.has_meta("our_life"): continue
        group=String(child.get_meta("gene",""))+" / "+String(child.name)
        if child is MeshInstance3D:
            inspect(child.mesh.get_faces(),child.transform)
        if child is MultiMeshInstance3D:
            var mm: MultiMesh=child.multimesh
            if not mm.instance_count: continue
            # LifePlants.finish adds a camera-facing glow for each
            # luminous mushroom. Only the cap beneath it is a solid.
            if mm.mesh is QuadMesh and not child.has_meta("gene"):
                halos+=mm.instance_count
                continue
            var buf: PackedFloat32Array=child.get_meta("mmbuf",child.get_meta("ibuf",mm.buffer))
            var stride := buf.size()/mm.instance_count
            assert(stride>=12)
            var faces := mm.mesh.get_faces()
            for i in range(0,buf.size(),stride):
                var pose := Transform3D(
                    Vector3(buf[i],buf[i+4],buf[i+8]),Vector3(buf[i+1],buf[i+5],buf[i+9]),
                    Vector3(buf[i+2],buf[i+6],buf[i+10]),Vector3(buf[i+3],buf[i+7],buf[i+11]))
                inspect(faces,child.transform*pose)

func run() -> void:
    var gen=load("res://scripts/astra/obsidian.gd")
    var life=load("res://scripts/astra/our_life.gd")
    life.kinds=["moss","lichen","flowers","fern","fungi","flies"]
    var seeds := [3,77,101,132,126,170,443,957]
    if not OS.get_cmdline_user_args().is_empty():
        seeds.clear()
        for arg in OS.get_cmdline_user_args(): seeds.append(int(arg))
    for sd in seeds:
        var stone: Node3D=gen.build(sd)
        var parts: Array=stone.get_meta("life_geometry")
        var shapes: PackedVector3Array=parts[0].duplicate()
        for i in range(2,parts.size()): shapes.append_array(parts[i])
        solid.create_from_faces(precise*shapes)
        var count := tested
        var hits := collisions
        life.grow(stone,sd)
        plants(stone)
        print("PLANTS ",sd," faces ",tested-count," collisions ",collisions-hits)
        stone.free()
    print("PLANTS total ",copies," faces ",tested," collisions ",collisions," optical quads ",halos)
    quit(int(collisions>0 or tested==0))
