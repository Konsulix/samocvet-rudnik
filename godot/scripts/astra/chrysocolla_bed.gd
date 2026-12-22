## Chrysocolla precipitates on one fractured face of a block. All three
## surfaces (back, host and blue skin) share the same chart. In this chart
## XY lies in the fault and Z is the depth towards the viewer.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SCALE := 64.0
const EDGE := 1.24
const VIEW := Vector3(0,0.20791,0.97815)
const ORE := preload("res://assets/astra/chrysocolla_ore.png")
const RIND := preload("res://assets/astra/chrysocolla_rind.png")
const STONE := preload("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg")
const BUMP := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")

var rock := Batch.new()
var blue := Batch.new()
var skin := TriangleMesh.new()
var deposit := TriangleMesh.new()
var rng := RandomNumberGenerator.new()
var folds := FastNoiseLite.new()
var grit := FastNoiseLite.new()
var strata := FastNoiseLite.new()
var frame := Basis.IDENTITY
var span: Vector2
var thickness: float
var slope: float
var hand: float
var joint: Vector2
var drift: Vector2
var skew: Vector2
var phase: float
var shape: String
var share: Dictionary
var age: int
var tiny: bool
var nx := 111
var ny := 95
var dx: float
var dy: float

# All extra contour vertices are appended after the regular chart.
var ground := PackedVector3Array()
var heel := PackedVector3Array()
var face := PackedVector3Array()
var score := PackedFloat32Array()
var limits := PackedFloat32Array()
var relief := PackedFloat32Array()
var domain := PackedVector2Array()
var detail := PackedVector3Array()
var shade := PackedColorArray()
var rock_tris := PackedInt32Array()
var blue_tris := PackedInt32Array()
var rock_rim := {}
var blue_rim := {}
var cuts := {}
var peak := Vector3.ZERO
var center := Vector2.ZERO
var wells := PackedVector4Array()
var opened := 0.0
var intact_cap: AABB
var ore_end := 0
var level := Image.new()
var heights: ImageTexture
var compass: float

func _init(sd: int, form: String, extent: Dictionary, condition: int, small := false) -> void:
    rng.seed = sd ^ 0x6cb16a91
    tiny = small
    shape = form
    share = extent
    age = 0 if condition>=88 else (1 if condition>=70 else (2 if condition>=50 else 3))
    folds.seed = rng.randi()
    folds.frequency = 2.64
    folds.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.frequency = 16.8
    grit.fractal_octaves = 2
    strata.seed = rng.randi()
    strata.frequency = 5.3
    strata.fractal_octaves = 3
    _attitude()
    _chart()
    _connected()
    _relief()
    _settle()
    _encrust()
    if age==0: _weather()
    _shade_depth()
    _clip()
    _meshes()
    if not tiny:
        deposit.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*blue.positions)
        skin.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*rock.positions)

# Choose inclusions, attachment sites and stains on the intact specimen.
# Wear only replaces the blue surface. Its projection on the host still
# uses exactly the same chart and all the earlier host triangles survive.
func erode() -> void:
    if age==0: return
    var n := nx*ny
    ground.resize(n)
    heel.resize(n)
    face.resize(n)
    shade.resize(n)
    limits.resize(n)
    score.resize(n)
    rock_tris.clear()
    blue_tris.clear()
    rock_rim.clear()
    blue_rim.clear()
    _weather()
    _shade_depth()
    _clip()
    blue = Batch.new()
    _meshes(false)
    deposit = TriangleMesh.new()
    deposit.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*blue.positions)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _attitude() -> void:
    phase = _f(0.0,TAU)
    hand = -1.0 if rng.randf()<0.5 else 1.0
    slope = _f(-0.49,0.46)
    joint = Vector2.from_angle(_f(-PI,PI))
    drift = Vector2(_f(-0.27,0.27),_f(-0.19,0.28))
    skew = Vector2(_f(0.53,0.94),_f(0.58,1.08))
    center = Vector2(_f(-0.18,0.18),_f(-0.05,0.19))
    thickness = _f(0.43,0.69)
    var roll := _f(-0.45,0.44)
    var pitch := _f(0.48,0.93)
    var tilt := _f(-0.37,0.37)
    span = Vector2(_f(1.02,1.20),_f(0.75,0.94))
    match shape:
        "seam":
            pitch = _f(0.29,0.64)
            span = Vector2(_f(1.08,1.32),_f(0.56,0.87))
            roll = hand*_f(0.52,1.44)
            thickness *= 0.74
        "pocket":
            pitch = _f(0.38,0.67)
            roll *= 1.51
            span = Vector2(_f(0.92,1.14),_f(0.88,1.05))
        "breccia":
            pitch = _f(0.22,0.58)
            roll = _f(-1.3,1.3)
            thickness *= 0.79
            span = Vector2(_f(0.88,1.24),_f(0.71,0.97))
        "scarp":
            span = Vector2(_f(0.83,1.16),_f(0.69,0.87))
            pitch = _f(0.83,1.15)
            roll *= 0.62
        "pipes":
            pitch = _f(0.34,0.78)
            span.y *= 0.93
        "spindle":
            center *= 0.52
            span = Vector2(_f(0.91,1.05),_f(0.87,1.08))
            pitch = _f(0.24,0.48)
            roll = _f(-1.3,1.3)
    if share.kind=="wide":
        span *= 1.12
        pitch += 0.09
    elif share.kind=="compact":
        span *= 0.89
    frame = Basis(Vector3.UP,tilt)*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,roll)
    if shape in ["lobes","pocket","pipes"]:
        nx = 135
        ny = 113
    if tiny:
        nx = 51
        ny = 41
        span = Vector2(1.0,0.74)
        frame = Basis(Vector3.RIGHT,-PI*0.5)
    dx = 2.0*EDGE/(nx-1)
    dy = 2.0*EDGE/(ny-1)
    compass = _f(0.0,TAU)

