## Celestine · Whale Cove
extends RefCounted

const TITLE := "Celestine"
const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/celestine_prism.gd")

const Growth := preload("res://scripts/astra/celestine_growth.gd")
const Companions := preload("res://scripts/astra/celestine_companions.gd")

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const SUGAR := {"density":0.04,"scale":1.37,"slope":-0.18,"front":0.075,
        "tint":Vector3(1.37,1.71,2.1),"bounce":0.35}

static func genes(seed_v: int) -> Dictionary:
    return Growth.new(seed_v).visible

static func rock_share(seed_v: int) -> Dictionary:
    return Growth.new(seed_v).share

static func build(seed_v: int, opts := {}) -> Node3D:
    var g := Growth.new(seed_v,opts)
    g.grow()
    var root: Node3D = Enhydro.new() if g.visible.has("enhydro") else Node3D.new()
    root.name = TITLE
    var extra := 0.0
    if g.guest!=Growth.Guest.NONE:
        var companion := Companions.new(g,seed_v).emit(root)
        # Stones.settle multiplies the whole mineral term by the host
        # density. Convert the small guests to host-equivalent volume.
        extra = companion.volume()*(2.07 if g.guest==Growth.Guest.SULPHUR else 2.71)/4.0
    var glass := Batch.new()
    _optics(root,g,glass)
    var host := g.bed.emit(root) if g.bed else Batch.new()
    if not g.bed: Growth.Floater.publish(root)
    if g.visible.has("druzy"): _druzy(root,g)
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.transform*part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var bulk := glass.volume()
    root.set_meta("mass",{rock=host.volume()*1.47,min=bulk+extra,
            span=bounds.get_longest_axis_size(),units=bulk})
    root.set_meta("astra_genes",g.visible)
    root.set_meta("grown",g.pins)
    root.set_meta("composition",Growth.NAMES[g.form])
    root.set_meta("pinions",g.plumes)
    root.set_meta("palette",g.colour_key)
    root.set_meta("astra_palette",g.shade)
    root.set_meta("rock_share",g.share)
    root.set_meta("glow",g.glow)
    return root

static func _druzy(root: Node3D, g: Growth) -> void:
    var facets: Array[Facets] = []
    var windows := {}
    for key in g.pins: windows[key] = g.pins[key][0][0]
    var cores := PackedVector4Array()
    for i in mini(9,g.cells.size()):
        var c := g.cells[i]
        cores.append(Vector4(c.centre.x,c.centre.y,c.centre.z,c.width))
        var f := Facets.new(c.centre,c.axes,c.width)
        for k in c.hull.faces.size():
            f.add(c.hull.faces[k],c.hull.normals[k])
        facets.append(f)
    var grains := Batch.new()
    var clear := func(p: Vector3) -> bool:
        for i in mini(g.cells.size(),12):
            if g.cells[i].obscures(p): return false
        return true
    var occupied := func(p: Vector3, _radius: float) -> bool:
        return g.bed!=null and (p*g.bed.frame).y<0.015
    var coat := Druzy.new(g.sd,grains,facets,windows,SUGAR,occupied,clear)
    # An unusual tilt can hide every upward plane; search the rear as
    # well, keeping the same shared grains and a real surface callout.
    if coat.pin.is_empty():
        var loose := SUGAR.duplicate()
        loose.slope = -1.01
        loose.front = -0.5
        coat = Druzy.new(g.sd,grains,facets,windows,loose,func(_p,_r): return false,func(_p): return true)
    var mat := Grains.material(cores,Vector3(0.31,0.65,0.91),SUGAR,{shine=0.76,bounce=0.6})
    Grains.finish(root,grains,mat)
    g.pins.druzy = [coat.pin]

static func _pocket(root: Enhydro, g: Growth, mat: ShaderMaterial) -> void:
    var c := g.cells[0]
    var bounds: Array[Plane] = []
    for k in c.hull.faces.size():
        var n := c.hull.normals[k]
        bounds.append(Plane(c.axes*n,n.dot(c.hull.faces[k][0])))
    root.shape(bounds,c.width,0.84,g.phase,g.hand,c.axes)
    root.seal(mat)
    var centre := root.origin*c.axes
    g.pins.enhydro = [c.pin(centre.x,centre.y/c.h)]

