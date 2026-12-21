## Gold in root space. Each triangle carries wear, sky exposure and the
## strength of the growth markings. The same metal runs through all habits.
extends "res://scripts/astra/batch.gd"

var rng := RandomNumberGenerator.new()
var age: float
var phase: float
var iron: float
var tint: float
var lode: RefCounted
# UV.y is zero on stationary gold. Each tree shares one pivot, including
# its side shoots, split wires, returning loops and attached overgrowths.
var stem_id := 0.0
var roots := PackedVector3Array()
var coat_center := Vector3.ZERO

func stem(p: Vector3) -> void:
    roots.append(p)
    stem_id = roots.size()

func _init(seed_v: int, bed: RefCounted) -> void:
    lode = bed
    rng.seed = seed_v ^ 0x4eed934f
    phase = rng.randf_range(0.0,6.28)
    age = rng.randf_range(0.18,0.84) if rng.randf()>0.052 else rng.randf_range(0.02,0.13)
    tint = rng.randf()
    iron = rng.randf_range(0.0,0.69)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func facet(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,
        stain: Color, flatness := 0.0,zone := Vector3.ZERO) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared()<1e-18:
        return
    var flip := n.dot(na+nb+nc)<0.0
    if flatness>0.0:
        n = n.normalized()*(-1.0 if flip else 1.0)
        na = na.lerp(n,flatness).normalized()
        nb = nb.lerp(n,flatness).normalized()
        nc = nc.lerp(n,flatness).normalized()
    vertex(a,na,stain,Vector2(zone.x,stem_id))
    if flip:
        vertex(b,nb,stain,Vector2(zone.y,stem_id))
        vertex(c,nc,stain,Vector2(zone.z,stem_id))
    else:
        vertex(c,nc,stain,Vector2(zone.z,stem_id))
        vertex(b,nb,stain,Vector2(zone.y,stem_id))

func bridge(p: PackedVector3Array,q: PackedVector3Array,pn: PackedVector3Array,
        qn: PackedVector3Array,stain: Color,flatness: float,from_zone := 0.0,to_zone := 0.0) -> void:
    for j in p.size():
        facet(p[j-1],p[j],q[j],pn[j-1],pn[j],qn[j],stain,flatness,Vector3(from_zone,from_zone,to_zone))
        facet(q[j],q[j-1],p[j-1],qn[j],qn[j-1],pn[j-1],stain,flatness,Vector3(to_zone,to_zone,from_zone))