# Oblique cleavages are planes, with occasional recesses at the joints.
# The underside ends in a wedge, stepped by a second, independent break.
func _chart() -> void:
    var planes := PackedVector3Array()
    var total := rng.randi_range(6,10)
    for i in total:
        var a := compass+(i+_f(-0.32,0.32))*TAU/total
        planes.append(Vector3(cos(a),sin(a),_f(0.66,1.052)))
    var cleft := _f(-0.27,0.26)
    var dip := _f(-0.19,0.14)
    var clip := _f(0.23,0.55)
    var blocks := PackedVector2Array()
    var planes_z := PackedVector3Array()
    if shape=="breccia":
        # Jostled fragments before copper-bearing water filled the gaps.
        # Local tilts differ from the large faults crossing the block.
        var spacing := _f(0.41,0.66)
        for j in range(-2,3):
            for i in range(-2,3):
                blocks.append(Vector2(i+_f(-0.49,0.49),j+_f(-0.48,0.48))*spacing)
                planes_z.append(Vector3(_f(-0.39,0.49),_f(-0.35,0.34),_f(-0.031,0.11)))
    relief.resize(nx*ny)
    for row in ny:
        for col in nx:
            var x := col*dx-EDGE
            var y := row*dy-EDGE
            var q := Vector2(x,y)
            var xy := q*span
            var a := folds.get_noise_2dv(xy)
            var b := strata.get_noise_2dv(xy)
            var c := grit.get_noise_2dv(xy)
            var along := joint.dot(q)
            var across := joint.orthogonal().dot(q)
            var vein := x*slope-y+0.12*a
            var step1 := smoothstep(-0.03,0.02,along+0.28*across+0.094*b-cleft)
            var step2 := smoothstep(-0.055,0.03,across-0.18*along-clip+0.073*a)
            # Avoid a rounded perimeter even when the ore covers most of the bed.
            var edge := 1.13-q.length()
            for plane in planes:
                edge = minf(edge,plane.z-plane.x*x-plane.y*y)
            edge += 0.059*a+0.032*b+0.017*c
            edge -= 0.128*step2*step1 + 0.089*maxf(0.0,1.0-absf(along-cleft+0.15*b)*6.5)
            edge -= 0.157*step1*smoothstep(0.31,0.53,across+0.47*along)
            limits.append(edge)
            var rough := 0.073*a+0.046*b+0.015*c
            var border := smoothstep(0.0,0.19,0.18-edge)
            var h := dip*along-0.073*absf(across)+0.085*step1-0.092*step2+rough
            h -= border*(0.092+0.078*b)
            var base := thickness*(1.09-0.22*along+0.14*across)
            base -= maxf(0.0,absf(across+0.16*along)-0.44)*thickness*0.61
            base -= 0.137*smoothstep(0.33,0.41,along-0.19*across+0.07*b)
            base += 0.046*strata.get_noise_2d(x+1.6,y-2.8)+0.021*c
            var warp := Vector2(0.034*b+0.004*c,0.039*a+0.004*c)
            var p := q-center+warp
            var r := p.length()
            var s := 0.0
            match shape:
                "breccia":
                    var q2 := p+Vector2(0.036*a,0.027*b)
                    var first := INF
                    var next := INF
                    var near_id := 0
                    var far_id := 0
                    for j in blocks.size():
                        var d := q2.distance_squared_to(blocks[j])
                        if d<first:
                            next = first
                            far_id = near_id
                            first = d
                            near_id = j
                        elif d<next:
                            next = d
                            far_id = j
                    var gap := (next-first)/(2.0*maxf(0.01,blocks[near_id].distance_to(blocks[far_id])))
                    var sheet := p.y+slope*p.x+0.12*sin(3.21*p.x+phase)+0.091*a
                    var channel := absf(sheet)-0.073-0.085*a
                    s = -minf(gap,channel)+0.037*b-0.049*absf(sheet)+0.082*maxf(0.0,1.0-2.7*r)
                    var fault := q2-blocks[near_id]
                    var z := planes_z[near_id]
                    var lift := z.x*fault.x+z.y*fault.y+z.z
                    h += lerpf(-0.106,lift,smoothstep(0.0,0.058,gap))
                    h += 0.13*absf(sheet)-0.08
                "seam":
                    var path := p.y-0.17*p.x+0.133*sin(3.9*p.x+phase)
                    var branch := 1.62*absf(p.y+0.56*p.x+0.22)+0.19+0.22*p.x*hand
                    s = -minf(absf(path),branch)+0.092*b+0.076*a
                    h += 0.09*absf(vein)+0.05*step2
                "pocket":
                    var bowl := (p*Vector2(1.0,1.23)).length()
                    h += 0.21*smoothstep(0.28,0.72,bowl)+0.105*y-0.09
                    s = -absf(bowl-0.49)+0.113*a+0.083*b+0.079*x*hand
                "scarp":
                    h += 0.231*y+0.18*smoothstep(-0.02,0.06,y-0.23*x+0.11*a)
                    var outcrop := maxf(absf(p.x+0.25*p.y)*0.63,absf(p.y-slope*p.x+0.1))
                    s = -outcrop+0.07*b+0.092*a+0.14*y
                "spindle":
                    var angle := hand*atan2(p.y,p.x)
                    s = 0.41*cos(angle-r*12.7+phase) - 0.73*r + 0.083*b - 0.58*smoothstep(0.78,1.04,r)
                    h += 0.12*r-0.08
                _:
                    s = -(p*Vector2(0.83,1.12)).length()+0.21*a+0.123*b+0.16*hand*x*y
                    h += 0.077*sin(4.4*along+phase)
            if tiny: h = -0.035+0.23*rough
            score.append(s+0.028*c)
            ground.append(Vector3(xy.x,xy.y,h))
            var foot := xy*skew+drift
            heel.append(Vector3(foot.x,foot.y,minf(h-0.156,-base)))
            detail.append(Vector3(a,b,c))
            domain.append(p)

