## Open segment of a geode. Keep the original Crescent's recognisable
## profile, taper and outer seam. The new material needs a radial depth
## field so rays can see the opposite arm across the opening.
extends "res://scripts/astra/amethyst2_bed.gd"

const Crescent := preload("res://scripts/astra/crescent.gd")
const ALONG := 161
const QUARTER := 13
const AROUND := 4*QUARTER
const GAP := 0.44
const DATUM := 0.94

var arc: Crescent
var ellipse: Vector2

func _init(seed_v: int, kind: String, share: String, hand: float) -> void:
    super(seed_v,kind,share,false)
    arc = Crescent.new(rng,hand)
    arc.margin = {"compact":-0.123,"medium":0.105,"wide":0.349}[share]
    ellipse = Vector2(hand*arc.width,arc.rise)
    area = Vector2(TAU,2.24)
    basis = Basis.IDENTITY
    phase = arc.phase
    mouth = -1.0

func unroll(p: Vector3) -> Vector3:
    var q := Vector2(p.x,p.y)/ellipse
    return Vector3(fposmod(q.angle()-GAP,TAU)-PI,DATUM-q.length(),p.z)

func contact(world: Vector3, radius: float, amount: float) -> void:
    var p := unroll(world)
    roots.append(Vector4(p.x,p.z,radius,amount))

func bind(mat: ShaderMaterial) -> void:
    super(mat)
    mat.set_shader_parameter("ellipse",ellipse)

func prepare() -> void:
    top_end = _stone()
    growth_face.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*16.0)*mesh.positions)

# Cast back onto the cut surface, including its chipped ends. The same
# operation works from the inside and from the external quartz vein.
func seat(suggestion: Vector3, toward: Vector3) -> Vector3:
    var ray := toward.normalized()
    var hit := growth_face.intersect_segment((suggestion+ray*0.174)*16.0,(suggestion-ray*0.266)*16.0)
    if not hit.is_empty(): return hit.position/16.0
    # An oblique quartz seam can graze an uneven horn. Fall back to the
    # nearest triangle centre, never to the unchipped guide surface.
    var distance := INF
    var best := suggestion
    for i in range(0,mesh.positions.size(),3):
        var p := (mesh.positions[i]+mesh.positions[i+1]+mesh.positions[i+2])/3.0
        var d := p.distance_squared_to(suggestion)
        if d<distance:
            distance = d
            best = p
    return best

func _winding(a: int, b: int, c: int) -> void:
    if arc.side>0.0: _tri(a,b,c)
    else: _tri(a,c,b)

func _stone() -> int:
    for i in ALONG+1:
        var end := i==0 or i==ALONG
        var mid := Vector3.ZERO
        for j in AROUND:
            var u := i+(0.0 if end else _f(-0.31,0.31))
            var a := lerpf(arc.first,arc.last,u/ALONG)
            var b := TAU*(j+_f(-0.263,0.263)+0.36*(i%2))/AROUND
            var p := arc.profile(a,b)
            var crust := smoothstep(-0.13,0.87,cos(b))
            var quarry := p.dot(Vector3(joint.x,joint.y,joint.z))+joint.w
            var dent := 0.043*maxf(0.0,1.0-absf(quarry)*9.0)
            var ledge := 0.028*signf(quarry)+0.047*broad.get_noise_3dv(p)-dent
            p -= arc.inward(a)*(ledge*crust)
            p += Vector3(rng.randfn(),rng.randfn(),rng.randfn())*(0.0039+0.009*crust)
            local.append(p)
            params.append(Vector2(cos(b),sin(b)))
            mid += p
        if end:
            var a := arc.first if i==0 else arc.last
            var out := Vector3(-sin(a)*arc.side,cos(a),0)
            if i==0: out = -out
            local.append(mid/AROUND+out*0.044)
            params.append(Vector2(0,0))
    diffuse.resize(local.size())
    edges.resize(local.size())
    degree.resize(local.size())
    # Emit the inner ribbon first. Its vertices alone define radial depth.
    var inside_end := 0
    for inner in [true,false]:
        for i in ALONG:
            var row := i*AROUND+(1 if i>0 else 0)
            var following := (i+1)*AROUND+1
            for j in AROUND:
                var inward := j>=QUARTER and j<3*QUARTER
                if inward!=inner: continue
                var next := (j+1)%AROUND
                _winding(row+j,following+j,row+next)
                _winding(row+next,following+j,following+next)
        if inner: inside_end = tris.size()
    for j in AROUND:
        var next := (j+1)%AROUND
        var last := ALONG*AROUND+1
        _winding(AROUND,j,next)
        _winding(last+AROUND,last+next,last+j)
    _emit_surface()
    # The physical mesh is finished. Rasterise a flattened copy on the CPU.
    for i in local.size(): local[i] = unroll(local[i])
    return inside_end
