## Godot --headless --path godot --script <absolute path> -- cuts | rock | list 4096 | open 96 | check 96 | joints 96
extends SceneTree

const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Layout := preload("res://scripts/astra/smoky_layout.gd")
const Matrix := preload("res://scripts/astra/smoky_matrix.gd")
const Smoky := preload("res://scripts/astra/smoky.gd")
const GRID := 128
const SAMPLES := 35.0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.has("cuts"):
        quit(test_cuts())
        return
    if args.has("list"):
        quit(census(int(args[1]) if args.size()>1 else 48))
        return
    if args.has("rock"):
        quit(rocks())
        return
    if args.has("open"):
        quit(coverage(int(args[1]) if args.size()>1 else 48))
        return
    if args.has("joints"):
        quit(joints(int(args[1]) if args.size()>1 else 48))
        return
    if args.has("check"):
        var sample := args[1] if args.size()>1 else "48"
        var seeds := PackedInt32Array()
        if sample.contains(","):
            for part in sample.split(","): seeds.append(int(part))
        else:
            seeds = PackedInt32Array(range(1,int(sample)+1))
        quit(validate(seeds))
        return
    quit(1)

func validate(seeds: PackedInt32Array) -> int:
    var failures := 0
    var hidden := 0
    var pins := 0
    var matches := 0
    var outside := 0
    var subjects := {}
    var biggest := 0.0
    var bottom := 0.0
    var worst_area := 0.0
    var direction := Vector3(0,0.17,1).normalized()
    for seed_v in seeds:
        var root_3d := Smoky.build(seed_v)
        var plan := Layout.new(seed_v)
        var genes: Dictionary = root_3d.get_meta("astra_genes")
        var sites: Dictionary = root_3d.get_meta("grown")
        if root_3d.get_meta("rock_share")!=Smoky.rock_share(seed_v): failures += 1
        if genes.size()!=sites.size() or genes.size()>5: failures += 1
        var chunks: Array[PackedVector3Array] = []
        var signatures := []
        for item in root_3d.get_children():
            if not item is MeshInstance3D: continue
            var data: Array = item.mesh.surface_get_arrays(0)
            var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
            var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
            if vertices.size()!=normals.size() or vertices.is_empty(): failures += 1
            var total_area := Vector3.ZERO
            var crystal := item.has_meta("crystal")
            var growth := crystal or item.has_meta("gene")
            var under := Vector3(plan.slope.x,-1,plan.slope.y)
            for i in range(0,vertices.size(),3):
                if not vertices[i].is_finite() or not normals[i].is_normalized(): failures += 1
                if growth:
                    total_area += (vertices[i+2]-vertices[i]).cross(vertices[i+1]-vertices[i])
                if crystal:
                    bottom = maxf(bottom,maxf(under.dot(vertices[i]),maxf(under.dot(vertices[i+1]),
                            under.dot(vertices[i+2])))-plan.burial)
            worst_area = maxf(worst_area,total_area.length())
            if total_area.length()>0.0001:
                print("CHECK open mesh ",seed_v," ",item.name," ",total_area)
                failures += 1
            if seed_v<=8: signatures.append(hash(data))
            chunks.append(vertices)
        if seed_v<=8:
            var repeat := Smoky.build(seed_v)
            var check := []
            for item in repeat.get_children():
                if item is MeshInstance3D: check.append(hash(item.mesh.surface_get_arrays(0)))
            if signatures==check and sites==repeat.get_meta("grown") and genes==repeat.get_meta("astra_genes"):
                matches += 1
            else: failures += 1
            repeat.free()
        for key in genes:
            var pp: Array = sites[key][0]
            var position: Vector3 = pp[0]
            var normal: Vector3 = pp[1]
            pins += 1
            subjects[key] = subjects.get(key,0)+1
            if not normal.is_normalized() or not position.is_finite(): failures += 1
            var gap := INF
            var depth := -INF
            var blocker := -1
            var facing := 0.0
            var start := position+direction*5.0
            for k in chunks.size():
                var vertices := chunks[k]
                for i in range(0,vertices.size(),3):
                    var a := vertices[i]
                    var b := vertices[i+1]
                    var c := vertices[i+2]
                    if position.x<minf(a.x,minf(b.x,c.x)) or position.x>maxf(a.x,maxf(b.x,c.x)): continue
                    var hit: Variant = Geometry3D.ray_intersects_triangle(start*64.0,-direction,a*64.0,b*64.0,c*64.0)
                    if hit==null: continue
                    var dist := direction.dot(Vector3(hit)/64.0-position)
                    gap = minf(gap,absf(dist))
                    if dist>depth:
                        depth = dist
                        blocker = k
                        facing = (c-a).cross(b-a).normalized().dot(direction)
            biggest = maxf(biggest,gap)
            if gap>0.012:
                outside += 1
                print("PIN GAP ",seed_v," ",key," ",gap)
            if depth>0.022:
                hidden += 1
                print("PIN BLOCKED ",seed_v," ",key," ",depth," by ",root_3d.get_child(blocker).name," at ",position," dot ",facing)
        root_3d.free()
    print("CHECK ",seeds.size()," seeds, ",matches," exact repeats, ",pins," pins, ",outside," off surface, ",
            hidden," obscured, ",failures," contract errors, max gap ",biggest)
    print("CHECK ",subjects)
    print("CHECK worst area ",worst_area,", max buried bevel beyond cut ",bottom)
    if bottom>0.006: failures += 1
    return int(failures+outside+hidden>0)