# Reject detached chips of wall rock before constructing its bottom.
# The blue may be discontinuous, but every patch shares its entire foot
# with this single, connected piece of stone.
func _connected() -> void:
    var connected := PackedByteArray()
    connected.resize(limits.size())
    var index := (ny/2)*nx+nx/2
    var stack := PackedInt32Array([index])
    connected[index] = 1
    var neighbours := PackedInt32Array([-1,1,-nx,nx])
    while not stack.is_empty():
        var id := stack[-1]
        stack.resize(stack.size()-1)
        for inc in neighbours:
            var i := id+inc
            if connected[i]==1 or limits[i]<=0.0: continue
            connected[i] = 1
            stack.append(i)
    for i in limits.size():
        if connected[i]==0 and limits[i]>=0.0: limits[i] = -0.002

# The cap is a clipped growth front. Neighbouring fronts share their
# intersection, so small knobs never become a string of separate balls.
func _cap(at: Vector2, width: float, height: float, strength: float) -> void:
    var axial := Vector2.from_angle(_f(-PI,PI))
    var stretch := _f(0.61,1.14)
    var cut := _f(0.67,1.12)
    var skew_v := _f(-0.49,0.42)
    var lo := at+center-Vector2.ONE*(1.28*width+0.106)
    var hi := at+center+Vector2.ONE*(1.28*width+0.106)
    var start := maxi(0,floori((lo.x+EDGE)/dx))
    var stop := mini(nx,ceili((hi.x+EDGE)/dx))
    for j in range(maxi(0,floori((lo.y+EDGE)/dy)),mini(ny,ceili((hi.y+EDGE)/dy))):
        for i in range(start,stop):
            var k := j*nx+i
            var delta := (domain[k]-at)/width
            var t := delta.dot(axial)
            var v := delta.cross(axial)/stretch
            var d := 1.0-t*t-v*v
            if d<=0: continue
            var front := height*minf(sqrt(d),cut+t*skew_v+0.096*v)
            relief[k] = maxf(relief[k],front)
            score[k] += strength*width*d

