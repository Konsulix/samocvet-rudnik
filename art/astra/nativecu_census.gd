## --headless --path godot -s <absolute path> -- [csv path] [count]
extends SceneTree

const Copper := preload("res://scripts/astra/nativecu.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var count := int(args[1]) if args.size()>1 else 2000
    var file: FileAccess
    if not args.is_empty():
        file=FileAccess.open(args[0],FileAccess.WRITE)
        file.store_line("seed,form,rock,bed,pct,genes")
    var tally := {}
    var chips := {}
    var start := Time.get_ticks_usec()
    for sd in range(1,count+1):
        var badges := Copper.genes(sd)
        var pick := Copper._roll(sd)
        var kind: String = Copper.rock_share(sd).kind
        var form: String = "window" if pick.window else Copper.LAYOUT[pick.habit]
        assert(badges.size()<=5)
        for key in badges.keys()+["form/"+form,"rock/"+kind,"chips/"+str(badges.size())]:
            if not tally.has(key): tally[key]=[]
            tally[key].append(sd)
            if badges.has(key): chips[key]=badges[key]
        if file:
            var palette: String = "-" if kind=="none" else str(pick.palette)
            file.store_csv_line(PackedStringArray([str(sd),form,kind,palette,str(roundi(pick.film*100.0))," ".join(badges.keys())]))
    var elapsed := (Time.get_ticks_usec()-start)*0.001
    for key in tally:
        var seeds: Array = tally[key]
        print("%-24s %5d %5.2f%% %s" % [key,seeds.size(),100.0*seeds.size()/count,seeds.slice(0,9)])
    print("CENSUS ",count," rows in ",elapsed," ms")
    if file: file.close()
    quit()
