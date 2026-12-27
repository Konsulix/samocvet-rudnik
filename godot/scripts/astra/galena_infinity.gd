## Three generations of communicating cubic windows in a fractured
## crystal. The cuts share a lattice, but not a width, a depth or a rim.
## Only the connected shell is emitted, with no overlapping internal faces.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const Section := preload("res://scripts/astra/galena_section.gd")
const AXIS := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const N := 27
const ROW := N+2
const PLANE := ROW*ROW
const STEP := [1,ROW,PLANE]
const START := PLANE+ROW+1
const NEIGHBOURS := [1,-1,ROW,-ROW,PLANE,-PLANE]

var rng := RandomNumberGenerator.new()
var mesh: Surface
var crystal: Crystal
var marks: Array[PackedFloat32Array] = []
var solid := PackedByteArray()
var bevels: Array[Plane] = []

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _grid() -> void:
    for axis in 3:
        var cut := PackedFloat32Array([-1.,1.])
        for depth in 3:
            var split := PackedFloat32Array()
            for j in range(1,cut.size()):
                var size := f(.308,.404) if depth==0 else f(.203,.475)
                var offset := .5 + f(-.21,.21)*(1.-size)
                split.append(cut[j-1])
                split.append(lerpf(cut[j-1],cut[j],offset-size*.5))
                split.append(lerpf(cut[j-1],cut[j],offset+size*.5))
            split.append(1.)
            cut = split
        marks.append(cut)
    solid.resize(PLANE*ROW)
    for z in N:
        for y in N:
            var at := START+y*ROW+z*PLANE
            for x in N: solid[at+x] = 1

# x,y describe the window on the face. z is its depth along the shaft.
func _cut(axis: int, x: int, y: int, w: int, h: int, z: int, end: int) -> void:
    var sx: int = STEP[(axis+1)%3]
    var sy: int = STEP[(axis+2)%3]
    var sz: int = STEP[axis]
    var left := maxi(x,0)
    var right := mini(x+w,N)
    for k in range(maxi(z,0),mini(N,end)):
        var at := START+k*sz
        for j in range(maxi(y,0),mini(y+h,N)):
            var line := at+j*sy
            for i in range(left,right): solid[line+i*sx] = 0

func _windows(axis: int) -> void:
    # Preserve the three main lines of sight. A different recession on
    # each side exposes a succession of failed growth fronts in the throat.
    _cut(axis,9,9,9,9,0,N)
    for i in 2:
        for j in 4:
            var depth := rng.randi_range(2,7)
            var lo := rng.randi_range(6,10)
            var hi := rng.randi_range(15,21)
            var thick := rng.randi_range(1,3)
            for k in thick:
                var edge := 8-k if j<2 else 18+k
                var start := 0 if i==0 else N-depth
                var stop := depth if i==0 else N
                if j%2==0: _cut(axis,edge,lo,1,hi-lo,start,stop)
                else: _cut(axis,lo,edge,hi-lo,1,start,stop)
                depth = maxi(1,depth-rng.randi_range(1,4))
                lo += rng.randi_range(0,2)
                hi -= rng.randi_range(0,1)
    # Part of the younger set healed. Others merged with their neighbours
    # or open to a side passage only after crossing the first shelf.
    for row in 3:
        for col in 3:
            if row==1 and col==1: continue
            if rng.randf()<.23: continue
            var x := 9*col+rng.randi_range(2,4)
            var y := 9*row+rng.randi_range(2,4)
            var w := rng.randi_range(2,4)
            var h := rng.randi_range(2,4)
            _cut(axis,x,y,w,h,0,N)
            for i in 2:
                var lip := rng.randi_range(1,3)
                _cut(axis,x-rng.randi_range(0,1),y-rng.randi_range(0,2),
                    w+rng.randi_range(0,2),h+rng.randi_range(0,2),
                    0 if i==0 else N-lip,lip if i==0 else N)
    # The smallest tunnels concentrate in families on one side of a ledge.
    for j in 9:
        var chance := f(.025,.205)
        for i in 9:
            if rng.randf()>chance: continue
            var dx := 3*i+1
            var dy := 3*j+1
            _cut(axis,dx,dy,1,1,0,N)
            if rng.randf()<.38: _cut(axis,dx,dy,1,2,N-rng.randi_range(1,7),N)
    # Let neighbouring blocks end at different levels. These are cuts
    # in the volume, so a shelf broken off carries its small windows away.
    for i in 2:
        for k in rng.randi_range(4,8):
            var depth := rng.randi_range(1,2)
            _cut(axis,rng.randi_range(-5,24),rng.randi_range(-5,24),
                rng.randi_range(3,15),rng.randi_range(3,13),
                0 if i==0 else N-depth,depth if i==0 else N)

