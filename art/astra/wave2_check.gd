## --headless --path godot -s <absolute path> -- first last
extends SceneTree

const Quartz := preload("res://scripts/astra/quartz.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var count := int(args[1])-int(args[0])+1
    var workers := 6
    var group := WorkerThreadPool.add_group_task(check.bind(int(args[0])),count,workers)
    while not WorkerThreadPool.is_group_task_completed(group):
        await process_frame
    WorkerThreadPool.wait_for_group_task_completion(group)
    quit()

func check(index: int, first: int) -> void:
    var sd := index+first
    if OS.get_cmdline_user_args().has("beads"):
        var pick := RandomNumberGenerator.new()
        pick.seed=sd ^ 0x29da781
        var draw := pick.randf()
        if draw<0.13 or draw>=0.21: return
    var obj := Quartz.build(sd)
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
        valid = valid and mass.rock==0 and is_equal_approx(mass.min,mass.units*2.65)
        valid = valid and obj.get_meta("companion_slot").is_empty()
        valid = valid and obj.get_meta("life_spots").is_empty() and obj.get_meta("life_area").is_empty()
        valid = valid and obj.get_child_count()==1 and obj.get_child(0).has_meta("crystal")
    else:
        valid = valid and mass.rock>0
    print("WAVE ",sd,",",area,","," ".join(genes.keys()),",",valid)
    obj.free()