# Octahedra have worn vertices and bright rounded arrises. Each of the
# eight faces can recede in successive triangular, off-centre terraces.
func bud(p: Vector3,basis: Basis,size: Vector3, wear: float, steps := 0, exposure := 1.0) -> void:
    var major := size[size.max_axis_index()]
    var fine := major>0.145 or steps>0
    var large := major>0.235
    var growth := major*12.7+phase
    var skew := _f(0.043,0.16)*minf(1.0,wear+0.35)
    var tips := PackedVector3Array()
    for i in 3:
        for sign_v in [-1.0,1.0]:
            var corner := Vector3(_f(-skew,skew),_f(-skew,skew),_f(-skew,skew))
            corner[i] = sign_v*_f(0.88,1.10)
            tips.append(basis*(size*corner))
    var bevel := _f(0.052,0.128)+0.091*wear
    if not fine: bevel += 0.084
    for side in 8:
        var a := tips[side&1]
        var b := tips[2+((side>>1)&1)]
        var c := tips[4+(side>>2)]
        if (b-a).cross(c-a).dot(a)<0.0:
            var swap := c
            c = b
            b = swap
        var n := (b-a).cross(c-a).normalized()
        var center := (a+b+c)/3.0
        var surface := Color(clampf(wear+_f(-0.15,0.14),0.06,0.98),exposure*_f(0.91,1.0),_f(0.53,1.0))
        var vertices := PackedVector3Array([a,b,c])
        if major<0.043 and steps==0:
            triangle(p+a,p+b,p+c,n,surface,Vector2(0,stem_id))
            continue
        var ring := PackedVector3Array()
        var norm := PackedVector3Array()
        for i in 3:
            var tip := vertices[i]
            var next := vertices[(i+1)%3]
            var tn := tip.normalized()
            var nn := next.normalized()
            ring.append(p+tip*(1.0-0.44*bevel))
            norm.append(tn)
            if large:
                # The two faces meeting an edge must agree on every chip.
                # Sample the same ridge from either direction. A broken,
                # rolled lip interrupts the simpler steps further inside.
                for j in range(1,10):
                    var t := j*0.1
                    var q := tip.lerp(next,t)
                    var seam := q.dot(Vector3(23.1,-13.7,16.9))+growth
                    var strike := maxf(0.0,cos(seam*1.72)+0.51*cos(seam*0.63)-0.58)
                    var roll := 0.10+0.12*absf(2.0*t-1.0)+0.42*strike
                    ring.append(p+q*(1.0-bevel*roll))
                    norm.append(tn.lerp(nn,0.28+0.44*t).normalized())
                continue
            if fine:
                ring.append(p+tip.lerp(next,bevel*0.68)*(1.0-0.19*bevel))
                norm.append(tn.lerp(nn,0.34).normalized())
            ring.append(p+tip.lerp(next,0.50)*(1.0-0.085*bevel))
            norm.append((tn+nn).normalized())
            if fine:
                ring.append(p+tip.lerp(next,1.0-bevel*0.68)*(1.0-0.19*bevel))
                norm.append(tn.lerp(nn,0.66).normalized())
        var inside := PackedVector3Array()
        var inner := PackedVector3Array()
        for i in ring.size():
            var q := ring[i]-p
            var bite := 0.0
            if large:
                bite = 0.061*pow(maxf(0.0,sin(q.dot(Vector3(-7.3,18.1,13.4))+phase)),3.0)
            inside.append(p+q.lerp(center,bevel*1.41+bite)+n*(n.dot(center-q)*0.81))
            inner.append(n.lerp(norm[i],0.07+0.09*wear).normalized())
        bridge(ring,inside,norm,inner,surface,0.14)
        ring = inside
        norm = inner
        var pit := p+center+n*(0.012*major*sin(phase+2.6*side))
        var previous := 0.0
        if steps>0:
            var shift := center.lerp(vertices[rng.randi_range(0,2)],_f(0.02,0.22))
            var sink := _f(0.37,0.73)*n.dot(center)
            var outset := 0.63+0.22*(0.5+0.5*sin(2.3*side+growth))
            var cuts := rng.randi_range(maxi(1,steps-1),steps)
            var rim := inside
            for k in cuts:
                for wall in 2:
                    var t := (k+1.0)/cuts
                    var fraction := 0.63+0.13*sin(3.21*k+growth)
                    var r := 1.0-outset*(k+(fraction if wall==0 else 1.0))/cuts
                    pit = p+shift-n*sink*(t-(0.96 if wall==0 else 0.0)/cuts)
                    inside = PackedVector3Array()
                    inner = PackedVector3Array()
                    for i in rim.size():
                        # A step can run out part-way around a face. In the
                        # sheltered sector the next layer nearly catches up.
                        var around := TAU*i/rim.size()+1.47*side+growth
                        var ledge := 0.67*sin(around+0.37*k)+0.41*cos(3.0*around-1.42*k)
                        var runout := smoothstep(0.39,0.93,ledge)
                        var span := (0.32*runout if wall==0 else -0.07*runout)
                        var q := (rim[i]-p-shift)*(r+span*outset/cuts)
                        var irregular := sin(q.dot(Vector3(11.9,22.7,-9.6))+phase+1.4*k)
                        var rise := 0.076*irregular+0.13*sin(2.0*around+0.72*k)
                        rise += -0.43*runout if wall==0 else 0.27*runout
                        var depth := n*sink*(rise/cuts)
                        inside.append(pit+q*(1.0+0.075*irregular/cuts)+depth)
                        inner.append((n-(0.26+0.21*runout)*q.normalized()).normalized())
                    var s := Color(surface.r,exposure*(1.0-0.51*t),surface.b)
                    bridge(ring,inside,norm,inner,s,0.81 if wall==1 else 0.32,previous,1.0-r)
                    previous = 1.0-r
                    ring = inside
                    norm = inner
            surface.g *= 0.48
        for i in ring.size():
            facet(ring[i-1],ring[i],pit,norm[i-1],norm[i],n,surface,0.39,Vector3(previous,previous,1.0))
    if lode: lode.shade(p,(size.x+size.y+size.z)*0.27)