# Orthographic depth in root coordinates, on the CPU. Measure only the top
# plateau, not the overhanging sides or the area outside a concave outline.
func raster(mesh: ArrayMesh, depth: PackedFloat32Array, rock: bool) -> void:
    var data := mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    for i in range(0,vertices.size(),3):
        if rock and coords[i].x>0.106: continue
        var a := vertices[i]
        var b := vertices[i+1]
        var c := vertices[i+2]
        var p := Vector2(a.x,a.z)*SAMPLES+Vector2.ONE*GRID*0.5
        var u := Vector2(b.x-a.x,b.z-a.z)*SAMPLES
        var v := Vector2(c.x-a.x,c.z-a.z)*SAMPLES
        var det := u.cross(v)
        if det<0.00001: continue
        var l := maxi(0,ceili(p.x+minf(0,minf(u.x,v.x))))
        var r := mini(GRID-1,floori(p.x+maxf(0,maxf(u.x,v.x))))
        var bottom := maxi(0,ceili(p.y+minf(0,minf(u.y,v.y))))
        var top := mini(GRID-1,floori(p.y+maxf(0,maxf(u.y,v.y))))
        for y in range(bottom,top+1):
            for x in range(l,r+1):
                var test := Vector2(x,y)-p
                var s := test.cross(v)/det
                var t := u.cross(test)/det
                if s<0 or t<0 or s+t>1.0: continue
                var id := y*GRID+x
                depth[id] = maxf(depth[id],a.y+(b.y-a.y)*s+(c.y-a.y)*t)

func encloses(cut: Cut,p: Vector3) -> bool:
    var pos := cut.frame.transposed()*(p-cut.origin)/cut.radius
    if absf(pos.x)>1.3 or absf(pos.z)>1.3 or pos.y<0.0 or pos.y>cut.height: return false
    for plane in cut.planes:
        if plane.distance_to(pos)>0.0: return false
    return true

# Look for a witness point inside each prism at the exposed surface of the
# actual stone. Double terminations are supported by another crystal instead.
func planted(cut: Cut,ledge: PackedFloat32Array) -> bool:
    var reach := ceili((cut.radius*1.6+0.12)*SAMPLES)
    var x := roundi(cut.origin.x*SAMPLES)+GRID/2
    var y := roundi(cut.origin.z*SAMPLES)+GRID/2
    for step in range(0,reach+1):
        for row in range(y-step,y+step+1):
            var stride := 1 if absi(row-y)==step else 2*step
            for col in range(x-step,x+step+1,stride):
                if col<0 or row<0 or col>=GRID or row>=GRID: continue
                var height := ledge[row*GRID+col]
                if height==-INF: continue
                if encloses(cut,Vector3((col-GRID/2)/SAMPLES,height,(row-GRID/2)/SAMPLES)): return true
    return false

