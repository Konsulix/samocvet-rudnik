## --headless --path godot --script <absolute path> -- 1 48 pins all bottom
## With no flags, check only hulls and contact. "pins" builds the card,
## "all" checks every mesh, "bottom" reports possible breakthroughs.
## "tips" also sweeps the almost untruncated summit seen on seed 1731.
extends SceneTree

const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Calcite := preload("res://scripts/astra/calcite.gd")
const Batch := preload("res://scripts/astra/batch.gd")
var failures := 0
var seed_id := 0
var stones := 0
var crystals := 0
var pins := 0
var young := 0
var guests := 0
var hollows := 0
var wall_pins := 0
var worst := 0.0
var slowest := 0
var peak_triangles := 0
var heaviest := 0
var flags := {}

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        print("CALCITE FAIL ",seed_id," ",message)
        failures += 1

func touches(g: Habit, p: PackedVector3Array) -> bool:
    var limit := g.footprint*g.footprint
    for v in p:
        if v.distance_squared_to(g.center)<limit and g.contains(v,-0.009):
            return true
    return false

func underside(seam: Seam) -> void:
    var bed := seam.bed
    var normal := Vector3(-bed.slope,1.0,bed.pitch)
    var bottom := PackedVector3Array()
    for k in bed.points.size():
        var p := bed.points[k]
        if bed.normals[k].y< -0.29 and p.dot(normal)< -bed.thickness*0.57:
            bottom.append(p)
    for i in seam.gems.size():
        var g := seam.gems[i]
        if normal.dot(g.center)-g.footprint*normal.length()> -bed.thickness*0.57:
            continue
        var count := 0
        var deepest := 0.0
        for p in bottom:
            if p.distance_squared_to(g.center)<g.footprint*g.footprint and g.contains(p,-0.01):
                count += 1
                deepest = minf(deepest,p.dot(normal)/bed.thickness)
        if count>0:
            print("ROOT %d %s %d count %d depth %.3f" % [seed_id,Seam.Group.keys()[seam.group],i,count,deepest])

func sealed(gem: Habit, index: int) -> void:
    var edges: Array[Vector3] = []
    for poly in gem.faces:
        for i in poly.size():
            var a := poly[i-1]
            var b := poly[i]
            check(a!=b,"collapsed edge")
            var found := false
            for j in range(0,edges.size(),2):
                if edges[j]==b and edges[j+1]==a:
                    edges.remove_at(j+1)
                    edges.remove_at(j)
                    found = true
                    break
            if not found:
                edges.append(a)
                edges.append(b)
    if not edges.is_empty():
        check(false,"unpaired crystal edges %d %s" % [index,str(edges)])

func mesh_check(batch: Batch,label := "glass") -> void:
    var edges := {}
    var ids := {}
    var coords := PackedVector3Array()
    var bad := 0
    var flat := 0
    for k in range(0,batch.positions.size(),3):
        var left := batch.positions[k+2]-batch.positions[k]
        var right := batch.positions[k+1]-batch.positions[k]
        var n := left.cross(right)
        if not n.is_finite() or n.length_squared()==0.0 or not batch.normals[k].is_normalized():
            flat += 1
        for j in 3:
            var a := batch.positions[k+j]
            var b := batch.positions[k+(j+1)%3]
            if not ids.has(a):
                ids[a] = coords.size()
                coords.append(a)
            if not ids.has(b):
                ids[b] = coords.size()
                coords.append(b)
            var e := Vector2i(ids[a],ids[b])
            if edges.has(e) or a==b:
                bad += 1
            edges[e] = true
    var longest := 0.0
    for e: Vector2i in edges:
        if not edges.has(Vector2i(e.y,e.x)):
            bad += 1
            longest = maxf(longest,coords[e.x].distance_to(coords[e.y]))
    check(bad==0,"%s bad rendered edges %d longest %.7f" % [label,bad,longest])
    check(flat==0,"%s collapsed triangles or invalid normals %d" % [label,flat])

