## A brittle, light-struck sheet opening along one real prism face.
## Work in the unrolled face so flakes, colour and tears follow the fold.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Relief := preload("res://scripts/astra/realgar_relief.gd")
const COLS := 22
const ROWS := 64
const ROW := COLS+1
const SIDE := ROW*(ROWS+1)
const LEAF := 2*SIDE+8*(COLS+ROWS)
const EYE := Vector3(0,0.18,1)
static var crust: Shader = load("res://shaders/astra/realgar_molt.gdshader")

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var batch := Batch.new()
var pins: Array[Array] = []
var roots := PackedInt32Array()
var sight: Relief
var eye := EYE.normalized()
var pivot: Vector3

func r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(plan: Group) -> void:
    rng.seed = hash([plan.sd,"moult"])
    noise.seed = rng.randi_range(0,2147483646)
    noise.frequency = 1.0
    noise.fractal_octaves = 3
    var host := plan.bodies[0]
    var main := rng.randi_range(2,3)
    var counter := rng.randi_range(1,2)
    var ridges := PackedInt32Array()
    for sign_z: float in [-1,1]:
        # Intersect the actual bevels on both pinacoids. Reverse x
        # along with z to keep a right-handed local frame.
        var z := sign_z*host.depth
        var left := host.planes[7 if z>0 else 8]
        var right := host.planes[9 if z>0 else 6]
        var x0 := sign_z*(left.d-left.normal.z*z)/left.normal.x
        var x1 := sign_z*(right.d-right.normal.z*z)/right.normal.x
        var count := main if z>0 else counter
        var spacing := r(0.282,0.382)
        var skew := r(-0.16,0.15)
        var waist := r(0.23,0.76)
        for i in count:
            var reach := (i+1)*spacing
            if i==count-1:
                ridges.append(batch.positions.size())
            _leaf(host,x0,x1,reach,skew,waist,(i+1.0)/count,sign_z)
    for ridge in ridges:
        _scales(plan,ridge)
    _inspect()

# Young cleavage plates still locked to the outermost skin. Each
# heel is centred on a real vertex before adding it to the ray atlas.
func _scales(plan: Group, ridge: int) -> void:
    var vertices := batch.positions
    for group in rng.randi_range(3,5):
        var mid := rng.randi_range(12,51)
        var side := rng.randi_range(3,COLS-3)
        var rad := r(0.048,0.109)
        for i in rng.randi_range(3,6):
            var x := clampi(side+rng.randi_range(-5,5),1,COLS-1)
            var y := mid+rng.randi_range(-5,4)
            var a := ridge+SIDE+y*ROW+x
            var n := batch.normals[a]
            var along := (vertices[a+ROW*3]-vertices[a-ROW*3]).normalized()
            var axis := (along+n*r(0.06,0.29)).normalized()
            var across := axis.cross(n).normalized()
            var basis := Basis(across,axis,across.cross(axis)).rotated(axis,r(-0.19,0.19))
            var size := rad*(1.0 if i==0 else r(0.33,0.79))
            var chip := Habit.new(vertices[a]-axis*size,basis,size,
                    size*r(2.34,4.24),r(0.27,0.69))
            chip.grow(rng,plan.lattice,r(0.26,0.94),plan.heat+r(0.07,0.31),r(0.64,1.36))
            plan.bodies.append(chip)
            roots.append(a)