# The optional batch is filled in place by the skull renderer. That
# caller supplies its own sites and never creates a bed or a pocket.
static func _optics(root: Node3D, g: Growth, glass := Batch.new()) -> void:
    var cuts := PackedVector4Array()
    var scars := PackedVector4Array()
    var roof_params := PackedVector2Array()
    var skull := not g.specimen
    var film := Rainbow.new()
    for c in g.cells:
        if cuts.size()<Prism.DETAILED:
            cuts.append(c.chip)
            scars.append(c.scar)
            roof_params.append(Vector2(c.slope,c.table))
        if g.breath and c==g.cells[0]:
            g.breath.emit(glass)
        else:
            c.emit(glass)
        # UV2 carries the face fan on coated tablets. Their two roof
        # parameters move to a per-prism uniform for exactly these ids.
        if not skull and g.visible.has("irid") and c==g.cells[mini(Prism.DETAILED,g.cells.size())-1]:
            film.coat(g.sd,glass,1.0,0.044,false,1.0)
            g.pins.irid = [film.pin]
    if g.bed and g.form==Growth.Form.HOLLOW: g.cavity_lining(glass)
    if g.breath: g.breath.lining(g.traits,glass)
    cuts.resize(Prism.DETAILED)
    scars.resize(Prism.DETAILED)
    roof_params.resize(Prism.DETAILED)
    var mat := ShaderMaterial.new()
    if skull:
        mat.shader = load("res://shaders/astra/celestine.gdshader")
    elif g.wonder==Growth.Wonder.AURORA:
        mat.shader = load("res://shaders/astra/celestine_aurora.gdshader")
    elif g.wonder==Growth.Wonder.ECHO:
        mat.shader = load("res://shaders/astra/celestine_echo.gdshader")
    elif g.breath:
        mat.shader = load("res://shaders/astra/celestine_breath.gdshader")
        g.breath.configure(mat)
    else:
        mat.shader = load("res://shaders/astra/celestine.gdshader")
        mat.set_shader_parameter("deposit",g.deposit)
        var hero := g.cells[0]
        if g.deposit==Growth.Deposit.RUTILE:
            Rutile.bind(mat,g.sd,hero.axes,hero.h*2.0,g.hand,
                    {width=0.89,thick=2.26,metal="gold",low=0.053,high=0.99})
        if g.deposit in [Growth.Deposit.IRIS,Growth.Deposit.WATER,Growth.Deposit.PHANTOM]:
            Iris.bind(mat,"veils","iris_detail")
        if root is Enhydro: _pocket(root,g,mat)
    if film.area>0.0:
        mat.set_shader_parameter("irid_area",film.area)
        root.set_meta("irid_area",film.area)
        g.visible.irid = film.label()
    mat.set_shader_parameter("roof_params",roof_params)
    mat.set_shader_parameter("damage_planes",scars)
    mat.set_shader_parameter("abrasion",float(g.damage)/3.0)
    mat.set_shader_parameter("clarity",g.clarity)
    mat.set_shader_parameter("graduated",g.graduated)
    mat.set_shader_parameter("frosted",g.frosted)
    mat.set_shader_parameter("fractures",cuts)
    mat.set_shader_parameter("colour_loss",g.absorption)
    mat.set_shader_parameter("phase",g.phase)
    mat.set_shader_parameter("terraces",load("res://assets/astra/celestine_terraces.png"))
    mat.set_shader_parameter("cloud",load("res://assets/astra/celestine_cloud.png"))
    _surround(mat,g)
    glass.finish(root,"Tablets",mat,"crystal")

# Ten large neighbours suffice for the second silhouette. Send the original
# slot as well so that a ray never finds the cell it has just left.
static func _surround(mat: ShaderMaterial, g: Growth) -> void:
    var indices := []
    for i in mini(Prism.DETAILED,g.cells.size()): indices.append(i)
    indices.sort_custom(func(i: int,j: int) -> bool:
        var a := g.cells[i]
        var b := g.cells[j]
        return a.width*a.width*a.h > b.width*b.width*b.h)
    var centres := PackedVector4Array()
    var spins := PackedVector4Array()
    var sizes := PackedVector4Array()
    var count := mini(10,indices.size())
    for i in count:
        var a := g.cells[indices[i]]
        var p := a.centre
        var q := a.axes.get_rotation_quaternion().inverse()
        centres.append(Vector4(p.x,p.y,p.z,a.width))
        spins.append(Vector4(q.x,q.y,q.z,q.w))
        sizes.append(Vector4(a.h,a.t,a.slope,indices[i]))
    centres.resize(10)
    spins.resize(10)
    sizes.resize(10)
    mat.set_shader_parameter("neighbours",count)
    mat.set_shader_parameter("origins",centres)
    mat.set_shader_parameter("inverse_axes",spins)
    mat.set_shader_parameter("measures",sizes)
    if g.bed:
        var rock := g.bed
        var q := rock.frame.get_rotation_quaternion().inverse()
        mat.set_shader_parameter("bed_axis",Vector4(q.x,q.y,q.z,q.w))
        mat.set_shader_parameter("bed_size",Vector3(rock.span.x,rock.deep,rock.span.y))
        mat.set_shader_parameter("hollow",rock.hollow)
        mat.set_shader_parameter("bed_profile",rock.footprint())
        rock.material(mat)