func supported(head: Cut,stem: Cut) -> bool:
    for j in range(1,40):
        var q := head.origin+head.frame.y*head.radius*head.height*(j/40.0)
        if encloses(head,q) and encloses(stem,q): return true
    return false

func inside_block(cut: Cut,rock: Matrix) -> bool:
    # A tiny growth may terminate completely inside the crust, or between
    # samples. Test a point just inside its root against the closed block.
    var p := cut.origin+cut.frame.y*0.003
    if not encloses(cut,p): return false
    var hits := 0
    var ids := rock.facets
    var verts := rock.actual
    for i in range(0,ids.size(),3):
        var a := verts[ids[i]]
        var b := verts[ids[i+1]]
        var c := verts[ids[i+2]]
        if p.x<minf(a.x,minf(b.x,c.x)) or p.x>maxf(a.x,maxf(b.x,c.x)): continue
        if p.z<minf(a.z,minf(b.z,c.z)) or p.z>maxf(a.z,maxf(b.z,c.z)): continue
        if Geometry3D.ray_intersects_triangle(p*64.0,Vector3.DOWN,a*64.0,b*64.0,c*64.0)!=null:
            hits += 1
    return hits%2==1

func joints(count: int) -> int:
    var total := 0
    var perched := 0
    var buried := 0
    var failures := 0
    for seed_v in range(1,count+1):
        var plan := Layout.new(seed_v)
        plan.grow()
        var matrix := Matrix.new()
        matrix.make(seed_v,plan)
        var root_3d := Node3D.new()
        matrix.batch.finish(root_3d,"Lode",matrix.material(),"base")
        var host := PackedFloat32Array()
        host.resize(GRID*GRID)
        host.fill(-INF)
        raster(root_3d.get_child(0).mesh,host,true)
        for cut in plan.prisms: cut.emit(Batch.new())
        for k in plan.prisms.size():
            var cut := plan.prisms[k]
            total += 1
            if cut.crown.w>0.5:
                perched += 1
                if supported(cut,plan.prisms[k+1]): continue
            elif planted(cut,host): continue
            elif inside_block(cut,matrix):
                buried += 1
                continue
            failures += 1
            print("JOINT no sample ",seed_v," slot ",k," ",cut.origin," radius ",cut.radius)
        root_3d.free()
    print("JOINT ",count," seeds, ",total," prisms, ",perched," elevated, ",buried,
            " inside crust, ",failures," without witness")
    return int(failures>0)

func coverage(count: int) -> int:
    var summary := {}
    var failures := 0
    for seed_v in range(1,count+1):
        var root_3d := Smoky.build(seed_v)
        var share := Smoky.rock_share(seed_v)
        if root_3d.get_meta("rock_share")!=share: failures += 1
        var host := PackedFloat32Array()
        host.resize(GRID*GRID)
        host.fill(-INF)
        var gems := host.duplicate()
        for item in root_3d.get_children():
            if item is MeshInstance3D:
                var base := item.has_meta("base")
                raster(item.mesh,host if base else gems,base)
        var total := 0
        var clear := 0
        for i in host.size():
            if host[i]==-INF: continue
            total += 1
            if host[i]>gems[i]: clear += 1
        if total<200: failures += 1
        var fraction := float(clear)/maxi(1,total)
        var kind: String = share.kind
        if not summary.has(kind): summary[kind] = PackedFloat32Array()
        summary[kind].append(fraction)
        print("OPEN ",seed_v," ",kind," %.3f  "%fraction,root_3d.get_meta("astra_genes").values())
        root_3d.free()
    for key in ["compact","medium","wide"]:
        if not summary.has(key): continue
        var distribution: PackedFloat32Array = summary[key]
        var sum := 0.0
        distribution.sort()
        for f in distribution: sum += f
        print("COVERAGE ",key," n ",distribution.size(),"  min %.3f avg %.3f median %.3f max %.3f"%[
                distribution[0],sum/distribution.size(),distribution[distribution.size()>>1],distribution[-1]])
    print("COVERAGE metadata mismatches or empty grids ",failures)
    return int(failures>0)

