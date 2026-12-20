## --headless --path godot -s <absolute path> -- first last output.csv
extends SceneTree

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
var mineral: GDScript

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    mineral = load("res://scripts/astra/%s.gd"%args[3])
    var output := FileAccess.open(args[2],FileAccess.WRITE)
    for sd in range(int(args[0]),int(args[1])+1):
        var start := Time.get_ticks_usec()
        var obj: Node3D = mineral.build(sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        var genes: Dictionary = obj.get_meta("astra_genes")
        var pins: Dictionary = obj.get_meta("grown")
        var mass: Dictionary = obj.get_meta("mass")
        var share: Dictionary = mineral.rock_share(sd)
        var area: float = obj.get_meta("irid_area")
        var style: int = obj.get_meta("phantom_style")
        var layout: String = obj.get_meta("composition")
        var pocket := ""
        if obj is Enhydro:
            pocket = ("axial" if obj.axial else "cross")+str(1+obj.satellites.size())
        var valid := genes.size()<=5 and genes.size()==pins.size() and not genes.has("chlorite")
        for key in genes:
            if key=="" or not pins.has(key) or pins[key].is_empty(): valid=false
        if share!=obj.get_meta("rock_share") or mass.units<=0: valid=false
        if share.kind=="none":
            if mass.rock!=0 or share.open!=0 or not genes.has("floater"): valid=false
            for key in ["life_spots","life_area","companion_slot"]:
                if not obj.get_meta(key).is_empty(): valid=false
        if genes.get("irid","")!=("Rainbow film %d%%" % roundi(area*100) if area>0 else ""): valid=false
        if genes.has("phantom")!=(style>=0): valid=false
        if genes.has("bubbles"):
            var beads := 0
            for part in obj.get_children():
                if part is MultiMeshInstance3D: beads+=part.multimesh.instance_count
            if beads!=40: valid=false
        if not valid:
            print("INVALID ",sd)
            quit(2)
            return
        output.store_csv_line(PackedStringArray([str(sd),share.kind," ".join(genes.keys()),layout,str(style),pocket,"%.8f"%area]))
        if sd%10==0 or int(args[1])<50:
            output.flush()
            print("BUILT ",sd," ",int(ms)," ",genes)
        obj.free()
    output.close()
    quit()
