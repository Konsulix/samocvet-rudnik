## --headless --path godot -s <absolute path> -- first last output.csv
extends SceneTree

const Smoky := preload("res://scripts/astra/smoky.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var output := FileAccess.open(args[2],FileAccess.WRITE)
    for sd in range(int(args[0]),int(args[1])+1):
        var start := Time.get_ticks_usec()
        var obj := Smoky.build(sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        var genes: Dictionary = obj.get_meta("astra_genes")
        var pins: Dictionary = obj.get_meta("grown")
        var mass: Dictionary = obj.get_meta("mass")
        var share := Smoky.rock_share(sd)
        var area: float = obj.get_meta("irid_area")
        var glass: ShaderMaterial = obj.get_node("Smoky").mesh.surface_get_material(0)
        var style := -1
        if genes.has("phantom"): style = glass.get_shader_parameter("phantom_style")
        var pocket := ""
        if obj is Smoky.Enhydro:
            pocket = ("axial" if obj.axial else "cross")+str(1+obj.satellites.size())
        var valid := genes.size()<=5 and genes.size()==pins.size() and not genes.has("chlorite")
        for key in genes:
            if key=="" or not pins.has(key) or pins[key].is_empty(): valid=false
        if share!=obj.get_meta("rock_share") or mass.units<=0: valid=false
        if share.kind=="none":
            if mass.rock!=0 or share.open!=0 or not genes.has("floater"): valid=false
            for key in ["life_spots","life_area","companion_slot"]:
                if not obj.get_meta(key).is_empty(): valid=false
        if genes.has("scepter") and genes.has("anomaly") and not glass.get_shader_parameter("stem_y")>0: valid=false
        if genes.get("irid","")!=("Rainbow film %d%%" % roundi(area*100) if area>0 else ""): valid=false
        if not valid:
            print("INVALID ",sd)
            quit(2)
            return
        output.store_csv_line(PackedStringArray([str(sd),share.kind," ".join(genes.keys()),str(style),pocket,"%.8f"%area]))
        if sd%10==0 or int(args[1])<50:
            output.flush()
            print("BUILT ",sd," ",int(ms)," ",genes)
        obj.free()
    output.close()
    quit()
