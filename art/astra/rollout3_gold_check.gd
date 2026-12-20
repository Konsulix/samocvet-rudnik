## --headless --path godot -s <absolute path> -- 1 2000 out.csv
## Check the generated model, including blockers and the triangulated cap.
extends SceneTree

const Q := preload("res://scripts/astra/gold.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const MAG := 256.0
var rows: Array[String] = []

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0])
    rows.resize(int(args[1])-first+1)
    Survey.enabled=true
    Survey.ground=true
    # One builder per dummy renderer. Separate seed ranges can run in
    # independent processes without sharing the renderer's RID tables.
    for i in rows.size(): check(i,first)
    var file := FileAccess.open(args[2],FileAccess.WRITE)
    file.store_line("seed,composition,growth,palette,count,genes,tufts,roots,detached,triangles,intersections,valid")
    var failures := 0
    for line in rows:
        file.store_line(line)
        if not line.ends_with(",true"): failures+=1
    file.close()
    print("CENSUS ",rows.size()," failures ",failures)
    quit(int(failures>0))

func audit(obj: Node3D, style: String) -> Vector4i:
    var parts: Array = obj.get_meta("life_geometry")
    var top: Array = obj.get_meta("life_top")
    var surface: TriangleMesh = top[0]
    var blockers := PackedVector3Array()
    for i in parts.size()-1:
        if i!=1: blockers.append_array(parts[i])
    var solids := TriangleMesh.new()
    solids.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*blockers)
    var vertices: PackedVector3Array = parts[-1]
    var stride := 72 if style.is_empty() else (27 if style.begins_with("needles") else 45)
    var result := Vector4i(0,0,vertices.size()/3,0)
    for i in range(0,vertices.size(),3):
        var a := vertices[i]*MAG
        var b := vertices[i+1]*MAG
        var c := vertices[i+2]*MAG
        if i%stride==0:
            # First corners of the first three quads form the basal ring.
            var foot: Vector3 = (vertices[i]+vertices[i+6]+vertices[i+12])*float(top[1])/3.0
            if style.is_empty(): foot=vertices[i+6]*float(top[1]) # quartz base centre
            result.x+=1
            if surface.intersect_segment(foot+Vector3.UP*5*float(top[1]),foot).is_empty(): result.y+=1
        if not solids.intersect_segment(a,a+Vector3.UP*10*MAG).is_empty() or not solids.intersect_segment(a,b).is_empty() or not solids.intersect_segment(b,c).is_empty() or not solids.intersect_segment(c,a).is_empty():
            result.w+=1
    return result

func check(index: int, first: int) -> void:
    var sd := index+first
    var obj := Q.build(sd)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var grown: Dictionary = obj.get_meta("grown")
    var style: String = obj.get_meta("tuft_style","")
    var valid := genes.size()<=5 and genes.size()==grown.size()
    for key in genes:
        valid = valid and grown.has(key) and grown[key].size()>0 and grown[key][0][0].is_finite()

    var picks := Q.traits(sd)
    var layout: String = obj.get_meta("composition")
    for key in ["hopper","wire","dendrite","octahedron","leaf","nugget","eye","reef","inkspots","iris_veil","dust","palette"]:
        if genes.has(key): valid=false
    valid = valid and genes.has("atypical")==(picks.growth in ["comb","silk"])
    valid = valid and (layout=="hopper")==picks.hopper and genes.has("electrum")==picks.alloy
    valid = valid and genes.has("floater")==(picks.habit==Q.Habit.PLACER)
    valid = valid and genes.has("tufts")==(not style.is_empty())
    var tests := Vector4i()
    if genes.has("tufts") or genes.has("crust"):
        tests=audit(obj,style)
        valid = valid and not genes.has("floater") and tests.x>0 and tests.y==0 and tests.w==0
        if genes.has("tufts"):
            valid = valid and genes.tufts=="Tufts" and style in ["puff-dark","puff-green","needles-dark","needles-green"]
        else:
            valid = valid and genes.crust=="Crystal crust" and not genes.has("druzy")
    rows[index]="%d,%s,%s,%d,%d,%s,%s,%d,%d,%d,%d,%s" % [sd,layout,picks.growth,picks.palette,genes.size(),"|".join(genes.keys()),style,tests.x,tests.y,tests.z,tests.w,valid]
    if not valid or sd%50==0 or genes.size()>=4: print("CHECK ",rows[index])
    obj.free()
