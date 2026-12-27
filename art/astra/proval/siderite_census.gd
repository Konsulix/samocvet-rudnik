## --headless --path godot -s <absolute path> -- 2000 [verify] [first=1] [growth]
## One seed-only census. With verify, compare against real meshes too.
extends SceneTree

const Siderite := preload("res://scripts/astra/siderite.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if not args.is_empty() else 2000
    var first := 1
    for value in args:
        if value.begins_with("first="): first=int(value.get_slice("=",1))
    var frequency := {}
    var errors := 0
    var built := 0
    var worst := 0
    var maximum := 0
    var stamps := 0
    for i in range(first,first+total):
        var v := Siderite.recipe(i)
        var share := Siderite.rock_share(i)
        var tick := Time.get_ticks_usec()
        var labels := Siderite.genes(i)
        stamps += Time.get_ticks_usec()-tick
        for key in labels: frequency[key]=frequency.get(key,0)+1
        var row := "FIND %d %s %s %s %s" % [i,v.shape,v.color,share.kind,",".join(labels.keys())]
        if args.has("verify") and (not args.has("growth") or v.growth!=""):
            tick = Time.get_ticks_msec()
            var node := Siderite.build(i)
            var time := Time.get_ticks_msec()-tick
            worst = maxi(worst,time)
            built+=1
            var badges: Dictionary = node.get_meta("astra_genes")
            var pins: Dictionary = node.get_meta("grown")
            var mass: Dictionary = node.get_meta("mass")
            var ok := badges==labels and pins.size()==labels.size() and labels.size()<=5
            ok = ok and share==node.get_meta("rock_share") and v.color==node.get_meta("palette")
            ok = ok and mass.min>0 and mass.span>0 and (mass.rock==0)==(share.kind=="none")
            for key in labels:
                var a: Array = pins.get(key,[])
                if a.is_empty() or a[0].size()!=2 or not a[0][0].is_finite() or not a[0][1].is_normalized():
                    print("BAD PIN ",i," ",key)
                    ok=false
            var tris := 0
            for part in node.find_children("*","MeshInstance3D",true,false):
                var mesh: Mesh = part.mesh
                for j in mesh.get_surface_count():
                    if mesh is ArrayMesh:
                        var n: int = mesh.surface_get_array_index_len(j)
                        tris+=(n if n else mesh.surface_get_array_len(j))/3
                    else:
                        tris+=mesh.get_faces().size()/3
            maximum=maxi(maximum,tris)
            if not ok or tris>=200000:
                errors+=1
                print("FAILED ",i," badges=",badges," pins=",pins," mass=",mass)
            var room: Array = node.get_meta("life_area",[])
            row += " ms=%d tris=%d seats=%d unit=%.5f" % [time,tris,room.size(),mass.units]
            node.free()
        print(row)
    print("CENSUS ",total," ",frequency)
    print("RESULT genes_us=",stamps," built=",built," worst_ms=",worst," max_tris=",maximum," errors=",errors)
    quit(1 if errors else 0)
