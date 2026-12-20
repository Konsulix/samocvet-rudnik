## --headless --path godot -s <absolute path> -- first last
extends SceneTree

const Amethyst := preload("res://scripts/astra/amethyst2.gd")

const Survey := preload("res://scripts/astra/life_survey.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const MAG := 256.0

func _init() -> void:
    run.call_deferred()

func run() -> void:
    paused = true
    Survey.enabled = true
    Survey.ground = true
    var args := OS.get_cmdline_user_args()
    var count := int(args[1])-int(args[0])+1
    for i in count:
        check(i,int(args[0]))
    quit()

func audit(obj: Node3D) -> Vector4i:
    var parts: Array = obj.get_meta("life_geometry")
    var top: Array = obj.get_meta("life_top")
    var surface: TriangleMesh = top[0]
    var blockers := PackedVector3Array()
    for i in parts.size()-1:
        if i!=1: blockers.append_array(parts[i])
    var solids := TriangleMesh.new()
    solids.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*blockers)
    var vertices: PackedVector3Array = parts[-1]
    const STRIDE := 45
    var result := Vector4i(0,0,vertices.size()/3,0)
    for i in range(0,vertices.size(),3):
        var a := vertices[i]*MAG
        var b := vertices[i+1]*MAG
        var c := vertices[i+2]*MAG
        if i%STRIDE==0:
            # First corners of the first three quads form the basal ring.
            var foot: Vector3 = (vertices[i]+vertices[i+6]+vertices[i+12])*float(top[1])/3.0
            result.x+=1
            if surface.intersect_segment(foot+Vector3.UP*5*float(top[1]),foot).is_empty(): result.y+=1
        if not solids.intersect_segment(a,a+Vector3.UP*10*MAG).is_empty() or not solids.intersect_segment(a,b).is_empty() or not solids.intersect_segment(b,c).is_empty() or not solids.intersect_segment(c,a).is_empty():
            result.w+=1
    return result

func check(index: int, first: int) -> void:
    var sd := index+first
    var obj := Amethyst.build(sd)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var mass: Dictionary = obj.get_meta("mass")
    var area: float = obj.get_meta("irid_area")
    var valid: bool = genes.size()<=5 and mass.units>0 and mass.span>0
    valid = valid and (area>0)==genes.has("irid") and area<=1.0
    for key in genes:
        var pins: Array = obj.get_meta("grown").get(key,[])
        valid = valid and pins.size()>0 and pins[0][0].is_finite()
    if genes.has("sprout"):
        valid = valid and obj.has_meta("sprout")
        var count := 0
        for bud in obj.get_children():
            if bud.has_meta("sprout"):
                count+=1
                valid = valid and bud.material_override.get_shader_parameter("grow_h")==-1000.0
        valid = valid and count>0
    if genes.has("bubbles"):
        valid = valid and obj.has_meta("life_bubbles") and obj.get_child(-1).multimesh.instance_count==40
    if genes.has("floater"):
        valid = valid and mass.rock==0 and is_equal_approx(mass.min,mass.units*Amethyst.MINERAL_K)
        valid = valid and obj.get_meta("companion_slot").is_empty()
        valid = valid and obj.get_meta("life_spots").is_empty() and obj.get_meta("life_area").is_empty()
        valid = valid and obj.get_child_count()==1 and obj.get_child(0).has_meta("crystal")
    else:
        valid = valid and mass.rock>0
    var config := Amethyst.recipe(sd)
    var variant := ""
    if "phantom" in genes:
        variant = "green" if config.zone=="" else ("snow" if config.zone=="phantom" else "chevron")
    valid = valid and not genes.has("chlorite") and (genes.has("atypical") == (config.form=="fork"))
    valid = valid and obj.get_meta("rock_share")==Amethyst.rock_share(sd)
    if area>0: valid = valid and genes.irid=="Rainbow film %d%%" % roundi(area*100.0)
    valid = valid and genes.size()==obj.get_meta("grown").size()
    valid = valid and obj.get_meta("composition")==config.form
    valid = valid and not genes.has("cathedral") and (genes.get("crescent","")=="Crescent")==(config.form=="crescent")
    valid = valid and (genes.get("ametrine","")=="Ametrine")==(config.zone=="ametrine")
    var color := ""
    var host := -1
    if genes.has("inkspots") or genes.has("iris_veil"):
        var mat: ShaderMaterial = obj.get_node("VioletQuartz").mesh.surface_get_material(0)
        host = mat.get_shader_parameter("deposit_host")
        valid = valid and host>=0 and host<mat.get_shader_parameter("total") and config.zone==""
        valid = valid and not genes.has("anomaly") and not genes.has("enhydro") and not genes.has("phantom")
        if genes.has("inkspots"):
            var tone := Dendrite.TINT.find(mat.get_shader_parameter("dendrite_tint"))
            valid = valid and tone in [Dendrite.Tone.SILVER,Dendrite.Tone.GOLD] and genes.inkspots=="Dendrite"
            valid = valid and mat.get_shader_parameter("dendrite_channel")==Vector3.RIGHT
            color = Dendrite.Tone.keys()[tone].to_lower()
        else:
            valid = valid and mat.get_shader_parameter("has_iris") and genes.iris_veil=="Iris veil"
    var style: String = obj.get_meta("tuft_style","")
    var tests := Vector4i()
    if genes.has("tufts"):
        tests = audit(obj)
        valid = valid and style in ["puff-white","puff-gold","fan-white","fan-gold"]
        valid = valid and not genes.has("floater") and genes.tufts=="Tufts" and tests.x>0 and tests.y==0 and tests.w==0
    print("WAVE ",sd,",",config.form,",",config.share.kind,",",area,",",variant,","," ".join(genes.keys()),
        ",",config.stepped,",",host,",",color,",",style,",",tests.x,",",tests.y,",",tests.z,",",tests.w,",",valid)
    obj.free()