# Small blebs of coherent gold between sharp growths. The broken caps are
# clipped obliquely before the edges are worn. These are also the grains
# of a placer, where angular crystals would contradict the large nugget.
func clot(p: Vector3,basis: Basis,size: Vector3,wear: float,exposure := 1.0) -> void:
    var r := size[size.max_axis_index()]
    var rows := 4 if r<0.042 else (6 if r<0.107 else 9)
    var sides := rows*2
    var turns := _f(0.0,TAU)
    var f := Vector3(_f(-0.49,0.38),1,_f(-0.61,0.53)).normalized()
    var plane := _f(0.58,0.94)
    var strength := _f(0.061,0.173)
    var tone := Color(wear,exposure,0.05)
    var grid := PackedVector3Array()
    var norms := PackedVector3Array()
    for i in rows+1:
        for j in sides:
            var t := PI*(i/float(rows)-0.5)
            var a := TAU*(j+0.25*sin(i*1.7))/sides
            var d := Vector3(cos(a)*cos(t),sin(t),sin(a)*cos(t))
            if i==0: d = Vector3.DOWN
            elif i==rows: d = Vector3.UP
            var dip := sin(d.x*4.4-2.2*d.y+turns)*cos(3.2*d.z+0.8*turns)
            var crack := absf(sin(d.z*3.94+d.y*2.35+turns))
            var k := 1.0+strength*(dip+0.90*crack-0.36)
            k += strength*0.56*sin(8.7*d.x+turns)*sin(7.5*d.z+2.6*d.y)
            var local := d*minf(k,plane/maxf(0.01,d.dot(f)))
            grid.append(p+basis*(size*local))
            norms.append((basis*(d/size)).normalized())
    for i in range(1,rows):
        for j in sides:
            var idx := i*sides+j
            var t := grid[i*sides+(j+1)%sides]-grid[i*sides+(j+sides-1)%sides]
            var b := grid[idx+sides]-grid[idx-sides]
            var n := b.cross(t).normalized()
            norms[idx] = n.lerp(norms[idx],0.19).normalized()
    for i in rows:
        for j in sides:
            var a := i*sides+j
            var b := i*sides+(j+1)%sides
            var c := b+sides
            var d := a+sides
            if i>0: facet(grid[a],grid[b],grid[c],norms[a],norms[b],norms[c],tone,0.18)
            if i<rows-1: facet(grid[c],grid[d],grid[a],norms[c],norms[d],norms[a],tone,0.18)
    if lode: lode.shade(p,(size.x+size.y+size.z)*0.32)

# Parallel transport keeps a wire's flattened cross section continuous
# through bends. It can slowly turn about its own axis independently.
func sweep(path: PackedVector3Array,radii: PackedFloat32Array,front: Vector3,flat: float,
        twist: float,wear: float,cuts := 10,fluting := 0.085,exposure := 1.0) -> void:
    var prev := PackedVector3Array()
    var old_norm := PackedVector3Array()
    var axis := front
    var phase_v := _f(0.0,TAU)
    var offset := _f(0.0,0.18)
    var length_v := 0.0
    for i in path.size():
        var t := i/float(path.size()-1)
        var v := path[i]
        var tangent := (path[mini(path.size()-1,i+1)]-path[maxi(i-1,0)]).normalized()
        if i>0:
            length_v += v.distance_to(path[i-1])
        axis -= tangent*tangent.dot(axis)
        if axis.length_squared()<0.00001:
            axis = tangent.cross(Vector3.RIGHT if absf(tangent.x)<0.6 else Vector3.UP)
        axis = axis.normalized()
        var z := axis.rotated(tangent,twist*t+0.126*sin(phase_v+t*7.0))
        var x := tangent.cross(z)
        var r := radii[i]
        var ring := PackedVector3Array()
        var norms := PackedVector3Array()
        for j in cuts:
            var a := TAU*j/cuts+offset
            var fold := sin(3.0*a+phase_v+length_v*9.0)
            var wrinkle := fluting*(0.78*fold+0.63*sin(5.0*a+t*7.0)+_f(-0.53,0.53))
            var radial := x*cos(a)+z*(flat*sin(a))
            ring.append(v+radial*r*(1.0+wrinkle))
            norms.append((x*cos(a)+z*(sin(a)/flat)+tangent*wrinkle).normalized())
        var shade := Color(wear,exposure,0.10)
        if i>0:
            bridge(prev,ring,old_norm,norms,shade,minf(fluting*1.32,0.72))
        if i==0 or i==path.size()-1:
            var cap := -tangent if i==0 else tangent
            for j in cuts:
                facet(ring[j-1],ring[j],v+cap*r*0.34,norms[j-1],norms[j],cap,shade,0.54)
        prev = ring
        old_norm = norms
        if lode: lode.shade(v,r)