func _fracture(corner: int, length: int, width: int, deep: int) -> void:
    # En echelon cleavage. The longest cut runs out along an edge,
    # progressively thinning and exposing the small passages from within.
    for j in rng.randi_range(3,6):
        _cut(2,N-length if corner&1 else 0,N-width if corner&2 else 0,
            length,width,N-deep if corner&4 else 0,N if corner&4 else deep)
        length = mini(N-3,length+rng.randi_range(1,4))
        width = maxi(1,width-rng.randi_range(1,4))
        deep = maxi(1,deep-rng.randi_range(1,3))

# Remove cells entirely lost to a diagonal cut before the flood fill.
# Otherwise a hidden link outside the final envelope can support a fleck
# in mid-air at the mouth of a window.
func _erode(n: Vector3, limit: float) -> void:
    for x in N:
        var dx := marks[0][x+int(n.x<0)]*n.x
        if dx+2.<limit: continue
        for y in N:
            var xy := dx+marks[1][y+int(n.y<0)]*n.y
            if xy+1.<limit: continue
            for z in N:
                if xy+marks[2][z+int(n.z<0)]*n.z>=limit:
                    solid[START+x+y*ROW+z*PLANE] = 0

func _connected() -> void:
    var largest := PackedInt32Array()
    for start in solid.size():
        if solid[start]!=1: continue
        var piece := PackedInt32Array([start])
        solid[start] = 0
        var next := 0
        while next<piece.size():
            var p := piece[next]
            next += 1
            for offset: int in NEIGHBOURS:
                var k := p+offset
                if solid[k]:
                    piece.append(k)
                    solid[k] = 0
        if piece.size()>largest.size(): largest = piece
    for i in largest: solid[i] = 1

func _pane(axis: int, side: int, depth: int, left: int, low: int, width: int, height: int) -> void:
    var j := (axis+1)%3
    var k := (axis+2)%3
    var p := Vector3.ZERO
    p[axis] = marks[axis][depth]
    p[j] = marks[j][left]
    p[k] = marks[k][low]
    var u: Vector3 = AXIS[j]*(marks[j][left+width]-p[j])
    var v: Vector3 = AXIS[k]*(marks[k][low+height]-p[k])
    var n: Vector3 = AXIS[axis]*side
    var outer := p[axis]*side
    var exposure := .71+.29*smoothstep(-.16,.85,outer)
    var phase := fposmod(crystal.phase+n.dot(Vector3(.19,.26,.45))+outer*1.86,1.)
    var kind := .0 if outer>.87 else (.34 if outer>.62 else .725)
    var tint := Color(phase,crystal.wear,kind,exposure)
    var face := PackedVector3Array([p,p+u,p+u+v,p+v])
    var middle := p+.5*(u+v)
    var radius := .5*(u[j]+v[k])
    for cut in bevels:
        if cut.normal.dot(middle)+radius<=cut.d: continue
        face = Section.clip(face,cut.normal,cut.d)
        if face.size()<3: return
    mesh.patch(face,n,tint)

