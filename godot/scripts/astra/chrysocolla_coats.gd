## Late deposits on the actual curved surface. No new gene for the frost
## on blue chalcedony: same quartz grains and same chip as the other hosts.
extends RefCounted

const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const STYLE := {
    druzy={chance=0.207,tint=Vector3(0.52,1.29,1.57),bounce=0.98},
    limonite={chance=0.19,tint=Vector3(1.12,0.87,0.58),density=0.87,height=1.09}
}

static func choose(sd: int, chips: Dictionary, allow_quartz: bool, reserved_colour: bool) -> bool:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x7d59cb9b
    var coatings := Inclusions.draw(rng,STYLE,0.0,Vector3.ZERO,false)
    for k in coatings:
        # Preserve the old five-slot cut-off for the physical deposits.
        if chips.size()+int(reserved_colour)>=5: break
        if k=="druzy" and not allow_quartz: continue
        if k=="limonite": return true
        chips[k] = "Druzy coat"
    return false

var ferric := []
var seat := []
var original := PackedVector3Array()
var area := 0

func _init(chips: Dictionary, sites: Sites, avoid: Vector3, iron: bool) -> void:
    if iron:
        ferric = sites.shoulder("rock",-sites.bed.hand,avoid,0.0)
    if chips.has("druzy"):
        seat = sites.shoulder("ore",sites.bed.hand,avoid,0.0)
        original = sites.bed.blue.positions
        area = int(sites.bed.ore_end/3.0)

func add(root: Node3D, sd: int, sites: Sites, host: ShaderMaterial, targets: Dictionary) -> float:
    var bed := sites.bed
    Inclusions.iron(host,STYLE.limonite if not ferric.is_empty() else {})
    if not ferric.is_empty():
        host.set_shader_parameter("oxide_root",bed.frame.transposed()*ferric[0])
    if seat.is_empty(): return 0.0
    var grains := Batch.new()
    var druse := Druzy.new(sd,grains,[],{},STYLE.druzy,Callable(),Callable())
    var rng := druse.rng
    var v := original
    var hood := rng.randf_range(0.25,0.38)
    var stride := 127 if area%127!=0 else 131
    var start := rng.randi_range(0,area-1)
    var offset := Vector3.RIGHT*rng.randf_range(-0.4,0.4)
    for j in area:
        var k := ((start+j*stride)%area)*3
        var center := (v[k]+v[k+1]+v[k+2])/3.0
        var delta: Vector3 = center-seat[0]
        if delta.length_squared()>hood*hood*2.7: continue
        var d := delta.length()/hood
        var groove := druse.field.get_noise_3dv(center+offset)
        var amount := 1.05-d+0.74*groove
        if amount<rng.randf()*0.34: continue
        var n := (v[k+2]-v[k]).cross(v[k+1]-v[k]).normalized()
        if n.dot(Bed.VIEW)<0.11 or sites.blocked(center,Bed.VIEW): continue
        var across := n.cross(Vector3.RIGHT if absf(n.x)<0.85 else Vector3.UP).normalized()
        across = across.rotated(n,rng.randf_range(0.0,TAU))
        var axis := n.rotated(across,rng.randf_range(-0.29,0.29))
        var core := smoothstep(0.0,0.74,amount)
        var rad := rng.randf_range(0.0065,0.012)*(0.61+0.64*core)
        # Shared generator handles the six uneven side faces and the tip.
        # On a curved host each grain gets its own support triangle.
        var survives := true
        if bed.age>0:
            var origin := center*Bed.SCALE
            var span := n*rad*0.46*Bed.SCALE
            survives = not bed.deposit.intersect_segment(origin+span,origin-span).is_empty()
        # Bury the sparse fringe more deeply. Only the tips break through
        # at the margin, with short, crowded prisms in the centre.
        druse._grain(center-n*rad*(0.83-0.31*core),axis,across,rad,survives)
        if druse.coverage>=1080: break
    if grains.positions.is_empty():
        sites.surfaces.ore = bed.deposit
        seat = sites.mark(seat[0],"ore",0.45)[0]
        sites.used.resize(sites.used.size()-1)
        var n: Vector3 = seat[1]
        var u := n.cross(Vector3.RIGHT if absf(n.x)<0.85 else Vector3.UP).normalized()
        druse._grain(seat[0]-n*0.006,n,u,0.012,true)
    # Keep the bases the colour of the supporting enamel.
    for i in grains.tints.size():
        var tone := grains.tints[i]
        tone.r = 0.41+0.59*tone.r
        tone.b = 0.25+0.75*tone.b
        grains.tints[i] = tone
    var tint := Vector3(0.08,0.96,1.34)
    var style: Dictionary = STYLE.druzy.duplicate()
    if root.get_meta("palette")=="chrysocolla_taiga":
        tint = Vector3(0.07,1.01,0.73)
        style.tint = Vector3(0.52,1.42,1.19)
    var mat := Grains.material(PackedVector4Array(),tint,
        style,{shine=0.0,bounce=0.0})
    mat.set_shader_parameter("phase",bed.phase)
    mat.set_shader_parameter("strata",bed.frame.transposed())
    mat.set_shader_parameter("stone",Bed.STONE)
    mat.set_shader_parameter("relief",Bed.BUMP)
    grains.finish(root,"Druzy",mat,"druzy")
    sites.include("druzy",grains.positions)
    targets["druzy"] = [seat[0] if druse.pin.is_empty() else druse.pin[0],"druzy",0.19]
    return grains.volume()