# Break the finished metal, after all seed-dependent growth. Two oblique
# impacts start at different exposed extremes and bite deeper in each tier.
func fracture(integ: int,hand: float) -> void:
    var stage := 0 if integ>=70 else (1 if integ>=50 else 2)
    var high := Vector3(hand*(0.29+0.12*sin(phase)),1,0.36).normalized()
    var side := Vector3(-hand*0.84,0.61,0.54+0.14*cos(phase)).normalized()
    var a := -INF
    var b := -INF
    for p in positions:
        a = maxf(a,p.dot(high))
        b = maxf(b,p.dot(side))
    _clip(Plane(high,a*(1.0-[0.057,0.19,0.39][stage])))
    _clip(Plane(side,b*(1.0-[0.055,0.133,0.27][stage])))

func _clip(cut: Plane) -> void:
    var edges := {}
    var stems := {}
    var old := positions
    var ns := normals
    var colors := tints
    var uv := coords
    positions = PackedVector3Array()
    normals = PackedVector3Array()
    tints = PackedColorArray()
    coords = PackedVector2Array()
    var start := 0
    for i in range(0,old.size(),3):
        var a := cut.distance_to(old[i])
        var b := cut.distance_to(old[i+1])
        var c := cut.distance_to(old[i+2])
        if maxf(a,maxf(b,c))<=0: continue
        if start<i:
            positions.append_array(old.slice(start,i))
            normals.append_array(ns.slice(start,i))
            tints.append_array(colors.slice(start,i))
            coords.append_array(uv.slice(start,i))
        start = i+3
        if minf(a,minf(b,c))>=0: continue
        var poly := PackedVector3Array()
        var smooth := PackedVector3Array()
        var zone := PackedVector2Array()
        var line := PackedVector3Array()
        for j in 3:
            var x := i+(j+2)%3
            var y := i+j
            var dx := cut.distance_to(old[x])
            var dy := cut.distance_to(old[y])
            if (dx>0)!=(dy>0):
                # Interpolate from the same end on both adjacent faces.
                if dx>0:
                    var swap := x
                    x = y
                    y = swap
                    dx = cut.distance_to(old[x])
                    dy = cut.distance_to(old[y])
                var t := dx/(dx-dy)
                var q := old[x].lerp(old[y],t)
                poly.append(q)
                line.append(q)
                smooth.append(ns[x].lerp(ns[y],t).normalized())
                zone.append(uv[x].lerp(uv[y],t))
            if cut.distance_to(old[i+j])<=0:
                poly.append(old[i+j])
                smooth.append(ns[i+j])
                zone.append(uv[i+j])
        for j in range(2,poly.size()):
            for k: int in [0,j-1,j]:
                vertex(poly[k],smooth[k],colors[i],zone[k])
        if line.size()==2:
            for j in 2:
                var key := Vector3i((line[j]*100000.0).round())
                if not edges.has(key): edges[key] = []
                edges[key].append(line[1-j])
                stems[key] = uv[i].y
    positions.append_array(old.slice(start))
    normals.append_array(ns.slice(start))
    tints.append_array(colors.slice(start))
    coords.append_array(uv.slice(start))
    _seal(edges,stems,cut.normal)
    stem_id = 0.0

# Walk each section separately so severed wires, pits and neighbouring
# crystals don't acquire a single shared lid. Fresh cuts reflect as facets.
func _seal(edges: Dictionary,stems: Dictionary,n: Vector3) -> void:
    var u := n.cross(Vector3.RIGHT).normalized()
    var v := n.cross(u)
    for first: Vector3i in edges.keys():
        if not edges.has(first): continue
        stem_id = stems[first]
        var loop := PackedVector3Array()
        var contour := PackedVector2Array()
        var key := first
        var previous := first
        while edges.has(key):
            var links: Array = edges[key]
            edges.erase(key)
            var q: Vector3 = links[0]
            if Vector3i((q*100000.0).round())==previous and links.size()>1:
                q = links[1]
            previous = key
            key = Vector3i((q*100000.0).round())
            loop.append(q)
            contour.append(Vector2(q.dot(u),q.dot(v))*100.0)
        if loop.size()<3: continue
        var indices := Geometry2D.triangulate_polygon(contour)
        if indices.is_empty():
            for j in range(2,loop.size()):
                indices.append_array(PackedInt32Array([0,j-1,j]))
        for j in range(0,indices.size(),3):
            var a := loop[indices[j]]
            var b := loop[indices[j+1]]
            var c := loop[indices[j+2]]
            var grit := sin((a+b+c).dot(Vector3(38,25,51))+phase)
            var face := (n+u*grit*0.14+v*0.09*cos(7*grit)).normalized()
            facet(a,b,c,face,face,face,Color(0.27+0.13*grit,0.94,0.06))

