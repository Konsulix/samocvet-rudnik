## --headless --path godot -s <absolute path> -- path.csv [first] [last]
## Catalogue pass. Do not instance the generator, geometry or materials.
extends SceneTree

func _init() -> void:
    var s = load("res://scripts/astra/chrysocolla.gd")
    var args := OS.get_cmdline_user_args()
    var file := FileAccess.open(args[0],FileAccess.WRITE)
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 2000
    var total := {}
    var times := Time.get_ticks_usec()
    file.store_csv_line(["seed","composition","share","rock","genes","chips"])
    for sd in range(first,last+1):
        var plan: Dictionary = s.traits(sd)
        var genes: Dictionary = s.genes(sd)
        var share: Dictionary = s.rock_share(sd)
        assert(plan.chips==genes and genes.size()<=5)
        var cols := PackedStringArray([str(sd),plan.shape,share.kind,str(plan.rock),
            " ".join(genes.keys())," | ".join(genes.values())])
        file.store_csv_line(cols)
        for tag in [plan.shape,share.kind,"rock_%d"%plan.rock,"count_%d"%genes.size()]+genes.keys():
            total[tag] = total.get(tag,0)+1
    file.close()
    print("CENSUS ",first,"..",last," including CSV %.2f ms " % ((Time.get_ticks_usec()-times)*0.001),total)
    quit()
