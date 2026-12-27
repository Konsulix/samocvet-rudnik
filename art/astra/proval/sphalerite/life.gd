## Same independent triangle and flight checks as the quartz bridge.
## Run on Vulkan with -- flight 1 12 plants save=astra_sphalerite_life
extends "../../life_check.gd"

const Stone := preload("res://scripts/astra/sphalerite.gd")

func make(sd: int) -> Array:
    var start := Time.get_ticks_usec()
    var obj := Stone.build(sd)
    var middle := Time.get_ticks_usec()
    var pool: Array=obj.get_meta("life_area")
    var slots: Array=obj.get_meta("life_spots")
    var width: float=obj.get_meta("mass").span
    if obj.has_node("Gangue")==pool.is_empty(): errors+=1
    var parts: Array=obj.get_meta("life_geometry",[])
    if parts.size()>1 and (not parts[1].is_empty())!=obj.has_node("Gangue"): errors+=1
    if bridge: bridge.call("grow",obj,sd)
    var end := Time.get_ticks_usec()
    print("SITES ",sd," ",slots.size()," ",pool.size()," span=",width,
            " best=",slots[0][2] if not slots.is_empty() else 0)
    return [obj,(middle-start)*.001,(end-start)*.001,(end-middle)*.001]