var zone := Vector2.ZERO
var eclipse_center: Variant

func zone_range(count: int) -> void:
    zone = Vector2(INF,-INF)
    for i in count:
        zone.x = minf(zone.x,positions[i].y)
        zone.y = maxf(zone.y,positions[i].y)

# Nominal Peacock footprint at rest, before drift, etching and edge blur.
# Clip the linearly interpolated elliptical distance on each triangle.
func coverage(sd: int,film: Vector4) -> float:
    var draw := RandomNumberGenerator.new()
    draw.seed=sd ^ 0x7f491ad
    if draw.randf()<0.045: return 1.0
    var center := Vector3(film.x,film.y,film.z)
    var metric := Vector3(0.84,1.21,1.0)/film.w
    var total := 0.0
    var covered := 0.0
    for i in range(0,positions.size(),3):
        var a := positions[i]
        var b := positions[i+1]
        var c := positions[i+2]
        var area := (a-b).cross(c-b).length()
        total += area
        var x := ((a-center)*metric).length()
        var y := ((b-center)*metric).length()
        var z := ((c-center)*metric).length()
        var low := minf(x,minf(y,z))
        var high := maxf(x,maxf(y,z))
        if high<=1.0:
            covered += area
        elif low<1.0:
            var mid := x+y+z-low-high
            if mid>=1.0:
                covered += area*(1.0-low)*(1.0-low)/((mid-low)*(high-low))
            else:
                covered += area*(1.0-(high-1.0)*(high-1.0)/((high-mid)*(high-low)))
    return covered/total

func material(field: RefCounted) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/gold.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/gold_etch.png"))
    mat.set_shader_parameter("strata",lode.frame.transposed() if lode else Basis.IDENTITY)
    mat.set_shader_parameter("loose",lode==null)
    mat.set_shader_parameter("assay",Vector4(age,tint,iron,phase))
    field.bind(mat)
    return mat

func metal(parent: Node3D,alloy_scale: float,field: RefCounted,film: Vector4) -> void:
    var mat := material(field)
    mat.set_shader_parameter("alloy_scale",alloy_scale)
    mat.set_shader_parameter("film",film)
    mat.set_shader_parameter("irid_area",parent.get_meta("irid_area"))
    mat.set_shader_parameter("zone",zone)
    if eclipse_center!=null:
        mat.set_shader_parameter("ink_origin",eclipse_center)
        mat.set_shader_parameter("anomaly",phase/TAU)
        mat.set_shader_parameter("eclipse_scale",0.86 if lode else 1.12)
        mat.set_shader_parameter("eclipse_density_scale",1.0)
        mat.set_shader_parameter("eclipse_tint",Vector3(1.0,0.28,0.025))
    if not roots.is_empty():
        # One primary wire and at most eight neighbours.
        roots.resize(9)
        mat.set_shader_parameter("roots",roots)
        mat.set_shader_parameter("coat_center",coat_center)
        mat.set_shader_parameter("living",true)
    finish(parent,"NativeGold",mat,"crystal")

# Bound the vertex shader's rotation and second-order term. Treat each
# moving section as an obstacle even while the branches are at rest.
func guard_flight(root: Node3D) -> void:
    var boxes: Array = root.get_meta("life_beads",[])
    for start in range(0,positions.size(),192):
        var box := AABB()
        var reach := 0.0
        for i in range(start,mini(start+192,positions.size())):
            var id := int(coords[i].y)-1
            if id<0: continue
            var point := positions[i]
            var arm := point-roots[id]
            var h: float = lode.frame.y.dot(arm)
            if h<=0.14: continue
            box = AABB(point,Vector3.ZERO) if reach==0.0 else box.expand(point)
            reach=maxf(reach,arm.length()*0.29*smoothstep(0.14,0.87,h))
        if reach>0.0: boxes.append(box.grow(reach))
    root.set_meta("life_beads",boxes)
