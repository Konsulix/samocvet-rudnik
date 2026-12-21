## --headless --path godot -s <absolute path> [-- list | census [species ...]]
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
        var delay := -clock.primary.age
        var shortest := INF
        var longest := 0.0
        clock._process(delay)
        for i in 100:
            shortest=minf(shortest,clock.primary.interval)
            longest=maxf(longest,clock.primary.interval)
            if shortest<4.0 or longest>9.0: return 1
            if clock.secondary.age>=0.0 and (clock.secondary.interval<5.4 or clock.secondary.interval>10.6): return 1
            clock._process(0.68/clock.primary.speed)
            var peak: Vector4 = clock.material.get_shader_parameter("solar_flare")
            clock._process(2.0)
            var quiet: Vector4 = clock.material.get_shader_parameter("solar_flare")
            if absf(peak.z-clock.primary.strength)>0.0001 or quiet.z!=0.0 or quiet.w!=0.0: return 1
            clock._process(clock.primary.interval-clock.primary.age+0.000001)
        print("FLARE ",species," ",sd," first ",delay," range ",shortest," ",longest)
        return 0
    return 1

const INTERIOR := ["anomaly","enhydro","phantom","chlorite","rutile","iris_veil","inkspots",
        "fire_plume","rose_suns","moon_tide","gilt_mica","horsetail","silk","fern","wells","ink",
        "chevron","ink_needles","zoned"]

func overlap(root_v: Node3D, species: String) -> String:
    for key in INTERIOR:
        if root_v.get_meta("astra_genes").has(key) or root_v.get_meta("grown").has(key): return key
    for node in root_v.get_children():
        if not node is Planet.Spin: continue
        var mat: ShaderMaterial = node.material
        for key in ["inclusion","core","deposit","growth_type","ghost_style","green_ghost","chlorite","zoned","dendrite_map"]:
            if mat.get_shader_parameter(key): return key
        var level = mat.get_shader_parameter("anomaly")
        if level!=null and level>=0.0: return "anomaly"
        var zone = mat.get_shader_parameter("zone")
        if species=="amethyst2" and zone not in [0,3]: return "amethyst zone"
        if species=="fluorite" and zone not in [0,2,3,5]: return "fluorite core"
        if species in ["garnet","fluorite"] and mat.get_shader_parameter("phantom_style")!=-1: return "phantom_style"
        return ""
    return "missing Spin"

func _init() -> void:
    # Allow game autoloads to initialise before a material uses them.
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var census := args.has("census")
    var errors := 0 if census else lottery()
    for species: String in SPECIES:
        if census and args.size()>1 and not args.has(species): continue
        var generator := load("res://scripts/astra/"+species+".gd") as GDScript
        if not generator or not generator.can_instantiate():
            quit(2)
            return
        var hits := []
        var sd := 0
        var names := {}
        var target := 200 if census else 40
        while hits.size()<target:
            sd += 1
            if sd>20000:
                push_error("Could not find enough planets for "+species)
                quit(2)
                return
            var draw: Dictionary = generator.genes(sd)
            if draw.is_empty(): continue
            hits.append(sd)
            if not names.has(draw.planet): names[draw.planet]=[]
            names[draw.planet].append(sd)
        print("DRAW ",species," ",JSON.stringify(names))
        if args.has("list"): continue
        var samples := [hits] if census else [hits,range(1,41)]
        for sample: Array in samples:
            var overlaps := 0
            var kept := {}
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
                if name_v!="":
                    var conflict := overlap(root_v,species)
                    if conflict!="":
                        print("CONFLICT ",species," ",seed_v," ",conflict," ",badges)
                        overlaps+=1
                    for key in badges: kept[key]=kept.get(key,0)+1
                if name_v=="Sun": errors+=check_sun(root_v,species,seed_v)
                if badges.get("planet","")!=name_v or root_v.get_meta("planet","")!=Planet.achievement_body(name_v) or (
                        name_v!="" and (badges.keys().find("planet")>=5 or pins.get("planet",[]).is_empty())):
                    print("FAIL ",species," ",seed_v," ",name_v," ",badges)
                    errors+=1
                root_v.free()
            errors+=overlaps
            print("WINDOW ",species," through ",sd," overlaps ",overlaps," kept ",JSON.stringify(kept))
            print("BUILD %s %s mean %.2f worst %.2f ms #%d" % [species,
                "positive" if sample==hits else "1-40",total/(1000.0*sample.size()),worst/1000.0,slowest])
    print("MISMATCHES ",errors)
    quit(1 if errors else 0)
