## A faulted fragment of gangue. Start with a lopsided set of large
## fracture planes and deform their common edges only once. The same
## triangles supply attachment sites for crystals growing on the crust.
extends RefCounted

const Section := preload("res://scripts/astra/galena_section.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Surface := preload("res://scripts/astra/galena_mesh.gd")
const FRESH := [Color("98836c"),Color("8b8b89"),Color("86665b")]
const RIND := [Color("5e4835"),Color("625e56"),Color("55332a")]
const NAMES := ["ochre","spar","iron"]

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var tone: int
var strike: Basis
var shift: Vector3
var dims: Vector3
var center: Vector3
var relief := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var faults: Array[Plane] = []
var slips: Array[Vector3] = []
var cache: Dictionary[Vector3,Vector4] = {}
var samples := PackedVector3Array()
var normals := PackedVector3Array()
var footprints: Dictionary[Vector3i,Array] = {}
var rough: float
var slope: float
var ledge: Plane
var throw_y: float
var dip: Vector3

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(key: int, width: float, thickness: float, depth: float, x: float) -> void:
    rng.seed = key ^ 0x7370223
    tone = rng.randi_range(0,2)
    slope = f(-.14,.14)
    rough = f(.84,1.24)
    var joint := RandomNumberGenerator.new()
    joint.seed = key ^ 0x218b62b7
    var azimuth := joint.randf()*TAU
    ledge = Plane(Vector3(cos(azimuth),0,sin(azimuth)),joint.randf_range(-.37,.38))
    throw_y = joint.randf_range(.017,.113)
    dip = Vector3(joint.randf_range(-.079,.079),0.,joint.randf_range(-.074,.039))
    dims = Vector3(width,thickness,depth)
    center = Vector3(x,.045-thickness,f(-.06,.02))
    shift = Vector3(rng.randf(),rng.randf(),rng.randf())
    strike = Basis.from_euler(Vector3(f(-.41,.4),f(-.48,.48),f(-.45,.45)))
    relief.seed = rng.randi()
    relief.noise_type = FastNoiseLite.TYPE_SIMPLEX
    relief.frequency = f(2.49,3.54)
    relief.fractal_octaves = 3
    relief.fractal_gain = .40
    detail.seed = rng.randi()
    detail.frequency = 11.6
    detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
    detail.fractal_octaves = 3
    for i in rng.randi_range(2,4):
        var n := Vector3(f(-.37,.37),1.0,f(-.5,.51)) if i==0 else Vector3(1,f(-.63,.65),f(-.8,.85))
        n = (strike*n).normalized()
        var gap := f(-.103,.091) if i==0 else f(-.74,.72)
        faults.append(Plane(n,center.dot(n)+gap))
        slips.append(n.cross(Vector3(f(-1,1),f(-1,1),f(-1,1))).normalized()*f(.028,.079))
    var stock := _outline()
    for face in stock.faces:
        var c := Section.centre(face.p)
        var weather := f(.65,.94) if face.kind < .5 else f(.04,.31)
        if face.n.y > .75: weather = f(.65,.96)
        var base := (face.n/dims).normalized()
        var color := Color(weather,rng.randf(),.5,1.0)
        var first := mesh.positions.size()
        for i in face.p.size():
            _divide(center+c*dims,center+face.p[i-1]*dims,center+face.p[i]*dims,base,color)
        _blend_face(first,base)
    cache.clear()

## Keep every major fracture sharp. Within one plane the triangulation
## is just a sampling grid. Area-weight its normals at shared vertices,
## retaining more of the individual slope at a sharp slip in the rock.
func _blend_face(first: int, base: Vector3) -> void:
    var sums: Dictionary[Vector3,Vector3] = {}
    var end := mesh.positions.size()
    for i in range(first,end,3):
        var p := mesh.positions[i]
        var q := mesh.positions[i+1]
        var r := mesh.positions[i+2]
        var weight := clampf((q-p).cross(r-p).length(),.000057,.00167)
        var normal := mesh.normals[i]*weight
        sums[p] = sums.get(p,Vector3.ZERO)+normal
        sums[q] = sums.get(q,Vector3.ZERO)+normal
        sums[r] = sums.get(r,Vector3.ZERO)+normal
    for i in range(first,end):
        var n := mesh.normals[i]
        var avg := sums[mesh.positions[i]].normalized()
        var amount := .36+.574*smoothstep(.72,.968,n.dot(avg))
        var result := n.lerp(avg,amount).normalized()
        mesh.normals[i] = result
        mesh.tints[i].b = clampf(.75+.25*result.dot(base),0.,1.)

func _outline() -> Section:
    var rock := Section.new()
    var start := f(.0,TAU)
    var sides := rng.randi_range(6,9)
    for i in sides:
        var a := start + TAU*(i+f(-.22,.22))/sides
        var n := Vector3(cos(a),0,sin(a))
        rock.cut(n+Vector3.UP*f(-.31,.25),f(.781,1.09),0.17)
        if rng.randf() < .83:
            rock.cut(n+Vector3.UP*f(.48,1.01),f(1.16,1.62),.68)
        var m := n.rotated(Vector3.UP,f(-.32,.32))
        rock.cut(m*f(.71,1.31)+Vector3.DOWN,f(.89,1.48),.83)
    rock.cut(Vector3(f(-.62,.65),-1,f(-.57,.61)),f(.56,.93),.91)
    rock.cut(Vector3(slope,1,f(-.18,.24)),f(.83,1.1),.23)
    return rock

func _move(p: Vector3) -> Vector4:
    if cache.has(p): return cache[p]
    var site := strike*p
    var a := relief.get_noise_3dv(site)
    var b := detail.get_noise_3dv(site*Vector3(.92,1.79,.74))
    var stria := relief.get_noise_3dv(site*Vector3(.42,3.8,.38))
    var outward := (p-center)/dims
    var flake := smoothstep(-.09,.12,stria+.27*b)-.5
    var move := (.061*a + .022*b + (.041 if tone==0 else .021)*flake) * rough
    var v := p + move*outward
    var line := ledge.distance_to(p)+.053*a+.017*stria
    var ramp := smoothstep(-.072,.066,line)-.5
    v.y += dip.dot(p) + throw_y*ramp
    var dark := 1.-minf(1.,9.*throw_y)*.163*(1.-smoothstep(.007,.062,absf(line)))
    for i in faults.size():
        var s := faults[i].distance_to(p) + a*.061 + b*.023
        v += slips[i]*(smoothstep(-.018,.018,s)-.5)
        var g := smoothstep(.002,.041,absf(s))
        dark *= .75 + .25*g
        v -= outward*(1.0-g)*(.026+.017*b)
    var ao := clampf(.87+.24*a+.127*b+.16*stria,.57,1.0)*dark
    var res := Vector4(v.x,v.y,v.z,ao)
    cache[p] = res
    return res

func _mid(a: Vector3,b: Vector3) -> Vector3:
    var avg := (a+b)*.5
    # Reversed edges must give bit-identical midpoints.
    var edge := a-b
    if edge[edge.abs().max_axis_index()] < 0: edge = -edge
    return avg + edge * (.146*detail.get_noise_3dv(avg*1.67))

func _divide(a: Vector3,b: Vector3,c: Vector3,base: Vector3,color: Color) -> void:
    var ab := a.distance_squared_to(b)
    var bc := b.distance_squared_to(c)
    var ca := c.distance_squared_to(a)
    # The upper ledges carry grains and plant roots. The underside
    # only needs to resolve the broad fracture. Decide independently
    # on each shared edge to avoid cracks across the transition.
    if maxf(ab,maxf(bc,ca))<=.0121:
        if a.y<-.305 and b.y<-.305: ab = 0.
        if b.y<-.305 and c.y<-.305: bc = 0.
        if c.y<-.305 and a.y<-.305: ca = 0.
    if maxf(ab,maxf(bc,ca)) > .00334:
        if ab >= bc and ab >= ca:
            var h := _mid(a,b)
            _divide(a,h,c,base,color)
            _divide(h,b,c,base,color)
        elif bc >= ca:
            var h := _mid(b,c)
            _divide(b,h,a,base,color)
            _divide(h,c,a,base,color)
        else:
            var h := _mid(c,a)
            _divide(c,h,b,base,color)
            _divide(h,a,b,base,color)
        return
    var x := _move(a)
    var y := _move(b)
    var z := _move(c)
    var p := Vector3(x.x,x.y,x.z)
    var q := Vector3(y.x,y.y,y.z)
    var r := Vector3(z.x,z.y,z.z)
    var n := (q-p).cross(r-p)
    if n.length_squared() < 1e-16: return
    var sample := (p+q+r)/3.0
    n = n.normalized().lerp(base,0.322).normalized()
    if sample.y > -.14 and n.y > -.06:
        samples.append(sample)
        normals.append(n)
    # The final slope colour is computed in _blend_face.
    color.a = x.w
    mesh.vertex(p,n,color)
    color.a = z.w
    mesh.vertex(r,n,color)
    color.a = y.w
    mesh.vertex(q,n,color)

func tint() -> Vector3:
    var c: Color = FRESH[tone].srgb_to_linear().lerp(RIND[tone].srgb_to_linear(),.54)
    return Vector3(c.r,c.g,c.b)*.58

## A vertical face fits into very few pixels of the top-down atlas.
## Bake the soft occlusion from little grains into nearby rock vertices.
## Use a sparse grid only while growing, with no new texture or ray loop.
const CELL := 9.

func imprint(p: Vector3, r: float) -> void:
    if p.y>.236 or r>.087: return
    var reach := r*1.73+.023
    var mark := Vector4(p.x,p.y,p.z,1./(reach*reach))
    var a := Vector3i(((p-Vector3.ONE*reach)*CELL).floor())
    var b := Vector3i(((p+Vector3.ONE*reach)*CELL).floor())
    for i in range(a.x,b.x+1):
        for j in range(a.y,b.y+1):
            for k in range(a.z,b.z+1):
                var cell := Vector3i(i,j,k)
                if not footprints.has(cell): footprints[cell] = []
                footprints[cell].append(mark)

func _shadow_grains() -> void:
    if footprints.is_empty(): return
    var cache_ao: Dictionary[Vector3,float] = {}
    for i in mesh.positions.size():
        var p := mesh.positions[i]
        if p.y<-.31: continue
        if cache_ao.has(p):
            mesh.tints[i].a *= cache_ao[p]
            continue
        var cell := Vector3i((p*CELL).floor())
        if not footprints.has(cell):
            cache_ao[p] = 1.
            continue
        var gap := 1.
        for mark: Vector4 in footprints[cell]:
            var delta := p-Vector3(mark.x,mark.y,mark.z)
            gap = minf(gap,delta.length_squared()*mark.w)
        var light := .324+.676*smoothstep(.094,.98,gap)
        mesh.tints[i].a *= light
        cache_ao[p] = light
    footprints.clear()

## Local orthographic depth atlas. R is the upper surface of the rock,
## G the fraction covered by ore after filtering, B the highest facet.
## A small penumbra survives below grains too small for a box proxy.
const W := 224
const H := 176
const S := 68.
const ROOF_SCALE := Vector2(S/W,S/H)

func _project(pixels: PackedByteArray, pos: PackedVector3Array, indices: PackedInt32Array, rock: bool) -> void:
    var indexed := not indices.is_empty()
    for i in range(0,indices.size() if indexed else pos.size(),3):
        var a := pos[indices[i] if indexed else i]
        var b := pos[indices[i+1] if indexed else i+1]
        var c := pos[indices[i+2] if indexed else i+2]
        if maxf(a.y,maxf(b.y,c.y)) < -.49: continue
        var p := Vector2(a.x,a.z)*S + Vector2(W-1.,H-1.)*.5
        var u := Vector2(b.x-a.x,b.z-a.z)*S
        var v := Vector2(c.x-a.x,c.z-a.z)*S
        var area := u.cross(v)
        if area < .00001: continue
        var lo := p.min(p+u).min(p+v)
        var hi := p.max(p+u).max(p+v)
        var x0 := maxi(0,ceili(lo.x))
        var x1 := mini(W,floori(hi.x)+1)
        for y in range(maxi(0,ceili(lo.y)),mini(H,floori(hi.y)+1)):
            for x in range(x0,x1):
                var w := Vector2(x,y)-p
                var s := w.cross(v)/area
                var t := u.cross(w)/area
                if s<0 or t<0 or s+t>1.0: continue
                var h := a.y + s*(b.y-a.y) + t*(c.y-a.y)
                var index := (y*W+x)*3
                if rock:
                    pixels[index] = maxi(pixels[index],clampi(roundi(255*(.65+h)),0,255))
                elif h+.65>pixels[index]*(1./255.):
                    pixels[index+1] = 255
                    pixels[index+2] = maxi(pixels[index+2],clampi(roundi(91*(.5+h)),0,255))

func contact_map(ore: Surface, guest := PackedVector3Array()) -> ImageTexture:
    var pixels := PackedByteArray()
    pixels.resize(W*H*3)
    _project(pixels,mesh.positions,PackedInt32Array(),true)
    _project(pixels,ore.pos,ore.indices,false)
    if not guest.is_empty(): _project(pixels,guest,PackedInt32Array(),false)
    var img := Image.create_from_data(W,H,false,Image.FORMAT_RGB8,pixels)
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    _shadow_grains()
    mat.set_shader_parameter("strata",strike)
    mat.set_shader_parameter("shift",shift)
    mat.set_shader_parameter("lamination",[1.,.22,.63][tone])
    mat.set_shader_parameter("fresh",FRESH[tone])
    mat.set_shader_parameter("rind",RIND[tone])
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mesh.finish(parent,"Gangue",mat,"base")
