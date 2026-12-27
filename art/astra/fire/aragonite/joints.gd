extends SceneTree

const Host := preload("res://scripts/astra/aragonite_bed.gd")

func _init() -> void:
    var holes := 0
    var reversed := 0
    var total := 0
    var missing := 0
    for sd in range(1,49):
        var bed := Host.new(sd,Basis(Vector3.RIGHT,0.12),Vector3(1.0,0.65,0.73))
        var verts := bed.mesh.positions
        var ids := {}
        var edges := {}
        var coords := PackedInt32Array()
        for v in verts:
            if not ids.has(v): ids[v]=ids.size()
            coords.append(ids[v])
        var open := 0
        var turned := 0
        for k in range(0,verts.size(),3):
            for i in 3:
                var a := coords[k+i]
                var b := coords[k+(i+1)%3]
                var pair := Vector2i(mini(a,b),maxi(a,b))
                edges[pair] = edges.get(pair,Vector2i.ZERO)+Vector2i(1,signi(a-b))
        for pair: Vector2i in edges:
            if edges[pair].x!=2: open+=1
            elif edges[pair].y!=0: turned+=1
        holes+=open
        reversed+=turned
        total+=verts.size()
        if not bed.sample(0,0).is_finite(): missing+=1
        if sd<=6 or open>0: print("BED ",sd," vertices ",verts.size()," open ",open," reversed ",turned)
    print("BEDS vertices ",total," missing centre ",missing," open ",holes," reversed ",reversed)
    quit(1 if holes+reversed+missing>0 else 0)