# The same cleavage has opened at several depths. Its ends are
# still sealed in the parent and the intervening ridges catch light.
func _leaf(host: Habit, x0: float, x1: float, reach: float, skew: float,
        waist: float, age: float, sign_z: float) -> void:
    var frame := Basis(host.axes.x*sign_z,host.axes.y,host.axes.z*sign_z)
    var h := host.high*host.radius
    var y0 := h*(r(0.171,0.223)+0.094*(1.0-age))
    var y1 := h*(r(0.771,0.826)-0.07*(1.0-age))
    var gauge := r(0.105,0.176)
    var shift := r(-0.11,0.09)
    var twist := r(-0.17,0.21)
    var z := host.depth*host.radius
    var knots := PackedVector2Array()
    for t: float in [0.0,0.184,0.379,0.648,0.836,1.0]:
        var rise := lerpf(y0,y1,t)
        var v := t+1.39*t*(1.0-t)*(0.5-waist+0.16*(age-0.5))
        var gap := pow(maxf(0,sin(v*PI)),0.98-0.25*age)
        var embed := z*0.68
        knots.append(Vector2(rise,z-embed+(reach+embed)*gap))
    var base := PackedVector3Array()
    var coat := PackedVector3Array()
    var sample := PackedColorArray()
    var unwrap := PackedVector2Array()
    var offset := batch.positions.size()
    for row in ROWS+1:
        var t := float(row)/ROWS
        var distance := lerpf(y0,y1,t)
        var k := 1
        while k<knots.size()-1 and knots[k].x<distance:
            k += 1
        var f := inverse_lerp(knots[k-1].x,knots[k].x,distance)
        var center := knots[k-1].lerp(knots[k],f)
        var tangent := (knots[k]-knots[k-1]).normalized()
        # Round only the hinge. Keep the wide facets on either side.
        if k>1 and f<0.24:
            var prev := (knots[k-1]-knots[k-2]).normalized()
            tangent = prev.lerp(tangent,0.5+f*2.08).normalized()
        elif k<knots.size()-1 and f>0.76:
            var next := (knots[k+1]-knots[k]).normalized()
            tangent = tangent.lerp(next,(f-0.76)*2.08).normalized()
        var edge := Vector2(-tangent.y,tangent.x)
        var free := sin(PI*t)
        var fringe := noise.get_noise_2d(t*7.1,age*4.2)
        for col in COLS+1:
            var u := float(col)/COLS
            var trace := Vector2(u+age,t)
            var grain := noise.get_noise_2dv(trace*Vector2(7.5,8.0))
            var grit := noise.get_noise_2dv(trace*Vector2(23.0,32.0))
            var along := lerpf(x0,x1,u)*host.radius
            var lip := absf(2.0*u-1.0)
            var x := along*(0.88+free*(0.22*fringe-0.23*age))
            x += (0.049*fringe*(u-0.5)+0.004*grit)*pow(lip,4.0)
            x += (center.y-z)*skew+free*(shift+twist*t)
            var drop := sign_z*(along*host.lines.x+host.lines.y*z)
            var band := t*4.82+0.37*u+0.096*grain+age
            var fault := 1.0-smoothstep(0.0,0.136,absf(fposmod(band,1.0)-0.5))
            var rough := 0.004*grain+0.001*grit+0.003*fault
            var bevel := maxf(0.0,lip*COLS*0.5-COLS*0.5+1.0)
            var thick := gauge*(1.0+0.096*grain+0.061*grit-0.18*fault-0.31*bevel)
            var profile := center+edge*(rough+along*free*twist)-Vector2(drop,0.0)
            var p := host.origin+frame*Vector3(x,profile.x,profile.y)
            var n := frame*Vector3(0,edge.x,edge.y)
            base.append(p-n*thick*0.5)
            coat.append(p+n*thick*0.5)
            sample.append(Color(age,t,clampf(fault,0.0,1.0),host.heat))
            unwrap.append(Vector2(along+age*0.67,t*(y1-y0+reach)+shift))
    for layer in 2:
        var points := base if layer==0 else coat
        for j in ROWS+1:
            for i in COLS+1:
                var a := j*ROW+i
                var dx := points[a+int(i<COLS)]-points[a-int(i>0)]
                var dy := points[a+ROW*int(j<ROWS)]-points[a-ROW*int(j>0)]
                var normal := dx.cross(dy).normalized()
                if layer==0:
                    normal = -normal
                var dye := sample[a]
                dye.r = 0.56*age+0.44*layer
                batch.vertex(points[a],normal,dye,unwrap[a])
                # The local chord solver needs the full span, its
                # thickness vector and distances to both edges.
                var span := points[j*ROW+COLS]-points[j*ROW]
                var depth := coat[a]-base[a]
                batch.optical.append_array(PackedFloat32Array([span.x,span.y,span.z,
                        i*(2.0/COLS)-1.0]))
                batch.rotations.append_array(PackedFloat32Array([depth.x,depth.y,depth.z,
                        layer*2.0-1.0]))
                if i<COLS and j<ROWS:
                    var k := offset+a+layer*SIDE
                    _quad(k,k+1,k+ROW,k+ROW+1,layer==1)
    # Give the broken perimeter its own normal and a real red section.
    for col in COLS:
        _side(offset+col,offset+col+1)
        _side(offset+SIDE-1-col,offset+SIDE-2-col)
    for row in ROWS:
        _side(offset+row*ROW+COLS,offset+row*ROW+COLS+ROW,row<ROWS-1,row>0)
        _side(offset+(row+1)*ROW,offset+row*ROW,row>0,row<ROWS-1)

