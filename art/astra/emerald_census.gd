## --headless --path godot -s <absolute path> -- <csv path>
extends SceneTree

const Emerald := preload("res://scripts/astra/emerald.gd")
const Recipe := Emerald.Recipe

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var out := FileAccess.open(args[0],FileAccess.WRITE)
    out.store_csv_line(PackedStringArray(["seed","share","matrix","form","genes"]))
    var counts := {}
    var first := {}
    var sizes := {}
    var cost := 0
    for sd in range(1,2001):
        var start := Time.get_ticks_usec()
        var badges := Emerald.genes(sd)
        cost+=Time.get_ticks_usec()-start
        var plan := Recipe.new(sd,Emerald.GUESTS)
        var host: String=Recipe.MATRIX[plan.matrix] if plan.share.kind!="none" else "none"
        var form: String=Recipe.LAYOUT[plan.form]
        sizes[badges.size()]=sizes.get(badges.size(),0)+1
        for key in badges.keys()+["form:"+form,"share:"+plan.share.kind,"matrix:"+host]:
            counts[key]=counts.get(key,0)+1
            if not first.has(key): first[key]=[]
            if first[key].size()<10: first[key].append(sd)
        out.store_csv_line(PackedStringArray([str(sd),plan.share.kind,host,form," ".join(badges.keys())]))
    out.close()
    for key in counts:
        print("%s %d %.2f%% "%[key,counts[key],counts[key]/20.0],first[key])
    print("CHIPS ",sizes," avg genes() ",cost/2000.0," us")
    quit()