func rocks() -> int:
    var failures := 0
    for seed_v in [1,6,9,10,11,15,21,24,30]:
        var plan := Layout.new(seed_v)
        plan.grow()
        var matrix := Matrix.new()
        var t := Time.get_ticks_usec()
        matrix.make(seed_v,plan)
        var vertices := matrix.batch.positions
        var elapsed := (Time.get_ticks_usec()-t)*0.001
        var residual := Vector3.ZERO
        var volume := 0.0
        for i in range(0,vertices.size(),3):
            var a := vertices[i]
            var area := (vertices[i+2]-a).cross(vertices[i+1]-a)
            residual += area
            volume += a.dot(area)/6.0
        if residual.length()>0.0001 or volume<0.1: failures += 1
        print("ROCK ",seed_v," ",plan.share.kind," ",vertices.size()/3,
                " triangles, volume %.3f, residual %.8f, %.1f ms" % [volume,residual.length(),elapsed])
    return int(failures>0)

func census(count: int) -> int:
    var counts := {}
    var failures := 0
    var min_gems := 9999
    var max_gems := 0
    for seed_v in range(1,count+1):
        var plan := Layout.new(seed_v)
        var tags := [Layout.HABITS[plan.habit],plan.share.kind,"rock%d"%plan.rock]
        if plan.inside>0: tags.append(Layout.INCLUSIONS[plan.inside])
        if plan.guest>0: tags.append(Layout.GUESTS[plan.guest])
        if plan.morion: tags.append("Morion")
        for tag in tags: counts[tag] = counts.get(tag,0)+1
        if seed_v<=256:
            plan.grow()
            var other := Layout.new(seed_v)
            other.share = {"kind":"test","open":0.0}
            other.size = Vector2(2,2)
            other.grow()
            min_gems = mini(min_gems,plan.prisms.size())
            max_gems = maxi(max_gems,plan.prisms.size())
            if other.prisms.size()!=plan.prisms.size(): failures += 1
            for k in plan.prisms.size():
                var a := plan.prisms[k]
                var b := other.prisms[k]
                if a.origin!=b.origin or a.frame!=b.frame or a.height!=b.height or a.radius!=b.radius:
                    failures += 1
        if seed_v<=64:
            print("%3d  %-47s  tint %.2f  depth %.2f  wear %.2f  %d" % [
                    seed_v," / ".join(tags),plan.warm,plan.opacity,plan.wear,plan.prisms.size()])
    print("CENSUS ",count," ",counts)
    print("Growth across rock sizes ",mini(count,256)," seeds, ",min_gems,"–",max_gems," crystals, ",failures," mismatches")
    return int(failures>0)

func test_cuts() -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7831602
    var breaks := 0
    var max_gap := 0.0
    var smallest := 1.0
    var worst := 0.0
    var failures := 0
    for i in 256:
        var batch := Batch.new()
        var axis := Vector3(rng.randf_range(-1,1),rng.randf(),rng.randf_range(-1,1)).normalized()
        var cut := Cut.new(Vector3.ZERO,axis,1.0,rng.randf_range(3.1,7.6),rng.randf()*TAU,
                i%Cut.LIMIT,rng,rng.randf(),i%3==0,rng.randf_range(0.52,1.0))
        cut.emit(batch)
        if cut.strike.y>0: breaks += 1
        # The signed vector area of a closed mesh is zero, independent of shape.
        var area := Vector3.ZERO
        for j in range(0,batch.positions.size(),3):
            var a := batch.positions[j]
            var b := batch.positions[j+1]
            var c := batch.positions[j+2]
            var normal := batch.normals[j]
            var face := (c-a).cross(b-a)
            if not face.is_finite() or not normal.is_normalized(): failures += 1
            smallest = minf(smallest,face.normalized().dot(normal))
            area += face
        max_gap = maxf(area.length(),max_gap)
        for k in cut.faces.size():
            for p in cut.faces[k]:
                for plane in cut.planes:
                    worst = maxf(worst,plane.distance_to(p))
        var pin := cut.pin(0.65)
        if not pin[0].is_finite() or not pin[1].is_normalized(): failures += 1
    print("CUTS 256, struck ",breaks,", invalid ",failures,", max area residual ",max_gap,
        ", min winding dot ",smallest,", max overflow ",worst)
    return int(failures>0 or max_gap>0.0005 or smallest<0.98 or worst>0.0001)