func _relief() -> void:
    var strength := 0.83 if shape=="lobes" else 0.11
    var clusters := rng.randi_range(5,9)
    for i in clusters:
        var anchor := Vector2(_f(-0.69,0.69),_f(-0.55,0.55))
        var radius := _f(0.18,0.41)
        if i==0:
            anchor *= 0.32
            radius = _f(0.33,0.53)
        var high := radius*_f(0.75,1.24)
        _cap(anchor,radius,high,strength)
        for j in rng.randi_range(5,13):
            var pos := anchor+Vector2.from_angle(_f(0,TAU))*radius*_f(0.57,1.32)
            var r := radius*_f(0.15,0.67)
            _cap(pos,r,_f(0.65,1.25)*r+0.17*high,strength*0.49)
    for i in 155:
        _cap(Vector2(_f(-1,1),_f(-0.87,0.86)),_f(0.043,0.134),_f(0.034,0.14),0.17)
    if shape=="pipes":
        wells.append(Vector4(0.0,0.087,_f(0.221,0.306),_f(0.63,0.89)))
        var count := rng.randi_range(3,5)
        for i in count:
            var p := Vector2.from_angle(phase+(i+_f(-0.19,0.19))*TAU/count)*_f(0.39,0.56)
            wells.append(Vector4(p.x,p.y,_f(0.126,0.209),_f(0.31,0.64)))
    if shape=="breccia" and share.kind=="compact":
        # Very narrow veins can isolate every exposed fragment from
        # its neighbours. Keep one high shoulder together. It still
        # counts towards the same open area when choosing the level.
        var shoulder := Vector2(frame.x.y,frame.y.y).normalized().rotated(hand*0.52)
        for i in nx*ny:
            var xy := Vector2(ground[i].x,ground[i].y)/span
            var height := shoulder.dot(xy)+0.089*detail[i].y
            score[i] -= 0.192*smoothstep(0.29,0.84,height)
    var samples := PackedFloat32Array()
    for i in nx*ny:
        if limits[i]<0.0: continue
        if shape=="pipes":
            for w in wells:
                var dist := domain[i].distance_to(Vector2(w.x,w.y))
                score[i] = maxf(score[i],0.73-dist/w.z*0.56)
        samples.append(score[i])
    samples.sort()
    var target := clampf(share.open+_f(-0.064,0.064),0.04,0.75)
    var threshold := samples[floori(target*samples.size())]
    var ridge := _f(0.73,1.17)
    var skew_h := _f(-0.42,0.34)
    var ledge := _f(-0.16,0.17)
    var cleave := _f(0.42,0.72)
    var highest := -INF
    for i in nx*ny:
        var p := domain[i]
        var r := p.length()
        var a := detail[i].x
        var b := detail[i].y
        var c := detail[i].z
        var h := relief[i]
        var depth := 0.0
        var cut := 0.0
        var seed_h := score[i]-threshold
        score[i] = seed_h
        var f := smoothstep(-0.063,0.207,seed_h)
        match shape:
            "breccia":
                var middle := 0.5+0.5*cos(p.x*3.4+phase)
                var island := smoothstep(0.011,0.141,seed_h)
                var cap := 0.111+0.185*island+0.095*middle+0.29*h
                var cover := cap+0.08*p.x*hand-0.13*p.y-ground[i].z
                var front := 0.15+0.74*h+0.087*a+0.044*b+0.14*island
                cut = smoothstep(0.002,0.094,front-cover)
                depth = maxf(0.085,minf(front,cover))*(1.0+0.23*island)
                f = smoothstep(-0.078,0.089,seed_h)
            "seam":
                var edge := absf(p.y-0.17*p.x+0.133*sin(3.9*p.x+phase))
                var plate := minf(0.47-0.62*edge+0.14*a,0.32-0.14*p.x*hand+0.043*b)
                depth = 0.022+0.19*h+maxf(0.0,plate)+0.09*smoothstep(-0.09,-0.05,p.x+0.59*p.y+0.16*b)
                cut = smoothstep(0.036,0.16,0.47-0.62*edge+0.14*a-plate)
            "pocket":
                var radial := (p*Vector2(1.0,1.23)).length()
                var crest := maxf(0.0,1.0-absf(radial-0.53+0.084*b)*3.9)
                depth = 0.068+0.93*h+sqrt(crest)*(0.17+0.22*p.y+0.089*a)
            "scarp":
                var line := p.y+0.29*p.x*hand-0.094*a
                var fault := smoothstep(ledge-0.078,ledge+0.021,line)
                var crown := minf(0.72+0.24*p.x*hand+0.19*b,0.89-0.51*absf(p.x)+0.083*a)
                depth = 0.098+0.56*h+fault*crown*0.61+0.083*floorf(1.78+1.91*line+0.38*b)
                cut = fault*smoothstep(-0.091,0.39,line)
            "spindle":
                var turn := hand*atan2(p.y,p.x)-12.7*r+phase
                var rise := 0.5+0.5*cos(turn+0.82)
                rise = lerpf(0.87,rise,smoothstep(0.011,0.154,r))
                depth = 0.065+0.27*h+(0.26+0.35*r)*rise*rise+0.13*r
            "pipes":
                depth = 0.052+0.33*h
                for w in wells:
                    var delta := p-Vector2(w.x,w.y)
                    var distance := delta.length()/w.z
                    var lip := smoothstep(0.34,0.685,distance)*(1.0-smoothstep(0.84,1.31,distance))
                    depth = maxf(depth,w.w*lip*(1.0+0.18*a+0.079*b+delta.y*0.51))
            _:
                depth = 0.076+1.22*h+0.072*a+0.075*b
                var plane := cleave+skew_h*p.x-0.32*p.y-ground[i].z
                cut = smoothstep(0.0,0.058,depth-plane)
                depth = minf(depth,maxf(0.13,plane))
        depth = maxf(0.018,0.039+ridge*depth*(0.14+0.86*f)+0.018*c)
        if tiny: depth = 0.054+0.74*depth
        var point := ground[i]+Vector3.BACK*depth
        face.append(point)
        shade.append(Color(1.0,clampf(h*1.9,0,1),cut,0.0))
        var quality := point.z+seed_h*0.35-0.21*r
        if minf(limits[i],seed_h)>0.035 and quality>highest:
            highest = quality
            peak = point