func terminations() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1731
    var grit := FastNoiseLite.new()
    grit.seed = 1731
    var cases := 0
    for angle: float in [0.207,0.28697,0.404]:
        for height: float in [1.86,2.35,3.15,3.88]:
            for step in 101:
                seed_id = 1731
                var span := 1.0-pow(10.0,-step*0.055-2.0)
                var origin := Vector3(0.55,0.09,-0.28)
                var basis := Basis(Vector3(0.29,1,0.18).normalized(),0.53)
                var tip := Habit.new(origin,basis,0.136,Habit.Form.TOOTH,height,angle,span,0.0,0.47)
                tip.finish(rng,Plane(),Plane(Vector3.DOWN,4.0))
                sealed(tip,0)
                var mesh := Batch.new()
                tip.emit(mesh,0,grit)
                mesh_check(mesh,"termination")
                cases += 1
    print("CALCITE %d near-tip cases, %d failures." % [cases,failures])

func contacts(seam: Seam) -> void:
    var attached: Array[int] = []
    var pending: Array[int] = []
    var samples: Array[PackedVector3Array] = []
    for i in seam.gems.size():
        var gem := seam.gems[i]
        sealed(gem,i)
        var points := PackedVector3Array([gem.center])
        var faces := 0
        for j in gem.faces.size():
            var poly := gem.faces[j]
            if poly.size()<3:
                continue
            faces += 1
            var mid := Vector3.ZERO
            for k in poly.size():
                var p := poly[k]
                mid += p
                check(absf(gem.planes[j].distance_to(p))<0.0001,"off-plane vertex")
                check(gem.contains(gem.to_root(p),0.0001),"vertex outside hull")
                points.append(gem.to_root(p))
                points.append(gem.to_root(p.lerp(poly[k-1],0.5)))
            points.append(gem.to_root(mid/poly.size()))
        check(faces>=4 and gem.frame.determinant()>0.999,"invalid hull %d" % i)
        samples.append(points)
        if touches(gem,seam.bed.points):
            attached.append(i)
        else:
            pending.append(i)
    for i in attached:
        for j in pending.duplicate():
            if touches(seam.gems[i],samples[j]) or touches(seam.gems[j],samples[i]):
                attached.append(j)
                pending.erase(j)
    check(pending.is_empty(),"floating %s" % str(pending))

func topology(seam: Seam) -> void:
    var edges := {}
    var indices := seam.bed.indices
    var bad := 0
    for normal in seam.bed.normals:
        if not normal.is_normalized():
            bad += 1
    for k in range(0,indices.size(),3):
        for j in 3:
            var e := Vector2i(indices[k+j],indices[k+(j+1)%3])
            if edges.has(e):
                bad += 1
            edges[e] = true
    for e: Vector2i in edges:
        if not edges.has(Vector2i(e.y,e.x)):
            bad += 1
    check(bad==0,"open or duplicate rock edges %d" % bad)

func triangle_hit(batch: Batch, p: Vector3,n: Vector3) -> bool:
    var vs := batch.positions
    for i in range(0,vs.size(),3):
        if n.dot(batch.normals[i])<0.999:
            continue
        var b := (vs[i+1]+vs[i+2])*0.5
        if Geometry3D.get_closest_point_to_segment(p,vs[i],b).distance_squared_to(p)<1e-10:
            return true
    return false

