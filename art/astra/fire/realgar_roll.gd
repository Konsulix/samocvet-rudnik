## Seed-only inventory. Pass the count and an optional CSV destination.
extends SceneTree

const Stone := preload("res://scripts/astra/realgar.gd")
const Group := Stone.Group
# Count the rapid growth effect conservatively as a fifth impossibility.
const RARE := ["realgar_wreath","realgar_cage","stillfall","realgar_tide","sprout"]

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 2000
    var file: FileAccess
    if args.size()>1:
        file = FileAccess.open(args[1],FileAccess.WRITE)
        file.store_line("seed,form,tone,matrix,bed,genes,life")
    var failures := 0
    var stats := {}
    var forms := {}
    var sizes := {}
    var plain := 0
    var rare := 0
    var peak := 0
    var start := Time.get_ticks_usec()
    for sd in range(1,total+1):
        var g := Stone.genes(sd)
        for key in g:
            stats.get_or_add(key,[]).append(sd)
        if g.is_empty(): plain += 1
        peak = maxi(peak,g.size())
        var wonders := 0
        for key in RARE:
            if key in g: wonders += 1
        rare += wonders
        if wonders>1 or g.size()>5: failures += 1
    print("FAST %d rolls in %.2f ms" % [total,(Time.get_ticks_usec()-start)*0.001])
    for sd in range(1,total+1):
        var pick := Group.new(sd,false)
        var form: String = Group.FORM[pick.shape]
        var bed: String = pick.share.kind
        forms[form] = int(forms.get(form,0))+1
        sizes[bed] = int(sizes.get(bed,0))+1
        if file:
            var plants: Array = life.call("roll",sd)
            file.store_line("%d,%s,%s,%d,%s,%s,%s" % [sd,form,Group.TONE[pick.palette],
                    pick.matrix,bed,"+".join(pick.badges.keys()),"+".join(plants)])
    if file: file.close()
    for key in stats:
        var count: int = stats[key].size()
        print("GENE %s %d %.2f%% %s" % [key,count,100.0*count/total,str(stats[key].slice(0,6))])
    print("ROLL forms=",forms," rock=",sizes)
    print("ROLL max=",peak," failures=",failures," plain=",plain," fantasy=",rare)
    quit(1 if failures else 0)
