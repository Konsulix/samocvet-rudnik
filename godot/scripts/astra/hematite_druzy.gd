## Short, brilliant specularite terminations on exposed basal triangles.
## Use the final faces including the bevel, warp and any later damage.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Shadow := preload("res://scripts/astra/hematite_shadow.gd")
const EYE := Vector3(0,0.216,0.976)
static var program := load("res://shaders/astra/hematite_druzy.gdshader") as Shader

var crust := Batch.new()
var check := TriangleMesh.new()
var fault := FastNoiseLite.new()
var vein := Vector3.ZERO
var tangent := Vector3.ZERO
var width := 0.18

func grow(root: Node3D, sd: int, cut: Cut, parts: Array, shadow: Shadow, pins: Dictionary) -> void:
    fault.seed = sd^0x517db
    fault.frequency = 8.31
    fault.fractal_octaves = 3
    var body := cut.body
    var candidates: Array[Vector2] = []
    var v := body.positions
    for i in range(0,v.size(),3):
        if body.optical[i*4+3]!=Cut.Face.TABLE: continue
        var n := (v[i+2]-v[i]).cross(v[i+1]-v[i])
        if n.dot(EYE)<0.00006: continue
        var p := (v[i]+v[i+1]+v[i+2])/3.0
        var score := n.dot(EYE)*(0.27+0.13*p.y+maxf(0.0,shadow.visible(p)))
        if body.rotations[i*4+1]>0.48: score*=0.17
        candidates.append(Vector2(score,i))
    candidates.sort()
    var faces := v.duplicate()
    if parts.size()>1: faces.append_array(parts[1].positions)
    check.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
    var ready: Array[Facets] = []
    var windows := {}
    for key in pins: windows[key]=pins[key][0][0]
    var accent := -1.0
    var limit := mini(candidates.size(),120)
    for k in limit:
        var i := int(candidates[-1-k].y)
        var a := v[i]
        var b := v[i+1]
        var c := v[i+2]
        var n := (c-a).cross(b-a).normalized()
        var p := (a+b+c)/3.0
        if not _visible(p+n*0.002) and k<limit-10: continue
        # Favour adjacent triangles on one terrace. The coherent noise of
        # the shared coater continues across the borders between them.
        var tint := body.tints[i].r
        if accent<0.0:
            accent=tint
            vein=p
            tangent=n.cross(Vector3(cut.roll.phase*1.72-0.84,0.81,0.19)).normalized()
            width=clampf(0.29*sqrt(candidates[-1-k].x),0.097,0.19)
        if tint!=accent and ready.size()>=4: continue
        var r := clampf(0.48+0.56*sqrt(candidates[-1-k].x),0.49,0.96)
        var gem := Facets.new(p,Basis.IDENTITY,r)
        gem.add(PackedVector3Array([(a-p)/r,(b-p)/r,(c-p)/r]),n)
        ready.append(gem)
        if ready.size()>=12: break
    var style := {slope=-1.0,front=0.0,density=0.044,scale=1.18}
    var coat := Druzy.new(sd,crust,ready,windows,style,_reserved,_visible)
    # The break can remove almost the entire seam while leaving a
    # single grain and a valid pin. Try the other exposed shoulders.
    # Preserve the protected spots and only replace a poorer result.
    if crust.positions.size()<14*72:
        var patch := Batch.new()
        var retry := Druzy.new(sd^0x13268,patch,ready,windows,style,_shoulder,_visible)
        if not retry.pin.is_empty() and patch.positions.size()>crust.positions.size():
            crust = patch
            coat = retry
    if coat.pin.is_empty():
        coat = Druzy.new(sd^0x674a8,crust,ready,{},style,_shoulder,_visible)
    if coat.pin.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = program
    mat.set_shader_parameter("tarnish",cut.roll.shade)
    mat.set_shader_parameter("film",cut.roll.peacock)
    crust.finish(root,"Druzy",mat,"druzy")
    pins["druzy"]=[coat.pin]

func _visible(p: Vector3) -> bool:
    var ray := (EYE-p*0.15).normalized()
    return check.intersect_segment((p+ray*0.0004)*32.0,(p+3.0*ray)*32.0).is_empty()

func _shoulder(p: Vector3, radius: float) -> bool:
    return fault.get_noise_3dv(p)<-0.18-radius

func _reserved(p: Vector3, radius: float) -> bool:
    var d := p-vein
    if d.length_squared()<0.0036: return false
    # Leave dark breaks along the seam as well as across it. Otherwise
    # a bright patch on a wide mirror can reveal its triangulation.
    var flecks := fault.get_noise_3dv(p)
    var seam := d.dot(tangent)+0.071*sin(8.7*d.y+3.1*d.x)
    var margin := width*(0.65+1.23*flecks)+radius*0.52
    return absf(seam)>margin
