## Godot --headless --path godot -s <absolute path> -- census <json>
## ... -- check 1 48 [integrity]  or ... -- check 1,3,7 0 [integrity]
extends SceneTree

const Stone := preload("res://scripts/astra/malachite.gd")
var errors := 0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args[0]=="census":
        census(args[1])
    else:
        var seeds := []
        if args[1].contains(","):
            for key in args[1].split(","): seeds.append(int(key))
        else:
            seeds=range(int(args[1]),int(args[2])+1)
        for sd: int in seeds:
            check(sd,int(args[3]) if args.size()>3 else 100)
    print("MALACHITE errors ",errors)
    quit(int(errors>0))

func census(path: String) -> void:
    var rolls := []
    var counts := {}
    var duration := 0
    for sd in range(1,2001):
        var start := Time.get_ticks_usec()
        var badges := Stone.genes(sd)
        duration+=Time.get_ticks_usec()-start
        var shape: String = Stone.roll(sd).form
        var share := Stone.rock_share(sd)
        for key in [shape,share.kind]+badges.keys(): counts[key]=counts.get(key,0)+1
        rolls.append({seed=sd,form=shape,rock=share.kind,genes=badges})
    var f := FileAccess.open(path,FileAccess.WRITE)
    f.store_string(JSON.stringify(rolls))
    f.close()
    print("CENSUS 2000 seeds ",counts," genes() ",duration*0.001," ms")

func require(flag: bool, sd: int, issue: String) -> void:
    if flag: return
    print("FAIL ",sd," ",issue)
    errors+=1

func check(sd: int, integ: int) -> void:
    var t := Time.get_ticks_usec()
    var obj := Stone.build(sd,{integ=integ})
    var ms := (Time.get_ticks_usec()-t)*0.001
    var names := Stone.genes(sd)
    var marks: Dictionary = obj.get_meta("grown")
    var mass: Dictionary = obj.get_meta("mass")
    var dense: Array = obj.get_meta("life_area")
    var sites: Array = obj.get_meta("life_spots")
    var slot: Dictionary = obj.get_meta("companion_slot")
    require(names==obj.get_meta("astra_genes") and names.size()<=5,sd,"catalog")
    require(marks.keys()==names.keys(),sd,"mark keys")
    for key in marks:
        for mark in marks[key]:
            require(mark.size()==2 and mark[0].is_finite() and mark[1].is_normalized(),sd,"pin "+key)
    require(obj.get_meta("rock_share")==Stone.rock_share(sd),sd,"share")
    require(not dense.is_empty() and not sites.is_empty() and not slot.is_empty(),sd,"empty survey")
    require(mass.rock>0 and mass.min>0 and mass.units>0 and mass.span>0,sd,"mass")
    var tris := 0
    var ore := 0.0
    var rock := 0.0
    for part in obj.get_children():
        if not part is MeshInstance3D: continue
        var mesh: Mesh = part.mesh
        var vertices := mesh.get_faces()
        tris+=vertices.size()/3
        if not part.has_meta("base") and not part.has_meta("crystal"): continue
        var six := 0.0
        for i in range(0,vertices.size(),3):
            six+=vertices[i].dot(vertices[i+1].cross(vertices[i+2]))
        if part.has_meta("base"): rock+=absf(six)/6
        else: ore+=absf(six)/6
    require(absf(mass.units-ore)<0.00015 and absf(rock*1.47-mass.rock)<0.00015,sd,"volume")
    require(tris<200000,sd,"triangle budget")
    print("CHECK ",sd," ",obj.get_meta("composition")," ",ms," ms ",tris," triangles ",
        sites.size()," ",dense.size()," ",slot.get("size",0)," ",mass.units," ",names.keys())
    obj.free()