# Adjacent accretions coalesce before weathering. Filter the upper
# profile alone, leaving both the support plane and the cut rim intact.
func _settle() -> void:
    var h := PackedFloat32Array()
    var tmp := PackedFloat32Array()
    for p in face: h.append(p.z)
    tmp = h.duplicate()
    var radius := 1 if tiny or shape=="pipes" else 2
    for step_v: int in [1,radius,1]:
        for i in range(step_v,nx*ny-step_v):
            tmp[i] = 0.25*(h[i-step_v]+h[i+step_v])+0.5*h[i]
        var stride := nx*step_v
        for i in range(stride,nx*ny-stride):
            h[i] = 0.25*(tmp[i-stride]+tmp[i+stride])+0.5*tmp[i]
    for i in h.size():
        var low := ground[i].z+0.013
        face[i].z = maxf(low,lerpf(h[i],face[i].z,0.031)+0.006*detail[i].z)

# Last generation of cauliflower-like accretions. Their lower halves
# disappear into the older rind. Offset cuts leave flat islands among
# rounded shoulders, all represented in the same refraction field.
func _encrust() -> void:
    if shape in ["lobes","pocket","scarp"]:
        var caps := PackedFloat32Array()
        caps.resize(face.size())
        var count := 12 if shape=="lobes" else (7 if shape=="pocket" else 4)
        var broad := _f(0.74,1.19)
        var knobs := not tiny and (shape=="lobes" or (shape=="pocket" and broad>0.96))
        if knobs: count += 5
        var granular := shape=="lobes" and broad<0.99 and not tiny
        if granular: count = 33
        for i in count:
            var seed_i := 0
            var best := -INF
            for attempt in 42:
                var k := rng.randi_range(0,nx*ny-1)
                if minf(score[k],limits[k])<0.042: continue
                var value := _f(-0.15,0.12)+0.4*face[k].z-0.8*caps[k]
                if value>best:
                    best = value
                    seed_i = k
            if seed_i==0: continue
            var hub := domain[seed_i]
            var radius := broad*_f(0.124,0.256) if knobs else broad*_f(0.093,0.218)
            if granular: radius = _f(0.098,0.19)
            for j in rng.randi_range(4,9) if granular else rng.randi_range(7,21):
                var u := Vector2.from_angle(_f(-PI,PI))
                var q := hub+u*radius*_f(0.51,1.96) if j>0 else hub
                var r := radius*_f(0.23,0.86) if j>0 else radius
                var height := _f(0.74,1.16)*r
                var cut := _f(0.69,1.4)
                if granular:
                    height *= 1.33
                    cut = maxf(cut,1.03)
                var crown := 0.0
                if knobs:
                    # The new front grows around a point in the preceding
                    # rind. Measuring the cap relative to that point keeps
                    # a sphere round even across a sloping earlier ridge.
                    var x := clampi(roundi((q.x+center.x+EDGE)/dx),0,nx-1)
                    var y := clampi(roundi((q.y+center.y+EDGE)/dy),0,ny-1)
                    if minf(score[nx*y+x],limits[nx*y+x])<0.015: continue
                    crown = face[y*nx+x].z-height*(0.059 if granular else 0.18)
                var lo := q+center-Vector2.ONE*(r+0.071)
                var hi := q+center+Vector2.ONE*(r+0.071)
                var start := maxi(0,floori((lo.x+EDGE)/dx))
                var stop := mini(nx,ceili((hi.x+EDGE)/dx))
                for row in range(maxi(0,floori((lo.y+EDGE)/dy)),mini(ny,ceili((hi.y+EDGE)/dy))):
                    for col in range(start,stop):
                        var idx := row*nx+col
                        var warped := domain[idx].lerp(Vector2(col*dx-EDGE,row*dy-EDGE)-center,0.89 if knobs else 0.73)
                        var delta := (warped-q)/r
                        var d := 1.0-delta.length_squared()
                        if d<=0.0: continue
                        var front := minf(sqrt(d),cut+0.21*delta.dot(u))
                        var cap := maxf(0.0,front-0.14)*height
                        if knobs:
                            cap = minf(crown+height*front-face[idx].z,cap*1.63)
                        caps[idx] = maxf(caps[idx],cap)
        for i in range(nx+1,face.size()-nx-1):
            var cap := caps[i]*0.79+0.0525*(caps[i+nx]+caps[i-nx]+caps[i+1]+caps[i-1])
            face[i].z += cap
            shade[i].g = clampf(shade[i].g+3.4*cap,0.0,1.0)
    # Sink the roots into the split, feathering to the surrounding rock
    # along some shores and preserving abrupt ledges on a fresh break.
    var highest := -INF
    for i in face.size():
        var p := face[i]
        var t := score[i]
        var a := detail[i]
        var margin := smoothstep(-0.06,0.083,t)
        var dissolve := clampf(0.77+0.69*a.x+0.45*a.y,0.0,1.0)
        var ground_z := ground[i].z
        var under := minf(ground_z-heel[i].z-0.088,0.095*margin)
        if not tiny: ground[i].z -= maxf(0.0,under)
        var depth := p.z-ground_z
        var taper := smoothstep(-0.024,0.102,t)
        if shape=="spindle":
            # The score varies much more rapidly across the spiral than
            # along a seam. The falling edge rolls back into the stone.
            taper = smoothstep(-0.063,0.314,t)
            dissolve = maxf(dissolve,0.83)
            depth *= 0.36+0.64*smoothstep(-0.047,0.12,limits[i])
        elif tiny:
            # A small secondary crust grows out of the other host.
            # Roll its lip down along the outline as well as at gaps
            # between the lobes. Retain the occasional chipped edge.
            var rim := minf(t,limits[i])
            taper = smoothstep(-0.053,0.176+0.052*a.y,rim)
            dissolve = clampf(0.94+0.32*a.x+0.26*a.y,0.67,1.0)
        elif shape=="lobes":
            taper = smoothstep(-0.044,0.167,t)
            dissolve = maxf(dissolve,0.66)
        p.z = ground_z+lerpf(depth,depth*taper,dissolve)
        p.z = maxf(p.z,ground[i].z+0.009)
        face[i] = p
        var quality := p.z+0.25*t-0.16*domain[i].length()
        if minf(limits[i],t)>0.045 and quality>highest:
            highest = quality
            peak = p

