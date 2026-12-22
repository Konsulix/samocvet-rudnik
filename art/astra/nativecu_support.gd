## Run headless like gold_support.gd. Test the actual triangles, including
## every secondary crystal and the tiny free end of each metal ribbon.
extends "gold_support.gd"

const Copper := preload("res://scripts/astra/nativecu.gd")

func inspect(i: int) -> void:
    var args := OS.get_cmdline_user_args()
    var integ := int(args[2]) if args.size()>2 else 100
    if args.size()>3:
        var pick := Copper._roll(i)
        var habit: String = "window" if pick.window else Copper.LAYOUT[pick.habit]
        if not habit in args[3].split(","): return
    var node := Copper.build(i,{integ=integ})
    var shells: Array[Shell] = []
    for mesh in node.get_children():
        if mesh.has_meta("base"): weld(mesh,shells)
    for mesh in node.get_children():
        if mesh is MeshInstance3D and not mesh.has_meta("base"): weld(mesh,shells)
    for part in shells: part.bind()
    parts+=shells.size()
    parent.resize(shells.size())
    var order: Array[int] = []
    for j in shells.size():
        parent[j]=j
        order.append(j)
    order.sort_custom(func(a:int,b:int):return shells[a].box.position.x<shells[b].box.position.x)
    for n in order.size():
        var j := order[n]
        var s := shells[j]
        for m in range(n+1,order.size()):
            var k := order[m]
            var other := shells[k]
            if other.box.position.x>s.box.end.x: break
            if not s.box.intersects(other.box): continue
            var a := leader(j)
            var b := leader(k)
            if a!=b and s.connected(other): parent[maxi(a,b)]=mini(a,b)
    var lost := 0
    var max_gap := 0.
    for j in range(1,shells.size()):
        if leader(j)==0: continue
        lost+=1
        var s := shells[j]
        var size := s.box.get_longest_axis_size()/SCALE
        if lost<=5 or size>max_gap:
            print("DETACHED ",i," ",s.id," first=",s.first," verts=",s.points.size(),
                " pos=",s.box.get_center()/SCALE," size=%.5f"%size)
        max_gap=maxf(max_gap,size)
    islands+=lost
    specimens+=1
    print("SUPPORT ",i," ",node.get_meta("composition")," parts=",shells.size()," detached=",lost)
    node.free()
