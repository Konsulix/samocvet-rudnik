## --headless --path godot -s <absolute path> -- path.csv [first] [last] [build]
## The optional build pass compares the catalogue with every actual card.
extends SceneTree

const RETIRED := ["chrysocolla_sky","chrysocolla_taiga","limonite",
    "chrysocolla_spindle","chrysocolla_reflux","chrysocolla_loom"]

func _init() -> void:
    var s = load("res://scripts/astra/chrysocolla.gd")
    var args := OS.get_cmdline_user_args()
    var file := FileAccess.open(args[0],FileAccess.WRITE)
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 2000
    var total := {}
    var checked := 0
    var failures := 0
    var retired := 0
    var iron := 0
    var times := Time.get_ticks_usec()
    file.store_csv_line(["seed","composition","share","rock","genes","chips","palette","iron"])
    for sd in range(first,last+1):
        var plan: Dictionary = s.traits(sd)
        var genes: Dictionary = s.genes(sd)
        var share: Dictionary = s.rock_share(sd)
        assert(plan.chips==genes and genes.size()<=5)
        var cols := PackedStringArray([str(sd),plan.shape,share.kind,str(plan.rock),
            " ".join(genes.keys())," | ".join(genes.values()),s.COLORS[plan.palette],str(plan.iron)])
        file.store_csv_line(cols)
        if args.has("build"):
            var stone := s.build(sd) as Node3D
            var built: Dictionary = stone.get_meta("astra_genes")
            var pins: Dictionary = stone.get_meta("grown")
            var host := stone.get_node("Host") as MeshInstance3D
            var mat := host.get_active_material(0) as ShaderMaterial
            var oxide: bool = mat.get_shader_parameter("limonite")
            if oxide: iron+=1
            var ok := built==genes and built.keys()==genes.keys() and pins.size()==genes.size()
            for key in genes:
                if pins.get(key,[]).is_empty(): ok = false
            for key in RETIRED:
                if key in genes or key in built or key in pins: retired+=1
            var inside := genes.has("inkspots") or genes.has("keepers_loom") or genes.has("chrysocolla_night")
            var clear: bool = stone.get_meta("palette")=="chrysocolla_silica"
            if clear!=(inside or genes.has("chrysocolla_silica")): ok = false
            if stone.get_meta("astra_palette")!=s.NAMES[plan.palette] or oxide!=plan.iron: ok = false
            if not ok:
                print("MISMATCH ",sd)
                failures+=1
            stone.free()
            checked+=1
            if checked%100==0: print("BUILT ",sd)
        for tag in [plan.shape,share.kind,"rock_%d"%plan.rock,"count_%d"%genes.size()]+genes.keys():
            total[tag] = total.get(tag,0)+1
    file.close()
    print("CENSUS ",first,"..",last," including CSV %.2f ms " % ((Time.get_ticks_usec()-times)*0.001),total)
    print("BUILDS ",checked," mismatches ",failures," retired ",retired," iron ",iron)
    quit(int(failures+retired>0))
