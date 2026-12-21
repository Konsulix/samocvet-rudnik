## --headless --path godot -s <absolute path to this script> [-- list]
extends SceneTree

const SPECIES := ["quartz","smoky","amethyst2","garnet","fluorite","calcite","alexandrite"]
const Planet := preload("res://scripts/astra/common/planet.gd")

# Replay the original 41 tickets. Only old Earth seeds may change.
func lottery() -> int:
    var changed := 0
    var earth := 0
    var moon := 0
    var rng := RandomNumberGenerator.new()
    for species: String in SPECIES:
        for sd in range(1,100001):
            rng.seed = sd ^ species.hash() ^ 0x4ab17
            var old := ""
            if rng.randf()<(0.028 if species=="smoky" else 0.0245):
                old=Planet.NAMES[ceili(rng.randi_range(0,40)/5.0)]
            var new_name: String = Planet.genes(sd,species).get("planet","")
            if old=="Earth":
                earth+=1
                if new_name=="Earth & Moon": moon+=1
            if old!=Planet.achievement_body(new_name): changed+=1
    print("LOTTERY 700000 changed ",changed," moon ",moon," of ",earth)
    return changed

func check_sun(stone: Node3D, species: String, sd: int) -> int:
    for node in stone.get_children():
        if not node is Planet.Spin: continue
        var clock := node as Planet.Spin
        var delay := -clock.flare_age
        var shortest := INF
        var longest := 0.0
        clock._process(delay)
        for i in 100:
            shortest=minf(shortest,clock.interval)
            longest=maxf(longest,clock.interval)
            if shortest<4.0 or longest>9.0: return 1
            clock._process(0.68)
            var peak: Vector4 = clock.material.get_shader_parameter("solar_flare")
            clock._process(2.0)
            var quiet: Vector4 = clock.material.get_shader_parameter("solar_flare")
            if peak.z<0.999 or quiet.z!=0.0 or quiet.w!=0.0: return 1
            clock._process(clock.interval-clock.flare_age+0.000001)
        print("FLARE ",species," ",sd," first ",delay," range ",shortest," ",longest)
        return 0
    return 1

func _init() -> void:
    var errors := lottery()
    for species: String in SPECIES:
        var generator := load("res://scripts/astra/"+species+".gd") as GDScript
        var hits := []
        var sd := 0
        var names := {}
        while hits.size()<40:
            sd += 1
            if sd>10000:
                push_error("Could not find 40 planets for "+species)
                quit(2)
                return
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
                if name_v=="Sun": errors+=check_sun(root_v,species,seed_v)
                if badges.get("planet","")!=name_v or root_v.get_meta("planet","")!=Planet.achievement_body(name_v) or (
                        name_v!="" and (badges.keys().find("planet")>=5 or pins.get("planet",[]).is_empty())):
                    print("FAIL ",species," ",seed_v," ",name_v," ",badges)
                    errors+=1
                root_v.free()
            print("BUILD %s %s mean %.2f worst %.2f ms #%d" % [species,
                "positive" if sample==hits else "1-40",total/40000.0,worst/1000.0,slowest])
    print("MISMATCHES ",errors)
    quit(1 if errors else 0)
