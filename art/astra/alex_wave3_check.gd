## --headless --path godot -s <absolute path> -- output.csv [first] [last]
extends SceneTree

const Alex := preload("res://scripts/astra/alexandrite.gd")

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var out := FileAccess.open(args[0],FileAccess.WRITE)
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 2000
    Alex.LifeSurvey.enabled = true
    # Keep shared maps resident during the census. Timing is measured
    # separately by the unmodified astra_time.gd.
    var maps := []
    for path in ["astra/alex_lattice.png","astra/alex_silk.png","astra/dendrite.png",
            "astra/inclusions.png","astra/garnet_growth.png","astra/life/bubbles.res",
            "textures/rock_04/rock_04_diff_1k.jpg","textures/rock_04/rock_04_nor_gl_1k.jpg",
            "textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"]:
        maps.append(load("res://assets/"+path))
    var errors := 0
    out.store_line("seed,composition,palette,genes,dendrite,tufts,roots,checks_passed")
    for sd in range(first,last+1):
        var row := check(sd)
        out.store_csv_line(PackedStringArray(row))
        if not row[-1]: errors+=1
        if sd%25==0 or sd==last:
            out.flush()
            print("Checked ",sd," failures ",errors)
    out.close()
    quit(int(errors>0))

func check(sd: int) -> Array:
    var model := Alex.new()
    var obj := model._grow(sd,100)
    var genes: Dictionary = obj.get_meta("astra_genes")
    var pins: Dictionary = obj.get_meta("grown")
    var shape: String = obj.get_meta("composition")
    var glass: ShaderMaterial = obj.get_meta("alex_glass")
    var ok: bool = genes.size()<=5 and genes.size()==pins.size() and obj.get_meta("mass").units>0
    for key in genes:
        ok = ok and pins.has(key) and not pins[key].is_empty() and pins[key][0][0].is_finite()
        ok = ok and pins[key][0][1].is_finite() and not genes[key].is_empty()
    for key in ["prism","fan","pass","vein","folio","cascade","palette","dust","color"]:
        ok = ok and not genes.has(key)
    for label: String in ["Trilling","Twin","Floater","Cross"]:
        ok = ok and (shape==label)==genes.has("atypical" if label=="Cross" else label.to_lower())
    ok = ok and obj.has_meta("astra_points")==genes.has("trilling")
    if genes.has("trilling"):
        ok = ok and model.gems.size()>=3 and obj.get_meta("astra_points")=={"trilling":2.0}
    var tree := ""
    if genes.has("inkspots"):
        ok = ok and genes.inkspots=="Dendrite" and model.core==Alex.Core.DENDRITE
        ok = ok and glass.get_shader_parameter("dendrite_channel")==Vector3.BACK
        tree = "black" if glass.get_shader_parameter("dendrite_tint").x<0.1 else "gold"
    if genes.has("crust"):
        ok = ok and model.gems.size()==1 and shape=="Prism" and model.grains.positions.is_empty()
        ok = ok and not genes.has("limonite") and obj.get_meta("life_geometry").size()==5
    var style: String = obj.get_meta("tuft_style","")
    var roots := 0
    if genes.has("tufts"):
        ok = ok and style in ["fan-white","fan-rust","needles-white","needles-rust"]
        var parts: Array = obj.get_meta("life_geometry")
        ok = ok and parts.size()==5 and obj.get_child(-1).get_meta("gene")=="tufts"
        var v: PackedVector3Array = parts[-1]
        var step := 45 if style.begins_with("fan") else 27
        # First section vertices of each triangular fibre, before any bend.
        for i in range(0,v.size(),step):
            var foot := (v[i]+v[i+1]+v[i+7])/3.0
            var rock := model.sites.pin(Vector2(foot.x,foot.z))
            ok = ok and rock.is_finite() and foot.y<rock.y
            roots+=1
        ok = ok and roots>0
    for level: float in [1.0,0.0]:
        Alex.set_lamp(obj,level)
        ok = ok and glass.get_shader_parameter("lamp")==level
        if genes.has("tufts"):
            ok = ok and obj.get_meta("alex_tufts").get_shader_parameter("lamp")==level
        if obj.has_meta("alex_grains"):
            var expected := Alex.DAY_BOUNCE.lerp(Alex.LAMP_BOUNCE,level)
            ok = ok and obj.get_meta("alex_grains").get_shader_parameter("reflected_glass")==expected
        for part in obj.get_children():
            if part.has_meta("sprout"):
                ok = ok and part.material_override.get_shader_parameter("lamp")==level
    var result := [sd,shape,obj.get_meta("palette")," ".join(genes.keys()),tree,style,roots,ok]
    obj.free()
    return result
