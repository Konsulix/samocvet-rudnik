## --headless --path godot -s <absolute script> -- 1 8 fern|all|roll [species]
## Validation only. Inspect native CPU buffers after the worker finishes.
extends SceneTree

const SPECIES := ["quartz","amethyst2","smoky","fluorite","calcite","alexandrite","garnet","pyrite","gold"]
const MAG := 128.0
var bridge: GDScript
var totals := {}
var failures := 0

func _init() -> void:
    run.call_deferred()

func check_instance(kind: String, xf: Transform3D, faces: PackedVector3Array, solids: TriangleMesh,
        rock: TriangleMesh, span: float, tag: String) -> void:
    var s: Dictionary = totals.get(kind,{tested=0,triangles=0,cut=0,loose=0,droop=0,overhang=0})
    totals[kind]=s
    s.tested+=1
    s.triangles+=faces.size()/3
    var v := Transform3D(xf.basis*MAG,xf.origin*MAG)*faces
    var cut := false
    var fixed := kind in ["moss","lichen"]
    var lower := false
    var over := false
    var up := Vector3.UP*span*MAG*1.6
    var foot := xf.origin*MAG
    if kind=="fronds":
        fixed=not rock.intersect_segment(foot+up*0.015,foot).is_empty()
    for i in range(0,v.size(),3):
        var a := v[i]
        var b := v[i+1]
        var c := v[i+2]
        if not fixed and kind!="fronds" and not rock.intersect_segment(a+up,a).is_empty(): fixed=true
        if kind=="fronds" and not lower and a.distance_to(foot)>span*MAG*0.06 and rock.intersect_segment(a+up,a-up).is_empty():
            over=true
            if a.y<foot.y: lower=true
        # A sky ray can hit the underside of a valid overhang. Test edges
        # instead and check the buried pivot against the actual rock skin.
        if not solids.intersect_segment(a,b).is_empty() or not solids.intersect_segment(b,c).is_empty() or not solids.intersect_segment(c,a).is_empty():
            cut=true
            break
    if lower: s.droop+=1
    if over: s.overhang+=1
    if cut: s.cut+=1
    if not fixed: s.loose+=1
    if cut or not fixed:
        failures+=1
        print("FAIL ",tag," ",kind," ",xf.origin," cut=",cut," fixed=",fixed)

func inspect(stone: Node3D, sd: int, mode: String, label: String) -> void:
    var parts: Array = stone.get_meta("life_geometry",[])
    if parts.size()<2: return
    var tris := PackedVector3Array()
    for i in parts.size():
        if i!=1: tris.append_array(parts[i])
    for part in stone.get_children():
        if part.has_meta("sprout_faces"): tris.append_array(part.transform*part.get_meta("sprout_faces"))
    var solids := TriangleMesh.new()
    var rock := TriangleMesh.new()
    var large := Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)
    solids.create_from_faces(large*tris)
    rock.create_from_faces(large*parts[1])
    var span: float = stone.get_meta("mass").span
    if mode=="roll": bridge.grow_rolled(stone,sd)
    else: bridge.grow(stone,sd)
    for part in stone.get_children():
        var kind: String = part.get_meta("gene","")
        if kind not in ["fronds","flowers","mushrooms","moss","lichen"]: continue
        if part is MeshInstance3D:
            check_instance(kind,part.transform,part.mesh.get_faces(),solids,rock,span,label)
        elif part is MultiMeshInstance3D and part.multimesh.mesh is ArrayMesh:
            var mm: MultiMesh = part.multimesh
            var faces := mm.mesh.get_faces()
            var buf: PackedFloat32Array = part.get_meta("mmbuf" if kind in ["moss","fronds"] else "ibuf")
            for j in range(0,buf.size(),16):
                var xf := Transform3D(Vector3(buf[j],buf[j+4],buf[j+8]),Vector3(buf[j+1],buf[j+5],buf[j+9]),
                    Vector3(buf[j+2],buf[j+6],buf[j+10]),Vector3(buf[j+3],buf[j+7],buf[j+11]))
                check_instance(kind,part.transform*xf,faces,solids,rock,span,label)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var mode := args[2]
    bridge=load("res://scripts/astra/our_life.gd")
    bridge.forced=mode!="roll"
    bridge.kinds=bridge.ROLL.keys() if mode in ["all","roll"] else Array(mode.split(","))
    for species: String in ([args[3]] if args.size()>3 else SPECIES):
        var generator: GDScript = load("res://scripts/astra/"+species+".gd")
        for sd in range(int(args[0]),int(args[1])+1):
            var stone: Node3D = generator.build(sd)
            inspect(stone,sd,mode,species+"-"+str(sd))
            stone.free()
        print("CONTACT ",species," ",JSON.stringify(totals))
    quit(int(failures>0))
