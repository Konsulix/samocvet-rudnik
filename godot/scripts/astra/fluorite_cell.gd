## Intersection of {100} cube faces, {111} octahedral cleavage and narrow {110}
## bevels. The same half-side, rotation and truncation go to the ray shader.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
var coat: Facets
const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
var center: Vector3
var basis: Basis
var size: float
var cut: float
var tone: float
var edge: float
var grade := 1.0
var wear := 0.5
# Eight independent {111} distances. The order matches diagonal() in the
# ray shader, so an oblique exit sees the same broken corner as the mesh.
const CROSS := [Vector3(-1,1,1), Vector3(1,-1,1), Vector3(1,1,-1), Vector3.ONE]
var high_cut: Vector4
var low_cut: Vector4
var worn := false
var breaks := PackedVector3Array()
var fresh_start := -1
var faults := PackedVector3Array()
var limits := PackedFloat32Array()

# Cross sections of the four concentric open terraces in units of the
# half-side. The inclined risers catch a little light even straight on.
const STEPS := 4
const MOUTH := 0.81
const RUN := 0.166
const DROP := 0.127
const BATTER := 0.32
const OPEN := [Vector3.BACK,Vector3.UP,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]
var hopper := false

# Subtract a tapered square well from an arbitrary face. Chips and broken
# corners can cross a lip, so even their little faces must be cut here.
func _radius(level: int) -> float:
    return MOUTH-level*(RUN+0.023*(tone-0.5))+0.018*sin(tone*25.8+level*4.1)

func _excavate(parts: Array[PackedVector3Array], axis: Vector3,
        u: Vector3, v: Vector3, level: int) -> Array[PackedVector3Array]:
    var top := 1.0-level*DROP
    var lip := _radius(level)-BATTER*top
    var side := BATTER*axis
    var bounds := [u-side,-u-side,v-side,-v-side,-axis]
    var out: Array[PackedVector3Array] = []
    for poly in parts:
        var rest := poly
        var clips: Array[PackedVector3Array] = []
        for i in 5:
            var plane: Vector3 = bounds[i]
            var h := lip if i < 4 else DROP-top
            var next := _slice(rest,plane,h)
            if next.size() < 3:
                clips = [poly]
                break
            var keep := _slice(rest,-plane,-h)
            if keep.size() >= 3:
                clips.append(keep)
            rest = next
        out.append_array(clips)
    return out

func _rim_parts(poly: PackedVector3Array) -> Array[PackedVector3Array]:
    var parts: Array[PackedVector3Array] = [poly]
    for axis: Vector3 in OPEN:
        var peak := -1.0
        for p in poly:
            peak = maxf(peak,p.dot(axis))
        if peak <= 1.0-DROP*STEPS: continue
        var u := Vector3.RIGHT if axis.x == 0 else Vector3.UP
        for step in STEPS:
            if peak <= 1.0-DROP*(step+1): continue
            parts = _excavate(parts,axis,u,axis.cross(u),step)
            if parts.is_empty(): return parts
    return parts

func _fan(batch: Batch, poly: PackedVector3Array, n: Vector3, tint: Color, uv: Vector2) -> void:
    if coat: coat.add(poly,n)
    # A radius in UV2 encloses its square in face area.
    if uv.x<10 and tint.b<0.8:
        var center_of_face := Vector3.ZERO
        for p in poly: center_of_face += p
        center_of_face /= poly.size()
        for k in poly.size():
            batch.local_tri(center_of_face,poly[k-1],poly[k],n,tint,uv)
    else:
        for k in range(2,poly.size()):
            batch.local_tri(poly[0],poly[k-1],poly[k],n,tint,uv)

# Only the oblique corner cuts and the chips can reach into these stairs.
func _inset(batch: Batch, poly: PackedVector3Array, n: Vector3, kind: float,
        uv: Vector2, axis: Vector3, rim: float = 0.31) -> void:
    for j in 4:
        var cross_n: Vector3 = CROSS[j]
        if cross_n.dot(axis) > 0.0:
            poly = _slice(poly,cross_n,high_cut[j])
        else:
            poly = _slice(poly,-cross_n,low_cut[j])
        if poly.size() < 3: return
    var attr := Color(tone,grade,kind,rim)
    for piece in _facets(poly,-1):
        _fan(batch,piece,n,attr,uv)

