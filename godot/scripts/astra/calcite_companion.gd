## Secondary ore along an exposed joint. Azurite grows in interlocking
## monoclinic blades. Native copper follows angular, branching ribs.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Growth := preload("res://scripts/astra/calcite_growth.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const EYE := Vector3(0,0.205,1)

var rng := RandomNumberGenerator.new()
var ore_grains := RandomNumberGenerator.new()
var seam: Seam
var growth: Growth
var ore := Batch.new()
var origin: Vector3
var axis: Vector3
var extent: float
var main: int
var feet := PackedVector3Array()
var tip: Vector3

# Compact local projections of the actual ore mesh for transmitted rays.
# Four depth bands keep intersecting branches separate. Each volume has
# a whole-voxel border so the footprint fits the bilinear filter.
const TILE := 96

func _project(data: PackedByteArray, layer: int, a: Vector3, b: Vector3, c: Vector3, light: int) -> void:
    var area := (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
    if absf(area)<0.00001:
        return
    var low := a.min(b).min(c).ceil()
    var high := a.max(b).max(c).floor()
    if low.x>high.x or low.y>high.y:
        return
    # A tilted blade can cover only a few of the pixels in its bounding
    # box. Narrow each scanline first, keeping the barycentric edge test
    # below for exact coverage and depth. Tiny grains skip this setup.
    var narrow := high.x-low.x>=5 and high.y-low.y>=2
    var top := a
    var mid := b
    var bottom := c
    var long_slope := 0.0
    var upper_slope := 0.0
    var lower_slope := 0.0
    if narrow:
        var swap: Vector3
        if top.y>mid.y:
            swap = top
            top = mid
            mid = swap
        if mid.y>bottom.y:
            swap = mid
            mid = bottom
            bottom = swap
        if top.y>mid.y:
            swap = top
            top = mid
            mid = swap
        long_slope = (bottom.x-top.x)/(bottom.y-top.y)
        if mid.y>top.y:
            upper_slope = (mid.x-top.x)/(mid.y-top.y)
        if bottom.y>mid.y:
            lower_slope = (bottom.x-mid.x)/(bottom.y-mid.y)
    b -= a
    c -= a
    for y in range(int(low.y),int(high.y)+1):
        var first := int(low.x)
        var last := int(high.x)
        if narrow:
            var x0 := top.x+(y-top.y)*long_slope
            var x1 := top.x+(y-top.y)*upper_slope if y<mid.y or mid.y==bottom.y else mid.x+(y-mid.y)*lower_slope
            first = maxi(first,ceili(minf(x0,x1)-0.001))
            last = mini(last,floori(maxf(x0,x1)+0.001))
        var row_u := (y-a.y)*c.x
        var row_v := (y-a.y)*b.x
        for x in range(first,last+1):
            var dx := x-a.x
            var u := (dx*c.y-row_u)/area
            var v := (row_v-dx*b.y)/area
            if u<0 or v<0 or u+v>1.0:
                continue
            var z := a.z+b.z*u+c.z*v+0.5
            var band := clampi(int(z*4.0/TILE),0,3)
            var pixel := (layer*TILE+y)*TILE*4+band*TILE+x
            data[2*pixel] = maxi(data[2*pixel],light)
            data[2*pixel+1] = 255

func bind(mat: ShaderMaterial) -> void:
    var points := ore.positions
    var box := AABB(points[0],Vector3.ZERO)
    for p in points:
        box = box.expand(p)
    box = box.grow(0.018)
    var lower := box.position
    var span := box.size
    var scale_v := Vector3.ONE*TILE/span
    var data := PackedByteArray()
    data.resize(2*TILE*TILE*12)
    for k in range(0,points.size(),3):
        var a := (points[k]-lower)*scale_v-Vector3.ONE*0.5
        var b := (points[k+1]-lower)*scale_v-Vector3.ONE*0.5
        var c := (points[k+2]-lower)*scale_v-Vector3.ONE*0.5
        var n := ore.normals[k]
        var light := clampi(roundi(31+83*ore.tints[k].r+106*absf(n.y)+31*absf(n.z)),22,255)
        _project(data,0,a,b,c,light)
        _project(data,1,Vector3(a.y,a.z,a.x),Vector3(b.y,b.z,b.x),Vector3(c.y,c.z,c.x),light)
        _project(data,2,Vector3(a.z,a.x,a.y),Vector3(b.z,b.x,b.y),Vector3(c.z,c.x,c.y),light)
    var slices := Image.create_from_data(TILE*4,TILE*3,false,Image.FORMAT_RG8,data)
    mat.set_shader_parameter("ore_bands",ImageTexture.create_from_image(slices))
    mat.set_shader_parameter("ore_kind",seam.companion)
    mat.set_shader_parameter("ore_low",lower)
    mat.set_shader_parameter("ore_span",span)

func _init(seed_v: int, nursery: Growth) -> void:
    seam = nursery.seam
    growth = nursery
    rng.seed = seed_v ^ 0x203b5a3f
    ore_grains.seed = seed_v ^ 0x642ec3a
    main = _choose()
    origin = seam.bed.points[main]
    var outward := Vector3(origin.x*0.31,1.0,0.39).normalized()
    axis = seam.bed.normals[main].lerp(outward,0.76).normalized()
    extent = _f(0.274,0.388)
    var copper := seam.companion==Seam.Companion.COPPER
    if copper:
        extent *= 1.36
    elif seam.body==Seam.Body.BLUE:
        extent *= 1.19
    else:
        extent = extent*0.78+0.086
    _root(main,extent)
    if copper:
        _wire(origin,axis,extent,_f(0.022,0.031),2)
        var lateral := -1.0 if origin.x>0 else 1.0
        _wire(origin,(axis+Vector3(lateral,0.1,0.21)).normalized(),extent*_f(0.42,0.74),0.019,1)
    else:
        _fan(origin,axis,extent,rng.randi_range(10,17))
    tip = origin+axis*extent*0.66
    # Shorter satellite clusters use nearby but independent rock contacts.
    var want := rng.randi_range(1,3)
    for i in 36:
        if want==0 or growth.quarry.is_empty():
            break
        var k := rng.randi_range(0,growth.quarry.size()-1)
        var j := growth.quarry[k]
        var p := seam.bed.points[j]
        var distance := p.distance_to(origin)
        if distance<0.074 or distance>extent*0.82 or growth.gaps[k]<0.013:
            continue
        if _covered(p+axis*0.12,0.026):
            continue
        var dir := (axis+(p-origin).normalized()*0.41).normalized()
        var size := extent*_f(0.31,0.62)
        _root(j,size)
        if copper:
            _wire(p,dir,size,0.013,1)
        else:
            _fan(p,dir,size,rng.randi_range(5,9))
        want -= 1

func _f(low: float,high: float) -> float:
    return rng.randf_range(low,high)

func _covered(p: Vector3,pad: float) -> bool:
    var eye := EYE.normalized()
    for gem in seam.gems:
        if gem.blocks(p,eye,pad):
            return true
    return false

func _choose() -> int:
    var best := -INF
    var which := 0
    var bed := seam.bed
    var side := -signf(seam.gems[0].center.x+seam.gems[0].frame.y.x*0.37)
    var target := _f(0.33,0.82)
    # Assess the space for the whole spray, not only its buried root.
    for k in growth.quarry.size():
        var i := growth.quarry[k]
        var p := bed.points[i]
        var x := p.x/bed.width
        var z := p.z/bed.depth
        var score := 0.51*bed.normals[i].y+0.44*z-0.82*absf(absf(x)-target)
        score += 0.71*smoothstep(0.07,0.62,z)
        score -= 0.78*smoothstep(0.68,0.98,Vector2(x,z).length())
        score += 0.47*bed.tints[i].r
        score += 0.35*x*side+minf(0.23,growth.gaps[k])*2.4-0.84*absf(p.y+0.04)
        score += _f(-0.15,0.15)
        if score<=best:
            continue
        var front := bed.point(p.x,p.z+0.096)
        score -= minf(1.64,4.7*maxf(0.0,p.y-front.y-0.037))
        var top := p+Vector3(x*0.09,0.23,0.14)
        if _covered(p+Vector3(x*0.04,0.095,0.08),0.063):
            score -= 0.79
        if _covered(top,0.102):
            score -= 1.05
        if _covered(top,0.008):
            score -= 2.3
        if score<=best:
            continue
        # Leave room for both shoulders of the fan at the limits of
        # the card's idle sway. A clear centre alone can hide the blades.
        var mid := p+Vector3(x*0.047,0.163,0.107)
        var spread := 0.116 if seam.companion==Seam.Companion.AZURITE else 0.083
        if _covered(mid+Vector3.RIGHT*spread,0.024):
            score -= 0.73
        if _covered(mid+Vector3.LEFT*spread,0.024):
            score -= 0.73
        score -= 1.64*maxf(0.0,bed.point(p.x,p.z+0.158).y-p.y-0.03)
        if score>best:
            best = score
            which = i
    return which

func _root(index: int,scale_v: float) -> void:
    var p := seam.bed.points[index]
    feet.append(p)
    seam.bed.shade(p,0.57*scale_v)
    growth.reserve(p,0.40*scale_v)

func _fan(p: Vector3,dir: Vector3,size: float,number: int) -> void:
    var side := dir.cross(Vector3.BACK).normalized()
    var plane := side.rotated(dir,_f(-0.52,0.52))
    var z := plane.cross(dir)
    var sweep := _f(0.72,1.33)
    for i in number:
        var turn := _f(-sweep,sweep) if i else 0.0
        var pitch := _f(-0.54,0.59) if i else 0.0
        var y := (dir*cos(turn)+plane*sin(turn)+z*pitch).normalized()
        var x := y.cross(z).normalized().rotated(y,_f(-1.26,1.26))
        var frame := Basis(x,y,x.cross(y))
        var length_v := size*(_f(0.42,1.07) if i else 1.0)*(1.0-0.23*absf(turn))
        var w := size*_f(0.057,0.136)
        _blade(p,frame,length_v,w,w*_f(0.28,0.75))
    # Compact younger crystals seal the base between the tall blades.
    for i in number:
        var y := (dir*0.53+side*_f(-1.0,1.0)+z*_f(-0.22,0.94)).normalized()
        var x := y.cross(z).normalized().rotated(y,_f(-1.6,1.6))
        _blade(p,Basis(x,y,x.cross(y)),size*_f(0.14,0.47),size*_f(0.043,0.098),size*0.042)

func _blade(p: Vector3,basis: Basis,length_v: float,w: float,thick: float) -> void:
    ore.origin = p
    ore.frame = basis
    ore.rotation = basis.get_rotation_quaternion()
    ore.scale = length_v
    ore.height = 1.0
    w /= length_v
    thick /= length_v
    var lean := _f(-0.74,0.74)
    var chamfer := _f(0.48,0.78)
    var tint := Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
    var perimeter := [Vector2(-1,-0.52),Vector2(-chamfer,-1),Vector2(chamfer,-1),
            Vector2(1,-0.52),Vector2(1,0.52),Vector2(chamfer,1),Vector2(-chamfer,1),Vector2(-1,0.52)]
    var waist := PackedVector3Array()
    var low := PackedVector3Array()
    var cap := PackedVector3Array()
    for v: Vector2 in perimeter:
        var f := Vector3(v.x*w,0,v.y*thick)
        waist.append(f+Vector3.UP*(0.937+lean*f.x+0.43*f.z))
        low.append(f*0.67+Vector3.DOWN*0.14)
        cap.append(f*0.63+Vector3.UP*(1.0+lean*f.x*0.63+0.43*f.z*0.63))
    for j in 8:
        var a := low[j-1]
        var b := low[j]
        var c := waist[j]
        var d := waist[j-1]
        var out := Vector3(a.x+b.x,0,a.z+b.z)
        ore.local_tri(a,b,c,out,tint,Vector2.ZERO)
        ore.local_tri(a,c,d,out,tint,Vector2.ZERO)
        # Both top rings have the same slope. The bevel always faces
        # up in projection, even on a short, steeply inclined blade.
        ore.local_tri(d,c,cap[j],Vector3.UP,tint,Vector2.ZERO)
        ore.local_tri(d,cap[j],cap[j-1],Vector3.UP,tint,Vector2.ZERO)
        ore.local_tri(cap[j-1],cap[j],Vector3.UP,Vector3.UP,tint,Vector2.ZERO)
        ore.local_tri(a,b,Vector3.DOWN*0.14,Vector3.DOWN,tint,Vector2.ZERO)

func _ring(center: Vector3,x: Vector3,z: Vector3,size: float,turn: float) -> PackedVector3Array:
    var ring := PackedVector3Array()
    for i in 6:
        var v := Vector2.from_angle(turn+i*TAU/6.0)
        ring.append(center+(x*v.x+z*v.y*0.69)*size*_f(0.76,1.26))
    return ring

func _wire(p: Vector3,dir: Vector3,length_v: float,w: float,level: int) -> void:
    var x := dir.cross(Vector3.BACK).normalized().rotated(dir,_f(-0.48,0.48))
    var z := x.cross(dir)
    var count := 3+level*3
    var angle := _f(0,1.04)
    var now := p-dir*w*0.99
    var previous := _ring(now,x,z,w,angle)
    var tint := Color(rng.randf(),rng.randf(),rng.randf(),rng.randf())
    for i in 6:
        ore.local_tri(previous[i-1],now,previous[i],-dir,tint,Vector2.ZERO)
    var slope := _f(-0.33,0.33)
    var side := 1.0 if rng.randf()<0.5 else -1.0
    for j in count:
        var f := (j+1.0)/count
        var forward := (dir+x*(slope*f+_f(-0.38,0.38))+z*_f(-0.38,0.38)).normalized()
        var next := now+forward*(length_v/count*_f(0.74,1.32))
        var width := w*(1.07-0.64*f)*_f(0.72,1.26)
        angle += _f(-0.39,0.39)
        var ring := _ring(next,x,z,width,angle)
        for i in 6:
            var out := ring[i]+ring[i-1]-2.0*next
            ore.local_tri(previous[i-1],previous[i],ring[i],out,tint,Vector2.ZERO)
            ore.local_tri(previous[i-1],ring[i],ring[i-1],out,tint,Vector2.ZERO)
        if level>0 and j<count-1 and rng.randf()<0.86:
            if rng.randf()<0.82: side *= -1.0
            var branch := (x*side+dir*_f(0.24,0.91)+z*_f(-0.63,0.52)).normalized()
            var scale_v := _f(0.258,0.51)*(1.29-0.65*f)
            _wire(next,branch,length_v*scale_v,maxf(0.0043,width*_f(0.51,0.82)),level-1)
        if rng.randf()<0.39 or j==count-1:
            _knot(next,forward,x,z,width*_f(1.09,1.93),tint)
        if ore_grains.randf()<0.72+level*0.09 or j==count-1:
            _crust(next,forward,x,width,tint)
        now = next
        previous = ring
    for i in 6:
        ore.local_tri(previous[i-1],now+dir*w*0.29,previous[i],dir,tint,Vector2.ZERO)

func _knot(p: Vector3,y: Vector3,x: Vector3,z: Vector3,r: float,tint: Color) -> void:
    var turn := _f(0,TAU)
    var row := _ring(p,x,z,r,turn)
    for i in 6:
        var out := row[i]+row[i-1]-2.0*p
        ore.local_tri(row[i-1],p+y*r,row[i],out+y*r,tint,Vector2.ZERO)
        ore.local_tri(row[i-1],p-y*r*0.75,row[i],out-y*r,tint,Vector2.ZERO)

# Copper plates over the joints in little stacks. Growth stays parallel
# within one patch, giving adjacent square and triangular mirror faces.
func _crust(p: Vector3,y: Vector3,side: Vector3,r: float,tint: Color) -> void:
    var x := side.slide(y).normalized().rotated(y,ore_grains.randf_range(0,TAU))
    var z := x.cross(y)
    var step := (x+y*ore_grains.randf_range(-1.3,1.0)).normalized()
    var size_v := clampf(r*ore_grains.randf_range(0.8,1.31),0.0033,0.023)
    var center := p+x*0.66*r
    var stretch := ore_grains.randf_range(0.71,1.47)
    var turn := ore_grains.randf_range(-0.74,0.74)
    x = x.rotated(z,turn)
    y = y.rotated(z,turn)
    for j in ore_grains.randi_range(2,4):
        tint.r = clampf(tint.r+ore_grains.randf_range(-0.29,0.28),0.1,0.98)
        tint.g = ore_grains.randf()
        var a := x*size_v
        var b := y*size_v*stretch
        var c := z*size_v*0.74
        _grain(center,a,b,c,tint)
        center += (step+z*ore_grains.randf_range(-0.42,0.42))*size_v
        size_v = maxf(size_v*ore_grains.randf_range(0.63,0.95),0.0025)

func _grain(p: Vector3,x: Vector3,y: Vector3,z: Vector3,tint: Color) -> void:
    var axes := PackedVector3Array([x,y,z])
    for j in 3:
        var a := axes[j]
        var b := axes[(j+1)%3]
        var c := axes[(j+2)%3]
        for i in 2:
            ore.local_tri(p+(a+b),p+(a+c),p+(a-b),a,tint,Vector2.ZERO)
            ore.local_tri(p+(a+b),p+(a-b),p+(a-c),a,tint,Vector2.ZERO)
            a = -a
    for i in 8:
        var a := x if i&1 else -x
        var b := y if i&2 else -y
        var c := z if i&4 else -z
        ore.local_tri(p+(a+b),p+(a+c),p+(b+c),a+b+c,tint,Vector2.ZERO)

func finish(parent: Node3D,veils: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/calcite_ore.gdshader")
    mat.set_shader_parameter("copper",seam.companion==Seam.Companion.COPPER)
    mat.set_shader_parameter("veils",veils)
    mat.set_shader_parameter("root",origin)
    mat.set_shader_parameter("extent",extent)
    ore.finish(parent,"Ore",mat)
