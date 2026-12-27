## Exercise closed crystal shells without the card or a rendering device.
extends SceneTree

const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
var bad := 0

func _init() -> void:
    for step in 24:
        var kind := step%4
        var grade := (step/4)%4
        var both := step>=16
        if both:
            kind=step%2
            grade=(step-16)/2
        var condition: int = [88,70,50,49][grade]
        var open := 0
        var flipped := 0
        var total := 0
        for sd in range(1,65):
            var item := Prism.new(sd,condition)
            assert(item.grade==grade)
            var direction := Vector3(sin(sd),cos(sd),cos(sd*2.35)).normalized()
            var r := 0.3/(kind+1.0)
            item.grow(Vector3(0.12,0.3,0.06),direction,r*((5.8 if both else 2.4)+kind*3),r,sd*2.4,kind,0.0,-1.0,both)
            var g := item.glass
            var verts := g.positions
            var edges := {}
            var ids := {}
            var samples := PackedVector3Array()
            total += verts.size()
            assert(g.film.size()==verts.size() and g.optical.size()==verts.size()*4)
            assert(g.rotations.size()==g.optical.size() and g.normals.size()==verts.size())
            for i in range(0,verts.size(),3):
                var triangle := PackedInt32Array()
                for j in 3:
                    var p := Vector3(g.optical[4*(i+j)],g.optical[4*(i+j)+1],g.optical[4*(i+j)+2])
                    var point := Vector3i((p*50000).round())
                    assert(p.is_finite())
                    if not ids.has(point):
                        ids[point]=ids.size()
                        samples.append(p)
                    triangle.append(ids[point])
                for j in 3:
                    var a := triangle[j-1]
                    var b := triangle[j]
                    var pair := Vector2i(mini(a,b),maxi(a,b))
                    edges[pair] = edges.get(pair,Vector2i.ZERO)+Vector2i(1,signi(a-b))
            for pair: Vector2i in edges:
                if edges[pair]==Vector2i(2,0): continue
                if open+flipped<6:
                    print("EDGE ",sd," ",edges[pair]," ",samples[pair.x]," / ",samples[pair.y])
                if edges[pair].x!=2: open+=1
                else: flipped+=1
        print("SOLID ",kind," grade ",grade," both ",both," vertices ",total," open ",open," reversed ",flipped)
        bad += open+flipped
    quit(1 if bad else 0)