func _stairs(batch: Batch, uv: Vector2) -> void:
    for axis: Vector3 in OPEN:
        var u := Vector3.RIGHT if axis.x == 0 else Vector3.UP
        var v := axis.cross(u)
        for k in STEPS:
            var a := axis*(1.0-DROP*k)
            var b := a-axis*DROP
            var r := _radius(k)
            var s := r-DROP*BATTER
            var t := _radius(k+1) if k+1 < STEPS else 0.0
            for side: Vector3 in [u,v,-u,-v]:
                var tangent := axis.cross(side)
                var left := side-tangent
                var right := side+tangent
                _inset(batch,PackedVector3Array([a+left*r,a+right*r,b+right*s,b+left*s]),
                        (BATTER*axis-side).normalized(),0.18,uv,axis)
                _inset(batch,PackedVector3Array([b+left*s,b+right*s,b+right*t,b+left*t]),
                        axis,0.64 if t>0.0 else 0.79,uv,axis,t)

func _init(at: Vector3, axes: Basis, r: float, limit: float, dye: float, bevel: float) -> void:
    center = at
    basis = axes.orthonormalized()
    size = r
    cut = limit
    tone = dye
    edge = bevel
    high_cut = Vector4.ONE*cut
    low_cut = high_cut

func cleave(history: RandomNumberGenerator) -> void:
    worn = true
    for i in 4:
        high_cut[i] = _break_limit(history)
        low_cut[i] = _break_limit(history)

func _break_limit(history: RandomNumberGenerator) -> float:
    var fracture := history.randf()
    if cut < 1.5:
        return clampf(cut+(fracture-0.44)*(0.022+0.29*wear),1.008,1.42)
    var loss := (0.08+0.57*wear)*fracture*fracture
    return clampf(lerpf(cut,2.95,0.61)-loss,2.23,2.985)

func _limit(n: Vector3) -> float:
    var order := int(n.length_squared())
    if order == 1: return 1.0
    if order == 2:
        if not worn: return 2.0-edge
        var face := 0.5+0.5*sin(n.dot(Vector3(3.64,7.26,1.25))+tone*56.1)
        return 2.0-edge*(0.19+face*face*(0.87+2.10*wear))
    var side := 1.0 if n.x+n.y+n.z > 0 else -1.0
    var i := CROSS.find(n*side)
    return high_cut[i] if side > 0 else low_cut[i]

# A chip removes the intersection of two outward half spaces. Consecutive
# pairs cut progressively smaller steps along a common edge. On cubes these
# are the two {111} directions meeting the edge, with a small local tilt.
func _chip(history: RandomNumberGenerator, line: Vector3, along: Vector3, crest: float,
        position: float, depth: float) -> void:
    var left := history.randf_range(0.71,1.20)
    var right := history.randf_range(0.69,1.25)
    faults.append(line+along*left)
    faults.append(line-along*right)
    limits.append(crest+position*left-depth)
    limits.append(crest-position*right-depth)

func nick(history: RandomNumberGenerator) -> void:
    if wear < 0.18 or size < 0.19 or history.randf() > 0.53+0.70*wear:
        return
    var best := -INF
    var line := Vector3.ZERO
    var along := Vector3.ZERO
    for axis: int in 3:
        for i in [-1.0,1.0]:
            for j in [-1.0,1.0]:
                var a: Vector3 = AXES[(axis+1)%3]*i
                var b: Vector3 = AXES[(axis+2)%3]*j
                var view := basis*(a+b)
                var score := view.z + 0.49*view.y + history.randf_range(0.0,0.82)
                if score > best:
                    best = score
                    line = a+b
                    along = AXES[axis] if cut > 1.5 else (a-b)*0.63
    var position := history.randf_range(-0.49,0.49)
    var crest := 2.0
    var depth := (0.068+wear*0.25)*history.randf_range(0.71,1.13)
    if cut < 1.5:
        var cross_axis := Vector3.ONE-line.abs()
        crest = 0.5*(_limit(line+cross_axis)+_limit(line-cross_axis))
        position *= 0.59
        depth *= 0.51
    _chip(history,line,along,crest,position,depth)
    var sign_step := -1.0 if position > 0.0 else 1.0
    if wear > 0.34:
        position += sign_step*depth*history.randf_range(0.83,1.29)
        _chip(history,line,along,crest,position,depth*history.randf_range(0.42,0.77))
    if wear > 0.69:
        position += sign_step*depth*0.62
        _chip(history,line,along,crest,position,depth*history.randf_range(0.31,0.54))

