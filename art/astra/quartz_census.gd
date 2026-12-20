## --headless --path godot --script <absolute path> -- [number of seeds] [list through]
extends SceneTree

const Cluster := preload("res://scripts/astra/quartz_cluster.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if args.size() else 4096
    var show := int(args[1]) if args.size()>1 else 48
    var forms := {}
    var deposits := {}
    var rocks := {}
    var still := []
    for sd in range(1,total+1):
        var style := Cluster.draws(sd)
        var a: String = Cluster.HABITS[style.x]
        var b: String = Cluster.INCLUSIONS[style.y] if style.y else "water"
        var c: String = Quartz.rock_share(sd).kind
        forms[a] = forms.get(a,0)+1
        deposits[b] = deposits.get(b,0)+1
        rocks[c] = rocks.get(c,0)+1
        var companion := Cluster.Stilbite.occurs(sd,c)
        if companion: still.append(sd)
        if sd<=show:
            print("SEED ",sd," ",a," ",b," ",c," stilbite" if companion else "")
    print("CENSUS ",total," ",forms," ",deposits," ",rocks)
    print("STILBITE ",still.size()," first 24 ",still.slice(0,24))
    quit()