# Approximate the visible sky over a dip in the crust. Opposite pairs
# cancel a planar slope. A narrow ravine needs less fill than a shoulder.
func _shade_depth() -> void:
    var h := PackedFloat32Array()
    for i in nx*ny:
        h.append(face[i].z if score[i]>=0 and limits[i]>=0 else ground[i].z)
    var near := 1 if tiny else 3
    var far := 4 if tiny else 9
    var v := nx*near
    var w := nx*far
    for i in range(w,nx*ny-w):
        if score[i]<-0.085 or limits[i]<-0.06: continue
        var here := h[i]
        var small := (h[i-v]+h[i+v]+h[i-near]+h[i+near])*0.25-here
        var broad := (h[i-w]+h[i+w]+h[i-far]+h[i+far])*0.25-here
        var mean := small*0.68+broad*0.32
        shade[i].r = clampf(0.84-mean*5.8,0.12,1.0)

# Every grade advances the same fractures. Recessed shelves expose the
# older rind first, then whole flakes detach down to the host plane.
func _weather() -> void:
    var impact := Vector2(peak.x,peak.y)
    var axis := Vector2.from_angle(_f(-0.96,0.93))
    var at := _f(-0.063,0.059)
    var slope_v := _f(-0.38,0.46)
    var level_data := PackedFloat32Array()
    level_data.resize(nx*ny*4)
    for i in nx*ny:
        var g := ground[i]
        var f := face[i]
        if age>0:
            var delta := Vector2(f.x,f.y)-impact
            var u := delta.dot(axis)
            var v := delta.cross(axis)-at
            var z := detail[i]
            var split := absf(v+slope_v*u+0.068*z.y+0.029*z.z)
            var fork := absf(v-0.52*u-0.046+0.035*z.x-0.021*z.z)
            var w := 0.005+0.009*age+0.016*z.y
            var strike := maxf(w-split,w*0.76-fork-0.11*maxf(0,-u))
            var notch := minf(strike,0.23+0.27*age-absf(u))
            var flake := (delta-Vector2(0.09,-0.013)).length()
            flake -= 0.086*z.y+0.044*z.z+0.056*z.x
            var loss := maxf(notch,0.088*age-0.11-flake)
            loss = maxf(loss,0.16*age-0.37-limits[i]+0.066*z.x)
            var crack := smoothstep(-0.037,0.038,loss)
            var depth := f.z-g.z
            f.z -= crack*depth*[0.0,0.29,0.72,0.93][age]
            shade[i].a = smoothstep(-0.071,-0.01,loss)
            if age>1: score[i] = minf(score[i],(0.038-0.009*age-loss)*4.0)
            face[i] = f
        level_data[4*i] = g.z
        level_data[4*i+1] = f.z
        level_data[4*i+2] = minf(limits[i],score[i])
        level_data[4*i+3] = limits[i]
    level = Image.create_from_data(nx,ny,false,Image.FORMAT_RGBAF,level_data.to_byte_array())
    level.convert(Image.FORMAT_RGBAH)
    heights = ImageTexture.create_from_image(level)

