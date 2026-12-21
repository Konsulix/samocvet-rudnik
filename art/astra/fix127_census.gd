## -- <species> <first> <last> <json output>
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var species := args[0]
    var generator = load("res://scripts/astra/"+species+".gd")
    var counts := {}
    var bodies := {}
    var seeds := {}
    var max_keys := 0
    var failures := []
    var labels := {"inkspots":"Dendrite","phantom":"Phantom","tufts":"Tufts"}
    var start := int(args[1])
    var stop := int(args[2])
    for sd in range(start,stop+1):
        var stone: Node3D = generator.build(sd)
        var genes: Dictionary = stone.get_meta("astra_genes")
        var pins: Dictionary = stone.get_meta("grown")
        max_keys = maxi(max_keys,genes.size())
        for key in genes:
            if key not in pins or pins[key].is_empty() or genes[key]!=labels.get(key,genes[key]):
                failures.append([sd,key,"pin or label"])
            counts[key] = counts.get(key,0)+1
            if key not in seeds: seeds[key]=sd
        if genes.has("irid") and not str(genes.irid).ends_with("%"): failures.append([sd,"irid"])
        if stone.has_meta("astra_palette") and stone.get_meta("astra_palette") not in genes.values():
            failures.append([sd,"palette"])
        if species=="gold":
            if genes.has("living_gold") != (stone.get_meta("composition") in ["wire","dendrite"]):
                failures.append([sd,"motion"])
            if genes.has("quartz") and stone.get_meta("quartz_zoned",false):
                counts["quartz_zoned"]=counts.get("quartz_zoned",0)+1
        if species not in ["pyrite","gold"]:
            var fast: Dictionary = generator.genes(sd)
            if fast.get("planet","")!=genes.get("planet",""): failures.append([sd,"fast"])
        if stone.has_meta("astra_palette") and stone.get_meta("astra_palette") not in genes.values().slice(0,5):
            failures.append([sd,"palette hidden"])
        if genes.has("planet"):
            if genes.keys().find("planet")>=5: failures.append([sd,"planet hidden"])
            if species in ["pyrite","gold"] or stone.get_meta("planet")!=genes.planet: failures.append([sd,"planet"])
            if not bodies.has(genes.planet): bodies[genes.planet]=[]
            bodies[genes.planet].append(sd)
        stone.free()
        if sd%100==0: print(species," ",sd)
    var data := {species=species,first=start,last=stop,counts=counts,examples=seeds,bodies=bodies,max_keys=max_keys,failures=failures}
    print(JSON.stringify(data))
    var file := FileAccess.open(args[3],FileAccess.WRITE)
    file.store_string(JSON.stringify(data))
    file.close()
    quit(0 if failures.is_empty() else 1)