# Loading along an upper, forward-facing corner first nicks the two
# adjacent ridges. With more force it takes off the whole {111} corner.
# Each tier keeps the same impact site, independent of natural wear.
func impact(blows: RandomNumberGenerator, stage: int, strike: Vector3) -> void:
    fresh_start = faults.size()
    var direction := basis.transposed()*strike
    var i := direction.abs().max_axis_index()
    var k := direction.abs().min_axis_index()
    if k == i: k = (i+1)%3
    var j := 3-i-k
    var a: Vector3 = AXES[i]*(-1.0 if direction[i]<0.0 else 1.0)
    var b: Vector3 = AXES[j]*(-1.0 if direction[j]<0.0 else 1.0)
    var c: Vector3 = AXES[k]*(-1.0 if direction[k]<0.0 else 1.0)
    var corner := a+b+c
    var loss := blows.randf_range(0.18,0.245)
    if cut < 1.5:
        # The two cleavage planes may have receded by very different
        # amounts. Their mean distance is the crest of the actual ridge.
        var ab := 0.5*(_limit(corner)+_limit(a+b-c))
        var ac := 0.5*(_limit(corner)+_limit(a+c-b))
        _chip(blows,a+b,(a-b)*0.63,ab,0.14,loss*0.59)
        _chip(blows,a+c,(a-c)*0.63,ac,0.31,loss*0.52)
        if stage == 1: return
        var deep := 0.39 if stage == 2 else 0.68
        _chip(blows,a+0.16*b,0.22*c,1.0,0.033,deep)
        _chip(blows,a+0.32*c,0.35*b,1.0,-0.05,deep-0.037)
        if stage == 3:
            _chip(blows,b+0.27*a,0.32*c,1.0,0.042,0.47)
        return
    # Let narrow bevels soften the nick. On a broad, already worn
    # edge, measure the depth from the remaining crystal.
    _chip(blows,a+b,c,minf(2.0,_limit(a+b)+0.034),blows.randf_range(-0.31,0.17),loss)
    _chip(blows,a+c,b,minf(2.0,_limit(a+c)+0.034),blows.randf_range(0.02,0.39),loss*0.86)
    if stage == 1: return
    var limit := blows.randf_range(1.63,1.82) if stage == 2 else blows.randf_range(0.91,1.13)
    _cleave_corner(corner,limit)
    # Smaller steps and an embayment in the freshly exposed face.
    var lip := a*0.79+corner
    _chip(blows,lip,(b-c)*0.69,limit+0.79,0.14,0.32)
    _chip(blows,lip,(b-c)*0.69,limit+0.79,-0.21,0.21)
    # A shell of the same colour came off in a succession of thin plates.
    # A shallow second cut leaves a real step across the cleavage plane.
    faults.append(corner-0.048*b)
    faults.append(c+corner*0.49)
    limits.append(limit-(0.22 if stage == 3 else 0.146))
    limits.append(limit*0.60+0.15)
    if stage == 3:
        _cleave_corner(a+b-c,blows.randf_range(1.38,1.73))
        _chip(blows,corner+b*0.8,(a-c)*0.71,limit+0.8,-0.08,0.47)
        _chip(blows,a-b,c,2.0,-0.23,0.48)

