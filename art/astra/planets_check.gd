## --headless --path godot -s <absolute path to this script> [-- list]
extends SceneTree

const SPECIES := ["quartz","smoky","amethyst2","garnet","fluorite","calcite","alexandrite"]

func _init() -> void:
    var errors := 0
    for species: String in SPECIES:
        var generator := load("res://scripts/astra/"+species+".gd") as GDScript
        var hits := []
        var sd := 0
        var names := {}
        while hits.size()<40:
            sd += 1
            var draw: Dictionary = generator.genes(sd)
            if draw.is_empty(): continue
            hits.append(sd)
            if not names.has(draw.planet): names[draw.planet]=[]
            names[draw.planet].append(sd)
        print("DRAW ",species," ",JSON.stringify(names))
        if OS.get_cmdline_user_args().has("list"): continue
        for sample: Array in [hits,range(1,41)]:
            var worst := 0
            var slowest := 0
            var total := 0
            for seed_v: int in sample:
                var name_v: String = generator.genes(seed_v).get("planet","")
                var start := Time.get_ticks_usec()
                var root_v: Node3D = generator.build(seed_v)
                var elapsed := Time.get_ticks_usec()-start
                total += elapsed
                if elapsed>worst:
                    worst=elapsed
                    slowest=seed_v
                var badges: Dictionary = root_v.get_meta("astra_genes")
                var pins: Dictionary = root_v.get_meta("grown")
                if badges.get("planet","")!=name_v or root_v.get_meta("planet","")!=name_v or (
                        name_v!="" and (badges.keys().find("planet")>=5 or pins.get("planet",[]).is_empty())):
                    print("FAIL ",species," ",seed_v," ",name_v," ",badges)
                    errors+=1
                root_v.free()
            print("BUILD %s %s mean %.2f worst %.2f ms #%d" % [species,
                "positive" if sample==hits else "1-40",total/40000.0,worst/1000.0,slowest])
    print("MISMATCHES ",errors)
    quit(1 if errors else 0)