# Dissolution cuts the corner along {111}, exposing a single triangular
# mirror. Clip that mirror to occupied cells so even the fine passages
# continue through the bevel. The eight cuts are mutually disjoint.
func _bevel(n: Vector3, width: float) -> void:
    var cut := PackedVector3Array([n-n*Vector3.RIGHT*width,n-n*Vector3.UP*width,n-n*Vector3.BACK*width])
    var phase := fposmod(crystal.phase+n.dot(Vector3(.19,.26,.45)),1.)
    var tint := Color(phase,crystal.wear,.104,1.)
    var limit := 3.-width
    for x in N:
        var end_x := marks[0][x+int(n.x>0)]*n.x
        if end_x+2.<=limit: continue
        var px := Section.clip(cut,Vector3.RIGHT,marks[0][x+1])
        px = Section.clip(px,Vector3.LEFT,-marks[0][x])
        for y in N:
            var end_y := marks[1][y+int(n.y>0)]*n.y
            if end_x+end_y+1.<=limit: continue
            var py := Section.clip(px,Vector3.UP,marks[1][y+1])
            py = Section.clip(py,Vector3.DOWN,-marks[1][y])
            for z in N:
                if not solid[START+x+y*ROW+z*PLANE]: continue
                if end_x+end_y+marks[2][z+int(n.z>0)]*n.z<=limit: continue
                var polygon := Section.clip(py,Vector3.BACK,marks[2][z+1])
                polygon = Section.clip(polygon,Vector3.FORWARD,-marks[2][z])
                if polygon.size()>=3: mesh.patch(polygon,n,tint)

func _shell(axis: int) -> void:
    # A rectangle may span many cells. Coplanar parts share their
    # finish and tangent across T-junctions for uninterrupted reflections.
    var sx: int = STEP[(axis+1)%3]
    var sy: int = STEP[(axis+2)%3]
    var sz: int = STEP[axis]
    var mask := PackedInt32Array()
    mask.resize(N*N)
    for depth in N+1:
        var at := START+depth*sz
        var seen := false
        for y in N:
            var p := at+y*sy
            for x in N:
                var k := p+x*sx
                var diff := solid[k-sz]-solid[k]
                mask[y*N+x] = diff
                if diff: seen = true
        if not seen: continue
        for y in N:
            for x in N:
                var k := y*N+x
                var side := mask[k]
                if not side: continue
                var w := 1
                while x+w<N and mask[k+w]==side: w += 1
                var h := 0
                while y+h<N:
                    var scan := k+h*N
                    var run := 0
                    while run<w and mask[scan+run]==side: run += 1
                    if run<w: break
                    for i in w: mask[scan+i] = 0
                    h += 1
                _pane(axis,side,depth,x,y,w,h)

func grow(seed_v: int, shape: Crystal, surface: Surface) -> void:
    crystal = shape
    mesh = surface
    rng.seed = seed_v ^ 0x11a5b74d
    mesh.place(crystal.origin,crystal.axes,crystal.extent,crystal.body)
    _grid()
    for k in 3: _windows(k)
    var broken := rng.randi_range(6,7)
    _fracture(broken,rng.randi_range(6,12),rng.randi_range(6,11),rng.randi_range(5,10))
    for corner in 8:
        if corner==broken or rng.randf()<.41: continue
        _fracture(corner,rng.randi_range(1,7),rng.randi_range(2,5),rng.randi_range(2,7))
    var before_impact := rng.state
    if crystal.damage:
        # Each successive state includes the previous missing volumes.
        _fracture(broken^1,6,5,4)
        if crystal.damage>=2: _fracture(broken^1,10,10,11)
        if crystal.damage>=3:
            _cut(2,0,18,N,9,0,N)
            _cut(2,0,15,N,3,12,N)
    rng.state = before_impact
    # Stronger dissolution on alternating corners leaves broad {111}
    # mirrors between the crowded lips of the younger windows. Adjacent
    # widths always add to less than two, even across a broken corner.
    for i in 8:
        var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        var deep := i in [0,3,5,6]
        if broken==6: deep = not deep
        var limit := 3.-(f(.807,1.314) if deep else f(.195,.628))
        bevels.append(Plane(n,limit))
        _erode(n,limit)
    _connected()
    for cut in bevels: _bevel(cut.normal,3.-cut.d)
    for k in 3: _shell(k)