func _cross(a: int,b: int,field: PackedFloat32Array) -> int:
    var key := (mini(a,b)<<32)|maxi(a,b)
    if cuts.has(key): return cuts[key]
    var t := clampf(field[a]/(field[a]-field[b]),0.001,0.999)
    var id := ground.size()
    ground.append(ground[a].lerp(ground[b],t))
    heel.append(heel[a].lerp(heel[b],t))
    face.append(face[a].lerp(face[b],t))
    shade.append(shade[a].lerp(shade[b],t))
    score.append(lerpf(score[a],score[b],t))
    limits.append(lerpf(limits[a],limits[b],t))
    cuts[key] = id
    return id

func _triangle(out: PackedInt32Array, rim: Dictionary, a: int,b: int,c: int) -> void:
    out.append(a)
    out.append(b)
    out.append(c)
    # Opposite oriented edges cancel. Only the actual outline will get
    # a wall, including the edges shared by the rock and its coating.
    if not rim.erase((b<<32)|a): rim[(a<<32)|b] = true
    if not rim.erase((c<<32)|b): rim[(b<<32)|c] = true
    if not rim.erase((a<<32)|c): rim[(c<<32)|a] = true

func _slice(out: PackedInt32Array, rim: Dictionary, mask: PackedFloat32Array,
        a: int,b: int,c: int) -> void:
    var x := mask[a]>=0.0
    var y := mask[b]>=0.0
    var z := mask[c]>=0.0
    if x==y and y==z:
        if x: _triangle(out,rim,a,b,c)
        return
    # Rotate to put the lone vertex first, preserving orientation.
    if x==y:
        var tmp := c
        c = b
        b = a
        a = tmp
    elif x==z:
        var tmp := a
        a = b
        b = c
        c = tmp
    var u := _cross(a,b,mask)
    var v := _cross(c,a,mask)
    if mask[a]>=0.0:
        _triangle(out,rim,a,u,v)
    else:
        _triangle(out,rim,u,b,c)
        _triangle(out,rim,c,v,u)

func _clip() -> void:
    for row in ny-1:
        for col in nx-1:
            var i := row*nx+col
            if (row+col)%2==0:
                _slice(rock_tris,rock_rim,limits,i,i+1,i+nx+1)
                _slice(rock_tris,rock_rim,limits,i,i+nx+1,i+nx)
            else:
                _slice(rock_tris,rock_rim,limits,i,i+1,i+nx)
                _slice(rock_tris,rock_rim,limits,i+1,i+nx+1,i+nx)
    cuts.clear()
    for i in range(0,rock_tris.size(),3):
        _slice(blue_tris,blue_rim,score,rock_tris[i],rock_tris[i+1],rock_tris[i+2])
    cuts.clear()
    opened = 1.0-_area(blue_tris)/_area(rock_tris)

