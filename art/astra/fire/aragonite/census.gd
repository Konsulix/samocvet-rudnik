## Select candidates by their roll before spending a window on them.
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var end := int(args[0])
    var dest := FileAccess.open(args[1],FileAccess.WRITE)
    var counts := {}
    for sd in range(1,end+1):
        var row := Stone.roll(sd)
        var shape: String = row.form
        row.colour=Stone.IDS[row.tone].trim_prefix("ar_")
        row.seed=sd
        dest.store_line(JSON.stringify(row))
        counts[shape]=counts.get(shape,0)+1
        for key in ["rust","horizon","guest"]:
            if row.get(key,false): counts[key]=counts.get(key,0)+1
    dest.close()
    print("CENSUS ",end," ",counts)
    quit()