func _cleave_corner(n: Vector3, limit: float) -> void:
    var i := CROSS.find(n)
    if i >= 0:
        high_cut[i] = minf(high_cut[i],limit)
    else:
        i = CROSS.find(-n)
        low_cut[i] = minf(low_cut[i],limit)
    breaks.append(n)

func world(p: Vector3) -> Vector3:
    return center + basis * p * size

# Nominal envelope for scattering the tiny grains on the rock.
func margin(point: Vector3) -> float:
    var p := (basis.transposed() * (point - center)).abs()
    return maxf(maxf(p.x, maxf(p.y, p.z)) - size, (p.x + p.y + p.z - size * cut) * 0.57735027)

# Support of the clipped cube along the given unit direction.
func reach(axis: Vector3) -> float:
    var a := (basis.transposed() * axis).abs()
    var hi := maxf(a.x, maxf(a.y, a.z))
    var lo := minf(a.x, minf(a.y, a.z))
    var mid := a.x + a.y + a.z - hi - lo
    return size * (hi + mid * minf(1.0, cut - 1.0) + lo * maxf(0.0, cut - 2.0))

func surface(direction: Vector3) -> Array[Vector3]:
    var local := basis.transposed() * direction.normalized()
    var w := local.abs()
    var normal := AXES[w.max_axis_index()] as Vector3
    var m := w[w.max_axis_index()]
    normal *= local.sign()
    var axis_normal := normal
    var outer := m
    if cut > 1.5:
        var side := local.sign()
        for axis: Vector3 in AXES:
            var pair := (Vector3.ONE-axis)*side
            if pair.length_squared() < 2.0: continue
            var bevel := local.dot(pair)/_limit(pair)
            if bevel > m:
                m = bevel
                normal = pair.normalized()
    for i in 4:
        var n := CROSS[i] as Vector3
        var extent := n.dot(local)
        var face := extent/high_cut[i] if extent > 0 else -extent/low_cut[i]
        if face > m:
            m = face
            normal = n.normalized()*signf(extent)
    # A ray reaches the removed wedge only after crossing both planes.
    for i in range(0,faults.size(),2):
        var a := local.dot(faults[i])/limits[i]
        var b := local.dot(faults[i+1])/limits[i+1]
        if minf(a,b) > m:
            m = minf(a,b)
            normal = faults[i if a < b else i+1].normalized()
    if hopper and axis_normal != Vector3.DOWN:
        # A fracture may span two steps. Only test the mouths after
        # clipping to the surviving depth, including the riser slope.
        var transverse := (w-axis_normal.abs()*outer)/outer
        var ratio := transverse[transverse.max_axis_index()]
        var depth := outer/m
        for i in STEPS:
            var top := 1.0-DROP*i
            if depth <= top-DROP: continue
            if ratio*depth >= _radius(i)-BATTER*(top-depth): break
            depth = top-DROP
            normal = axis_normal
            m = outer/depth
    return [world(local / m), basis * normal]

# Require a real intersecting segment along the centres, including the cropped
# corners. Enlarging the pair does not undo a joint already made on either end.
func join(other: RefCounted, overlap: float = 0.062) -> void:
    var delta: Vector3 = other.center - center
    var a := center.distance_to(surface(delta)[0])
    var b: float = other.center.distance_to(other.surface(-delta)[0])
    var scale_up := maxf(1.0, (delta.length()+overlap) / (a+b))
    size *= scale_up
    other.size *= scale_up

static func _slice(poly: PackedVector3Array, n: Vector3, h: float) -> PackedVector3Array:
    var out := PackedVector3Array()
    var prev := poly[-1]
    var da := n.dot(prev) - h
    for p in poly:
        var db := n.dot(p) - h
        if (da < 0.0) != (db < 0.0):
            out.append(prev.lerp(p, da / (da - db)))
        if db < 0.0:
            out.append(p)
        da = db
        prev = p
    return out

func _prepare(batch: Batch) -> void:
    batch.frame = basis
    batch.rotation = basis.get_rotation_quaternion()
    batch.origin = center
    batch.scale = size
    batch.height = cut

