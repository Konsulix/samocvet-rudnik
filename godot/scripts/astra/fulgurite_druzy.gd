## Secondary quartz on a cooling rind. Grow a common druse in a tangent
## chart, then seat each prism rigidly on the actual first surface hit.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const VIEW := Vector3(0,0.19,1)
const SCALE := 32.0

class Crystals extends Batch:
    var seat := Transform3D.IDENTITY
    func triangle(a: Vector3,b: Vector3,c: Vector3,outward: Vector3,shade: Color,
            uv: Vector2 = Vector2.ZERO) -> void:
        super.triangle(seat*a,seat*b,seat*c,seat.basis*outward,shade,uv)

var stone := TriangleMesh.new()
var crystals := Crystals.new()
var view := VIEW.normalized()
var skin: Shell
var room: int
var landing := Vector3.ZERO
var normal := Vector3.UP
var main := Vector3.ZERO
var avoid := PackedVector3Array()
var anchors := PackedVector3Array()

func grow(root: Node3D, sd: int, strike: Stroke, shell: Shell, pose: Transform3D,
        faces: PackedVector3Array, limit: int) -> PackedVector3Array:
    skin = shell
    room = mini(limit,24*420)
    stone.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)
    var seam := shell.routes[0]
    var g := RandomNumberGenerator.new()
    g.seed = sd ^ 0x7d483
    for key in strike.pins:
        avoid.append(strike.pins[key][0][0])
    var ridge := pose*shell.xyz(seam[0])
    var foot := pose*shell.xyz(seam[1])
    var angle := g.randf_range(-0.49,0.49)
    var mid := ridge.lerp(foot,0.58)
    var u := (foot-ridge).slide(view).normalized().rotated(view,angle)
    if u.length_squared()<0.5: u = Vector3.RIGHT
    var best := -INF
    # Prefer broad, lit islands of sand near the rim, clear of callouts.
    for i in range(0,shell.shards,3):
        var c := shell.pigment[i]
        if c.r<0.56 or c.b>0.1: continue
        var p := pose*shell.verts[i]
        var facing := view.dot(pose.basis*shell.norms[i])
        if facing<0.26: continue
        var score := p.dot(view)*0.47+0.14*facing+0.09*c.g-0.8*p.distance_squared_to(mid)
        for q in avoid:
            if (p-q).slide(view).length_squared()<0.026: score -= 0.28
        if score>best:
            best = score
            main = p
    var style := {"density":0.55,"scale":1.33,"slope":-1.0,"front":0.12}
    for i in 3:
        var patch := Facets.new(main,Basis.IDENTITY,0.83)
        var outline := PackedVector3Array()
        var radius := 0.38+0.1*i
        for j in 17:
            var a := TAU*j/17.0
            var factor := radius*g.randf_range(0.82,1.14)/patch.radius
            outline.append((u*cos(a)+view.cross(u)*0.67*sin(a))*factor)
        patch.add(outline,view)
        var sheets: Array[Facets] = [patch]
        Druzy.new(sd+i,crystals,sheets,{},style,occupied,attached)
        if anchors.size()>=26: break
    if crystals.positions.is_empty(): return PackedVector3Array()
    var glow := Vector3(strike.glow.r,strike.glow.g,strike.glow.b)
    var mat := Grains.material(PackedVector4Array(),glow*1.35,
            {"tint":Vector3(1.13,1.17,1.26),"bounce":0.37},{"shine":0.0,"bounce":0.0})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("phase",strike.phase)
    crystals.finish(root,"Druzy",mat,"druzy")
    strike.pins["druzy"] = Shell.anchor(crystals.positions,crystals.normals,main+view*0.06,
            view,0,crystals.positions.size())
    return crystals.positions

func occupied(point: Vector3, radius: float) -> bool:
    if room<24: return true
    for q in avoid:
        if (point-q).slide(view).length_squared()<0.006: return true
    var ray := view*4.0
    var hit := stone.intersect_segment((point+ray)*SCALE,(point-ray)*SCALE)
    if hit.is_empty(): return true
    landing = hit.position/SCALE
    if landing.distance_squared_to(point)>0.26: return true
    var index: int = hit.face_index*3
    var amount := 0.0
    for i in 3: amount += skin.pigment[skin.indices[index+i]].r
    if amount<1.38: return true
    for p in anchors:
        if p.distance_squared_to(landing)<0.14*radius*radius: return true
    normal = view.lerp(hit.normal,0.77).normalized()
    crystals.seat.basis = Basis(Quaternion(view,normal))
    crystals.seat.origin = landing-crystals.seat.basis*point
    return false

func attached(_tip: Vector3) -> bool:
    anchors.append(landing)
    room-=24
    return true