func _quad(a: int,b: int,c: int,d: int,front: bool) -> void:
    if front:
        batch.indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
    else:
        batch.indices.append_array(PackedInt32Array([a,b,c,b,d,c]))

func _side(a: int,b: int,forward := false,back := false) -> void:
    var first := batch.positions.size()
    var across := batch.positions[b]-batch.positions[a]
    var thick := batch.positions[a+SIDE]-batch.positions[a]
    var prev := batch.positions[a]-batch.positions[2*a-b] if back else across
    var next := batch.positions[2*b-a]-batch.positions[b] if forward else across
    var n0 := (prev+across).cross(thick).normalized()
    var n1 := (next+across).cross(batch.positions[b+SIDE]-batch.positions[b]).normalized()
    for i: int in [a,b,a+SIDE,b+SIDE]:
        var tone := batch.tints[i]
        tone.r = 0.19+tone.r*0.72
        tone.b = 0.12
        var uv := batch.coords[i]
        if i==a+SIDE or i==b+SIDE:
            uv.x += thick.length()
        var n := n0 if i==a or i==a+SIDE else n1
        batch.vertex(batch.positions[i],n,tone,uv)
        for j in 4:
            batch.optical.append(batch.optical[i*4+j])
            batch.rotations.append(batch.rotations[i*4+j])
    _quad(first,first+1,first+2,first+3,true)

# Map the curved sheet along the same sight line as the card pins.
func _project(p: Vector3) -> Vector3:
    var v := p-pivot
    return Vector3(v.x,v.dot(eye),v.y*eye.z-v.z*eye.y)

func occludes(p: Vector3) -> bool:
    var q := _project(p)
    return sight.sample_y(q)>q.y+0.017

func _inspect() -> void:
    var outer := batch.positions.size()-LEAF
    pivot = batch.positions[outer+(SIDE>>1)]
    var projected := PackedVector3Array()
    for p in batch.positions:
        projected.append(_project(p))
    sight = Relief.new(Vector3.ONE*1.12)
    sight.raster(projected,batch.indices)
    # At a grazing camera angle the long rim is the only broad face.
    # These are points on the shared diagonals of its quads.
    for j in range(12,ROWS-11,2):
        for side in 2:
            var a := outer+2*SIDE+8*(COLS+j)+4*side
            var p := (batch.positions[a+1]+batch.positions[a+2])*0.5
            var n := batch.normals[a]
            if n.dot(eye)>0.21 and not occludes(p):
                pins.append([p,n])
    for j in range(19,54,3):
        for i in range(5,COLS-4,4):
            var k: int = outer+j*ROW+i
            if batch.normals[k].dot(eye)<0.2:
                k += SIDE
            var n := batch.normals[k]
            var p := batch.positions[k]
            if n.dot(eye)>0.21 and not occludes(p):
                pins.append([p,n])
