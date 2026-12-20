## --headless --path godot -s <absolute path> -- first last output.csv [wave3]
extends SceneTree

const Smoky := preload("res://scripts/astra/smoky.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var wave3 := "wave3" in args
    Smoky.Survey.enabled = wave3
    Smoky.Survey.ground = wave3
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
        var row := PackedStringArray([str(sd),share.kind," ".join(genes.keys()),str(style),pocket,"%.8f"%area])
        if wave3:
            var plan := Smoky.Layout.new(sd)
            var habit: String = Smoky.Layout.HABITS[plan.habit]
            var expected: String = Smoky.Layout.HABIT_KEYS[plan.habit]
            if expected!="" and not genes.has(expected): valid=false
            if genes.has("gwindel")!=(habit=="Gwindel") or genes.has("atypical")!=(habit=="Traverse"): valid=false
            if obj.get_meta("astra_prices",{})!=({"gwindel":Smoky.GWINDEL_POINTS} if habit=="Gwindel" else {}): valid=false
            if genes.has("amazonite") or genes.has("assoc")!=obj.has_node("Amazonite"): valid=false
            if genes.has("assoc") and obj.get_meta("assoc","")!="amazonite": valid=false
            if genes.has("morion")!=plan.morion or genes.has("iris_veil")!=(plan.inside==Smoky.Layout.Inside.IRIS): valid=false
            var tree := ""
            if genes.has("inkspots"):
                for other in ["morion","phantom","anomaly","enhydro","iris_veil","rutile"]:
                    if genes.has(other): valid=false
                var tile: Vector4 = glass.get_shader_parameter("dendrite_tile")
                var tint: Vector4 = glass.get_shader_parameter("dendrite_tint")
                tree = ("wire" if tile.x>0 else "lace")+("-gold" if tint.x>0.9 else "-silver")
            var tuft: String = obj.get_meta("tuft_style","")
            if genes.has("tufts")!=obj.has_node("Tufts"): valid=false
            var fibres := 0
            if genes.has("tufts"):
                var geometry: Array = obj.get_meta("life_geometry")
                var strands: PackedVector3Array = geometry[-1]
                var ground: Array = obj.get_meta("life_top")
                var step := 45 if tuft.begins_with("fan") else 27
                if geometry.size()!=5 or strands.is_empty() or strands.size()%step: valid=false
                for i in range(0,strands.size(),step):
                    var foot := (strands[i]+strands[i+1]+strands[i+7])/3.0
                    var hit: Dictionary = ground[0].intersect_segment((foot+Vector3.UP)*ground[1],foot*ground[1])
                    if hit.is_empty(): valid=false
                    fibres+=1
            row.append_array(PackedStringArray([habit,tree,tuft,str(fibres),obj.get_meta("palette")]))
        if not valid:
            print("INVALID ",sd)
            quit(2)
            return
        output.store_csv_line(row)
        if sd%10==0 or int(args[1])<50:
            output.flush()
            print("BUILT ",sd," ",int(ms)," ",genes)
        obj.free()
    output.close()
    quit()
