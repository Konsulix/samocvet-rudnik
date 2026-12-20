## --headless --path godot -s <absolute path> -- 1 2000 out.csv species
## Check the generated model, including blockers and the triangulated cap.
extends SceneTree

var mineral: GDScript
const Survey := preload("res://scripts/astra/life_survey.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const MAG := 256.0
var rows: Array[String] = []

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    mineral = load("res://scripts/astra/%s.gd"%args[3])
    var first := int(args[0])
    rows.resize(int(args[1])-first+1)
    Survey.enabled=true
    Survey.ground=true
    # One builder per headless process. Dummy texture storage cannot
    # safely accept uploads from several builders at once.
    paused=true
    for i in rows.size():
        check(i,first)
    var file := FileAccess.open(args[2],FileAccess.WRITE)
    file.store_line("seed,genes,composition,palette,phantom_style,rock,dendrite,tufts,roots,detached,triangles,intersections,valid")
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
    var stride := 27 if style.begins_with("needles") else 45
    var result := Vector4i(0,0,vertices.size()/3,0)
    for i in range(0,vertices.size(),3):
        var a := vertices[i]*MAG
        var b := vertices[i+1]*MAG
        var c := vertices[i+2]*MAG
        if i%stride==0:
            # First corners of the first three quads form the basal ring.
            var foot: Vector3 = (vertices[i]+vertices[i+6]+vertices[i+12])*float(top[1])/3.0
            result.x+=1
            if surface.intersect_segment(foot+Vector3.UP*5*float(top[1]),foot).is_empty(): result.y+=1
        if not solids.intersect_segment(a,a+Vector3.UP*10*MAG).is_empty() or not solids.intersect_segment(a,b).is_empty() or not solids.intersect_segment(b,c).is_empty() or not solids.intersect_segment(c,a).is_empty():
            result.w+=1
    return result

func check(index: int, first: int) -> void:
    var sd := index+first
    var obj: Node3D = mineral.build(sd)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var grown: Dictionary = obj.get_meta("grown")
    var style: String = obj.get_meta("tuft_style","")
    var valid := genes.size()<=5 and genes.size()==grown.size()
    for key in genes:
        valid = valid and grown.has(key) and grown[key].size()>0 and grown[key][0][0].is_finite()
    var color := ""
    var palette: String = obj.get_meta("palette")
    var composition: String = obj.get_meta("composition")
    var phantom: int = obj.get_meta("phantom_style")
    var rock: String = obj.get_meta("rock_share").kind
    var fluorite := obj.name=="Fluorite"
    var mat: ShaderMaterial = obj.get_node("Cleavage" if fluorite else "Garnets").mesh.surface_get_material(0)
    if genes.has("inkspots"):
        var tone := Dendrite.TINT.find(mat.get_shader_parameter("dendrite_tint"))
        valid = valid and tone>=0 and genes.inkspots=="Dendrite" and not genes.has("iris_veil")
        color=Dendrite.Tone.keys()[tone].to_lower()
    for key in ["twins","octa","cascade","honey","blossom","dusk","tidal","trapezohedron",
            "crown","hessonite","spessartine","demantoid","chlorite","hematite"]:
        if genes.has(key): valid=false
    valid = valid and not palette.is_empty() and obj.has_meta("astra_palette") and genes.has("phantom")==(phantom>=0)
    valid = valid and genes.has("moon_gate")==(composition=="Moon gate")
    valid = valid and genes.has("atypical")==(composition in ["Twist","Stellate"])
    valid = valid and genes.has("floater")==(rock=="none") and not obj.has_meta("survey_growth")
    if fluorite:
        valid = valid and genes.has("hopper")==mat.get_shader_parameter("hopper")
        if genes.has("hopper") and genes.hopper!="Matryoshka": valid=false
        if palette in ["tidal","dusk"] and phantom<0: valid=false
        if genes.has("bands")!=(palette=="bands"): valid=false
    else:
        var habit: Vector4 = mat.get_shader_parameter("habit")[0]
        var lead: Vector4 = mat.get_shader_parameter("cores")[0]
        var density: Vector3 = mat.get_shader_parameter("extinction")
        var depth := (0.54+0.87*lead.w)*(0.67+0.44*habit.z+0.47*habit.y)
        var visible := Enhydro.eligible(0.0,mineral.SHARED.enhydro,habit.y,density*depth)
        for key in ["horsetail","amber","enhydro","phantom","zoned","inkspots","iris_veil"]:
            if genes.has(key) and not visible: valid=false
        var inclusion: int = mat.get_shader_parameter("inclusion")
        if genes.has("iris_veil")!=(inclusion==3) or genes.has("horsetail")!=(inclusion==1): valid=false
        if genes.has("amber")!=(inclusion==2): valid=false
        if inclusion==3 and (genes.has("phantom") or genes.has("enhydro")): valid=false
    var tests := Vector4i()
    if genes.has("tufts"):
        tests=audit(obj,style)
        valid = valid and not genes.has("floater") and genes.tufts=="Tufts" and tests.x>0 and tests.y==0 and tests.w==0
    rows[index]="%d,%s,%s,%s,%d,%s,%s,%s,%d,%d,%d,%d,%s" % [sd," ".join(genes.keys()),composition,palette,phantom,rock,color,style,tests.x,tests.y,tests.z,tests.w,valid]
    if not valid or sd%100==0: print("CHECK ",rows[index])
    obj.free()
