## --headless --path godot -s <absolute path>/iter2_check.gd -- <out.json> [all|growth|cards] [condition]
## With no mode the same catalogue only calls the fast rolls.
extends SceneTree

var failed := 0
var counts := {}
var worst := Vector2i.ZERO
var largest := Vector2i.ZERO
var total := 0
var built := 0
var g: GDScript

func _init() -> void:
    run.call_deferred()

func check(sd: int, good: bool, why: String) -> void:
    if good: return
    print("FAILED ",sd," ",why)
    failed+=1

func exposed(r: Node3D) -> float:
    var box: AABB=r.get_node("Matrix").get_aabb()
    var top: TriangleMesh=r.get_meta("life_top")[0]
    var outlines: Array=r.get_meta("life_field").outlines
    var free := 0
    var total_hits := 0
    for z in 28:
        for x in 28:
            var p := box.position+box.size*Vector3((x+0.5)/28.0,1.1,(z+0.5)/28.0)
            if top.intersect_ray(p,Vector3.DOWN).is_empty(): continue
            total_hits+=1
            var covered := false
            for poly: PackedVector2Array in outlines:
                if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),poly):
                    covered=true
                    break
            if not covered: free+=1
    return float(free)/maxi(1,total_hits)

func inspect(sd: int, r: Node3D, row: Dictionary) -> void:
    var labels: Dictionary=r.get_meta("astra_genes")
    var pins: Dictionary=r.get_meta("grown")
    check(sd,labels==row.genes and labels.size()==pins.size(),"roll vs. badges or pins")
    for k in labels:
        var ps: Array=pins.get(k,[])
        check(sd,not ps.is_empty() and ps[0][0].is_finite() and ps[0][1].is_normalized(),"pin "+k)
    check(sd,r.get_meta("rock_share")==g.rock_share(sd) and r.has_meta("color_key"),"matrix or colour")
    var mass: Dictionary=r.get_meta("mass")
    var host: bool=row.host!="none"
    check(sd,mass.units>0 and mass.span>0 and is_equal_approx(mass.min,mass.units*g.DENSITY),"volume")
    check(sd,(mass.rock>0)==host and (not host or r.get_node("Matrix").has_meta("base")),"base")
    check(sd,r.has_node("Pitch")==labels.has("obsidian_fall"),"missing drop")
    check(sd,r.has_meta("sprout")==labels.has("sprout"),"missing pulse")
    check(sd,r.has_node("Druzy")==labels.has("druzy"),"missing coat")
    row.area=r.get_meta("life_area",[]).size()
    row.vol=mass.units
    row.tris=0
    row.form=r.get_meta("composition")
    for part in r.find_children("*","MeshInstance3D",true,false):
        if part.mesh is PlaneMesh:
            row.tris+=2
            continue
        var mesh: ArrayMesh=part.mesh
        for i in mesh.get_surface_count():
            var n := mesh.surface_get_array_index_len(i)
            if not n: n=mesh.surface_get_array_len(i)
            row.tris+=n/3
            if part.name=="Druzy": row.grains=n/72
    check(sd,row.tris<200000,"triangle budget")
    if row.tris>largest.x: largest=Vector2i(row.tris,sd)
    if row.ms>worst.x: worst=Vector2i(row.ms,sd)
    total+=row.ms
    built+=1
    if built%50==0: print("BUILT ",built," sd ",sd," max ",worst," tris ",largest," errors ",failed)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    g=load("res://scripts/astra/obsidian.gd")
    var table := {}
    var start := Time.get_ticks_usec()
    for sd in range(1,2001):
        var labels: Dictionary=g.genes(sd)
        var form: String=g.Layout.FORMS[g.Layout.choose(sd)]
        if labels.has("obsidian_fall"): form="glassfall"
        for key in labels: counts.get_or_add(key,[]).append(sd)
        table[sd]={form=form,genes=labels,host=g.rock_share(sd).kind}
    print("FAST 2000 seeds + layout + host in ",Time.get_ticks_usec()-start," us")
    for k in counts: print("GENE ",k," ",counts[k].size()," ",counts[k].slice(0,6))
    var mode: String=args[1] if args.size()>1 else ""
    var integ := int(args[2]) if args.size()>2 else 100
    for sd: int in table:
        var row: Dictionary=table[sd]
        if mode=="": break
        if mode=="growth" and not row.genes.has("sprout") and not row.genes.has("druzy"): continue
        if mode=="cards" and not row.genes.has("obsidian_fall") and sd>48: continue
        var before := Time.get_ticks_msec()
        var root3: Node3D=g.build(sd,{integ=integ})
        row.ms=Time.get_ticks_msec()-before
        inspect(sd,root3,row)
        if sd<=300 and row.host!="none": row.exposed=exposed(root3)
        root3.free()
    var file := FileAccess.open(args[0],FileAccess.WRITE)
    file.store_string(JSON.stringify(table))
    file.close()
    print("CHECKED ",built," mean %.2f ms "%(float(total)/maxi(1,built))," worst ",worst," max tris ",largest," errors ",failed)
    quit(int(failed>0))