# Copy the facets of a unit crystal already cut to the same proportions.
# The optical frame, grain, orientation and size still belong to this bud.
func stamp(batch: Batch, template: Batch, index: int) -> void:
    _prepare(batch)
    var uv := Vector2(index, size)
    for i in template.positions.size():
        var attr := Color(tone,grade,template.tints[i].b,0.42)
        batch.local_vertex(template.positions[i],basis*template.normals[i],attr,uv)

# Split a convex patch into disjoint surviving pieces. A notch also needs
# two new interior faces, each trimmed by the opposite half space.
func _facets(face: PackedVector3Array, own: int) -> Array[PackedVector3Array]:
    var parts: Array[PackedVector3Array] = [face]
    if own >= 0:
        var opposite := own ^ 1
        parts[0] = _slice(face,-faults[opposite],-limits[opposite])
        if parts[0].size() < 3: return []
    for i in range(0,faults.size(),2):
        if i == own or i+1 == own: continue
        var next: Array[PackedVector3Array] = []
        for poly in parts:
            var lip := _slice(poly,-faults[i],-limits[i])
            if lip.size() < 3 or _slice(lip,-faults[i+1],-limits[i+1]).size() < 3:
                next.append(poly)
                continue
            var a := _slice(poly,faults[i],limits[i])
            var b := _slice(lip,faults[i+1],limits[i+1])
            if a.size() >= 3: next.append(a)
            if b.size() >= 3: next.append(b)
        parts = next
    return parts

func draw(batch: Batch, index: int) -> void:
    _prepare(batch)
    var planes := PackedVector3Array()
    var heights := PackedFloat32Array()
    for x in range(-1, 2):
        for y in range(-1, 2):
            for z in range(-1, 2):
                var v := Vector3(x, y, z)
                var order := int(v.length_squared())
                if order == 0 or (order == 2 and cut < 2.0 - edge):
                    continue
                planes.append(v)
                heights.append(_limit(v))
    var uv := Vector2(index, size)
    var hull := planes.size()
    planes.append_array(faults)
    heights.append_array(limits)
    for i in planes.size():
        var n := planes[i]
        var o := n * (heights[i] / n.length_squared())
        var u := n.cross(Vector3.UP if n.x or n.z else Vector3.RIGHT).normalized() * 2.5
        var v := n.normalized().cross(u)
        var face := PackedVector3Array([o-u-v, o+u-v, o+u+v, o-u+v])
        for j in hull:
            if i != j:
                face = _slice(face, planes[j], heights[j])
                if face.size() < 3:
                    break
        if face.size() < 3: continue
        var sheen := 1.0 if n.length_squared() == 2 else 0.0
        var age := fposmod(tone*13.84+n.dot(Vector3(0.33,0.81,0.69)),1.0)
        var exposed := fresh_start >= 0 and (i >= hull+fresh_start or breaks.has(n))
        var mark := 0.335 if exposed else (0.42 if i >= hull else sheen)
        var attr := Color(tone,grade,mark,age)
        for piece in _facets(face,i-hull):
            if hopper:
                for lip in _rim_parts(piece):
                    _fan(batch,lip,n,attr,uv)
            else:
                _fan(batch,piece,n,attr,uv)
    if hopper:
        _stairs(batch,uv)

# Half-spaces in the specimen frame, including the floor of a hopper.
func water_shape(drop: Enhydro) -> void:
    var bounds: Array[Plane] = []
    var wedges: Array[Plane] = []
    var face := 1.0-DROP*STEPS if hopper else 1.0
    for axis: Vector3 in AXES:
        bounds.append(Plane(basis*axis,face))
        bounds.append(Plane(basis*(-axis),face))
    for i in 4:
        var n := basis*(CROSS[i] as Vector3)
        bounds.append(Plane(n,high_cut[i]).normalized())
        bounds.append(Plane(-n,low_cut[i]).normalized())
    for i in faults.size():
        wedges.append(Plane(basis*faults[i],limits[i]).normalized())
    drop.shape(bounds,size,grade,tone,-1.0 if basis.z.x>0 else 1.0,basis,wedges)
