## --headless --path godot -s <absolute path> -- first last
extends SceneTree

const Alex := preload("res://scripts/astra/alexandrite.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    for sd in range(int(args[0]),int(args[1])+1):
        check(sd)
    quit()

func check(sd: int) -> void:
    var obj := Alex.build(sd)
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
        valid = valid and mass.rock==0 and is_equal_approx(mass.min,mass.units*1.79)
        valid = valid and obj.get_meta("companion_slot").is_empty()
        valid = valid and obj.get_meta("life_spots").is_empty() and obj.get_meta("life_area").is_empty()
        valid = valid and obj.get_child_count()==1 and obj.get_child(0).has_meta("crystal")
    else:
        valid = valid and mass.rock>0
    var direction := "-"
    if obj is Alex.Enhydro: direction="axis" if obj.axial else "oblique"
    valid = valid and not genes.has("chlorite") and genes.size()==obj.get_meta("grown").size()
    if area>0: valid = valid and genes.irid=="Rainbow film %d%%"%roundi(area*100.0)
    for k: float in [1.0,0.0]:
        Alex.set_lamp(obj,k)
        valid = valid and obj.get_meta("alex_glass").get_shader_parameter("lamp")==k
        for part in obj.get_children():
            if part.has_meta("sprout"):
                valid = valid and part.material_override.get_shader_parameter("lamp")==k
    print("WAVE ",sd,",",obj.get_meta("composition"),",",obj.get_meta("phantom_style"),",",
        direction,",",area,","," ".join(genes.keys()),",",valid)
    obj.free()
