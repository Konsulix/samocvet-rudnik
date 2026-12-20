## --headless --path godot -s <absolute path> -- first last
extends SceneTree

const Amethyst := preload("res://scripts/astra/amethyst2.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var count := int(args[1])-int(args[0])+1
    for i in count:
        check(i,int(args[0]))
    quit()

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
    print("WAVE ",sd,",",config.form,",",config.share.kind,",",area,",",variant,","," ".join(genes.keys()),",",valid)
    obj.free()
