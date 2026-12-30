## Common coatings on gypsum. Only encode the film after measuring the
## real bent and chipped faces. UV2 already carries the optical lookup.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Blade := preload("res://scripts/astra/selenite_blade.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const STYLE := {"scale":1.47,"slope":-0.32,"front":0.08,"density":-0.08,
        "tint":Vector3(0.94,1.0,1.13),"bounce":0.48}

static func film(sd: int,glass: Batch,mat: ShaderMaterial) -> Rainbow:
    var rain := Rainbow.new()
    var optics := glass.film
    glass.film = PackedVector2Array()
    rain.coat(sd,glass,1.0,0.045,false,1.0)
    if not glass.film.is_empty():
        # Contour coordinates are 0/1 and radius is in [0,1]. Preserve
        # the plate radius (<1) and the integral optical index losslessly.
        for i in optics.size():
            optics[i]+=glass.film[i]*Vector2(2.0,0.5)
    # The shared coating reports an anchor on a triangle corner.
    # Place the label just inside the actual coloured fan instead.
    if not rain.pin.is_empty():
        for i in range(0,glass.positions.size(),3):
            if glass.positions[i]!=rain.pin[0] or glass.normals[i]!=rain.pin[1]: continue
            rain.pin[0]=glass.positions[i]*0.64+(glass.positions[i+1]+glass.positions[i+2])*0.18
            break
    glass.film=optics
    mat.set_shader_parameter("irid_area",rain.area)
    return rain

static func sugar(sd: int,root: Node3D,blades: Array[Blade],pins: Dictionary,dye: Vector3) -> Array:
    var facets: Array[Facets] = []
    for i in mini(4,blades.size()):
        var blade := blades[i]
        var gem := Facets.new(blade.foot,blade.frame,blade.radius)
        var planes := blade.shape()
        for k in planes.size():
            gem.add(Blade.facet(planes,k,blade.high+4.0),planes[k].normal)
        facets.append(gem)
    var protected := {}
    for key in pins: protected[key]=pins[key][0][0]
    var grains := Batch.new()
    var reserved := func(p: Vector3,_r: float) -> bool: return p.y<0.44
    var visible := func(p: Vector3) -> bool:
        for i in mini(6,blades.size()):
            var b := blades[i]
            var q := b.frame.transposed()*(p-b.foot)/b.radius
            if absf(q.x)<0.91 and absf(q.z)<b.depth*0.94 and q.y>0.0 and q.y<b.high-absf(b.rake)+q.x*b.rake-0.12:
                return false
        return true
    var coat := Druzy.new(sd,grains,facets,protected,STYLE,reserved,visible)
    if coat.pin.is_empty():
        # An oblique face can lose all its grains behind another blade.
        # Allow the adjacent crown faces, still clipped to the worn solid.
        coat = Druzy.new(sd ^ 0xA91,grains,facets,{},STYLE,
                func(_p: Vector3,_r: float) -> bool: return false,
                func(_p: Vector3) -> bool: return true)
    var tint := Vector3.ONE/(Vector3.ONE+0.32*dye)
    var mat := Grains.material(PackedVector4Array(),tint,STYLE,{"shine":0.0,"bounce":0.0})
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    Grains.finish(root,grains,mat)
    return coat.pin