func inspect(sd: int) -> Seam:
    var sample := Calcite.new()
    var start := Time.get_ticks_usec()
    var root := sample._make(sd)
    var ms := (Time.get_ticks_usec()-start)*0.001
    if ms>worst:
        worst = ms
        slowest = sd
    check(ms<1000.0,"build time %.2f" % ms)
    var seam := sample.seam
    var labels := sample.labels
    var vertices := seam.bed.indices.size()+labels.glass.positions.size()+sample.growth.young.positions.size()
    var spar := root.get_node("Spar") as MeshInstance3D
    var shader := spar.mesh.surface_get_material(0) as ShaderMaterial
    var profile := shader.get_shader_parameter("bed_profile") as Texture2D
    check(profile!=null and profile.get_size()==Vector2(128,128),"bed profile")
    if sample.guest:
        vertices += sample.guest.ore.positions.size()
        var bands := shader.get_shader_parameter("ore_bands") as Texture2D
        check(bands!=null and bands.get_size()==Vector2(384,288),"ore bands")
    var triangles := roundi(vertices/3.0)
    check(triangles<200000,"triangle budget")
    if triangles>peak_triangles:
        peak_triangles = triangles
        heaviest = sd
    mesh_check(labels.glass)
    if OS.get_cmdline_user_args().has("all"):
        mesh_check(sample.growth.young,"young")
        if sample.guest:
            mesh_check(sample.guest.ore,"companion")
    var traits: Dictionary = root.get_meta("astra_genes")
    var points: Dictionary = root.get_meta("grown")
    var expected := int(seam.group!=Seam.Group.CREST)+int(seam.deposit!=Seam.Deposit.NONE)+int(sample.guest!=null)
    check(labels.missed==0,"blocked pin %s" % str(traits))
    check(traits.size()==expected and traits.size()==points.size(),"missing traits")
    if seam.group==Seam.Group.VUG:
        hollows += 1
    for key in traits:
        pins += 1
        flags[key] = true
        var point: Vector3 = points[key][0][0]
        var n: Vector3 = points[key][0][1]
        check(n.is_normalized() and n.dot(labels.EYE)>0.0,"pin normal "+key)
        if key=="atypical" and labels.wall_triangle>=0:
            var bed := seam.bed
            var k := labels.wall_triangle
            var a := bed.points[bed.indices[k]]
            var b := bed.points[bed.indices[k+1]]
            var c := bed.points[bed.indices[k+2]]
            check(point==(a+b+c)/3.0 and n.dot((c-a).cross(b-a).normalized())>0.999,"wall pin")
            wall_pins += 1
        else:
            var host := sample.guest.ore if key in ["azurite","copper_lace"] else labels.glass
            check(triangle_hit(host,point,n),"surface pin "+key)
    if seam.deposit==Seam.Deposit.OXIDE:
        var g := seam.gems[0]
        check(g.contains(g.to_root(labels.focus),-0.00001),"deposit outside lead")
    if sample.guest:
        guests += 1
        for foot in sample.guest.feet:
            check(seam.bed.points.has(foot),"detached companion")
    young += sample.growth.planted.size()
    check(sample.growth.young.positions.size()==sample.growth.planted.size()*36,"incomplete young growth")
    check(not sample.growth.quarry.is_empty(),"no exposed bed")
    root.free()
    return seam

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var begin := int(args[0])
    var end := int(args[1])
    if args.has("tips"):
        terminations()
    for sd in range(begin,end+1):
        seed_id = sd
        var start := Time.get_ticks_usec()
        var seam := inspect(sd) if args.has("pins") else Seam.new(sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        stones += 1
        crystals += seam.gems.size()
        print("CALCITE %d | %s | %s | %s | %s | rock %d | %.2f wear | %d gems | %.2f ms" % [
            sd,Seam.Group.keys()[seam.group],Seam.Body.keys()[seam.body],
            Seam.Deposit.keys()[seam.deposit],Seam.Companion.keys()[seam.companion],
            seam.bed.rock_type,seam.wear,seam.gems.size(),ms])
        check(seam.gems.size()<=Seam.MAX_GEMS,"uniform capacity")
        if args.has("bottom"):
            underside(seam)
        if not args.has("list"):
            contacts(seam)
            if args.has("mesh") and not args.has("pins"):
                var grit := FastNoiseLite.new()
                grit.seed = sd ^ 0x7d21295
                grit.frequency = 3.2
                grit.fractal_octaves = 2
                var glass := Batch.new()
                for i in seam.gems.size():
                    seam.gems[i].emit(glass,i,grit)
                mesh_check(glass)
            if sd==begin or sd==end or args.has("all"):
                topology(seam)
    if args.has("pins"):
        print("CALCITE wall pins %d of %d hollows" % [wall_pins,hollows])
        print("CALCITE %d pins, %d types, %d companions, %d young, max %.1f ms" % [pins,flags.size(),guests,young,worst])
        print("CALCITE slowest seed %d, peak %d triangles at seed %d" % [slowest,peak_triangles,heaviest])
    print("CALCITE %d stones, %d crystals, %d failures." % [stones,crystals,failures])
    quit(1 if failures>0 else 0)