func _area(tris: PackedInt32Array) -> float:
    var total := 0.0
    for i in range(0,tris.size(),3):
        var a := ground[tris[i]]
        var b := ground[tris[i+1]]
        var c := ground[tris[i+2]]
        total += (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
    return total*0.5

# Keep abrupt, high-angle breaks and round only intact shoulders.
func _surface(batch: Batch, tris: PackedInt32Array, points: PackedVector3Array,
        reverse: bool, ore: bool) -> void:
    var normals := PackedVector3Array()
    normals.resize(points.size())
    var face_n := PackedVector3Array()
    var sign_n := -1.0 if reverse else 1.0
    var buried := ore and reverse
    for i in range(0,tris.size(),3):
        var a := tris[i]
        var b := tris[i+1]
        var c := tris[i+2]
        var cross := (points[b]-points[a]).cross(points[c]-points[a])*sign_n
        var n := cross.normalized()
        if n.length_squared()<0.5: n = frame.z*sign_n
        face_n.append(n)
        if buried: continue
        normals[a] += cross
        normals[b] += cross
        normals[c] += cross
    if not buried:
        for i in normals.size(): normals[i] = normals[i].normalized()
    var tone := Color(0.7,0.0,0.9 if reverse else 0.0,0.0)
    var uv := Vector2(0,-1)
    var j := 0
    for n in face_n:
        for corner in 3:
            var id := tris[j+(corner if reverse or corner==0 else 3-corner)]
            var sn := n
            if not buried:
                var blend := smoothstep(0.51,0.93,n.dot(normals[id]))
                sn = n.lerp(normals[id],blend*(0.90 if ore else 0.38)).normalized()
            if ore:
                uv.x = face[id].z-ground[id].z
                uv.y = 0.0 if reverse else 1.0
                tone = shade[id]
            batch.vertex(points[id],sn,tone,uv)
        j += 3

func _border(id: int) -> PackedVector3Array:
    var line := PackedVector3Array()
    var root := ground[id]
    var foot := heel[id]
    var radial := Vector2(root.x,root.y).normalized()
    var heel_cut := 0.55+0.19*joint.dot(radial)
    for i in 10:
        var t := i/9.0
        # Share the exact heel vertex. Lerp at t=1 can lose a bit.
        var p := foot if i==9 else root.lerp(foot,t)
        if i>0 and i<9:
            var j := strata.get_noise_3dv(p)
            var k := grit.get_noise_3dv(p)
            var split := 1.0-smoothstep(0.012,0.124,absf(t-heel_cut+0.12*j))
            var gain := sin(PI*t)*(0.049+0.073*j+0.022*k-0.071*split)
            p += Vector3(radial.x,radial.y,0.32*k)*gain
        line.append(frame*p)
    return line

func _flank(batch: Batch, a: Vector3,b: Vector3,c: Vector3, tone: Color, ua: Vector2,
        ub: Vector2,uc: Vector2) -> void:
    var n := (c-a).cross(b-a).normalized()
    if n.length_squared()<0.5: n = frame.z
    batch.vertex(a,n,tone,ua)
    batch.vertex(b,n,tone,ub)
    batch.vertex(c,n,tone,uc)

func _meshes(include_host := true) -> void:
    var to_root := Transform3D(frame,Vector3.ZERO)
    var cap := to_root*face
    var floor_v := to_root*ground
    if not tiny and include_host:
        # A flake may take the highest point with it. The physical unit
        # of length for the remaining material must not grow as a result.
        intact_cap = AABB(cap[blue_tris[0]],Vector3.ZERO)
        for id in blue_tris:
            intact_cap = intact_cap.expand(cap[id])
        _surface(rock,rock_tris,floor_v,false,false)
        _surface(rock,rock_tris,to_root*heel,true,false)
        var edges := {}
        for edge: int in rock_rim:
            var a := edge>>32
            var b := edge&0xffffffff
            if not edges.has(a): edges[a] = _border(a)
            if not edges.has(b): edges[b] = _border(b)
            var p: PackedVector3Array = edges[a]
            var q: PackedVector3Array = edges[b]
            for i in range(1,p.size()):
                var tone := Color(0.7,1.0,i/9.0,0.0)
                _flank(rock,p[i-1],q[i-1],q[i],tone,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
                _flank(rock,q[i],p[i],p[i-1],tone,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO)
    _surface(blue,blue_tris,cap,false,true)
    ore_end = blue.positions.size()
    _surface(blue,blue_tris,floor_v,true,true)
    for edge: int in blue_rim:
        var a := edge>>32
        var b := edge&0xffffffff
        var u := Vector2(face[a].z-ground[a].z,-1)
        var v := Vector2(face[b].z-ground[b].z,-1)
        var lo := Vector2(u.x,-2)
        var hi := Vector2(v.x,-2)
        var tone := Color(0.69,shade[a].g,1.0,shade[a].a)
        _flank(blue,cap[a],cap[b],floor_v[b],tone,u,v,hi)
        _flank(blue,floor_v[b],floor_v[a],cap[a],tone,hi,lo,u)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("strata",frame.transposed())
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("ore",ORE)
    mat.set_shader_parameter("rind",RIND)
    mat.set_shader_parameter("heights",heights)
    mat.set_shader_parameter("map_scale",Vector2(1.0-1.0/nx,1.0-1.0/ny)/(span*2.0*EDGE))
    mat.set_shader_parameter("joint",joint)
    mat.set_shader_parameter("stone",STONE)
