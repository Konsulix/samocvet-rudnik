## Secondary minerals and fresh sulphur from the shared growth modules.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")

var coat := Batch.new()
var rooms := []
var tint: Color
var full_film := false

func _substrate(gem: Habit) -> Facets:
    var stone := Facets.new(gem.at,gem.frame,gem.radius)
    for i in gem.plane_count:
        # Never bridge the opening of a hopper with a plane of grains.
        if gem.aperture.z>0 and gem.cuts[i].normalized().z>0.99999: continue
        stone.add(gem.faces[i],gem.cuts[i])
    return stone

func coat_faces(root: Node3D, g: Growth, centers: PackedVector4Array) -> void:
    var hosts: Array[Facets] = [_substrate(g.hero)]
    var windows := {}
    for key in g.anchors: windows[key] = g.anchors[key][0][0]
    for gem in g.crystals:
        if gem==g.hero or gem.radius<0.15: continue
        hosts.append(_substrate(gem))
    var style := {slope=-0.26,front=0.103,density=-0.058,scale=1.07}
    var clear := func(_p: Vector3,_r: float) -> bool: return false
    var quartz := Druzy.new(g.order_seed,coat,hosts,windows,style,clear,g._exposed)
    if quartz.pin.is_empty():
        # A steep, damaged sample may expose only a small side facet.
        style.slope=-0.92
        style.front=0.01
        style.density=0.37
        quartz = Druzy.new(g.order_seed,coat,hosts,{},style,clear,g._exposed)
    if quartz.pin.is_empty(): return
    var glass := Vector3(1.0,0.8-0.44*g.honey,0.087)
    var frost := {tint=Vector3(1.46,1.34,1.08),bounce=0.57}
    var mat := Grains.material(centers,glass,frost,{shine=0.0,bounce=0.0})
    Grains.finish(root,coat,mat)
    g.mark("druzy",quartz.pin)

# The shared animation scales the last pulse up to a hero. Rehearse
# the identical reservations before construction so that even this body
# fits its measured free column. The rehearsal never consumes the bed.
func sprout(root: Node3D, g: Growth) -> void:
    var width: float = root.get_meta("mass").span
    var size := width*0.056
    var spots: Array = root.get_meta("life_spots")
    var area: Array = root.get_meta("life_area")
    var vertical := []
    for row: Array in area:
        var p: Vector3 = row[0]
        if p.y-g.bed.slope.dot(Vector2(p.x,p.z))< -0.116 or row[1].y<0.70: continue
        if row[2]<width*0.022: continue
        vertical.append([p,Vector3.UP.lerp(row[1],0.36).normalized(),row[2]])
    if vertical.is_empty(): vertical=area
    # Keep side ledges available to lichen and other ground cover.
    var ledges := area.duplicate()
    root.set_meta("life_area",vertical)
    var disks := []
    for i in Sprout.MAX_BUDS:
        var site := Ground.take(root,width*0.095 if i==0 else size,size*0.14)
        if site.is_empty(): break
        rooms.append(site[2])
        disks.append([site[0],site[2]])
    if rooms.is_empty():
        root.set_meta("life_area",area)
        return
    rooms.insert(mini(2,rooms.size()-1),rooms.pop_front())
    root.set_meta("life_spots",spots)
    root.set_meta("life_area",vertical)
    tint = Color(1.0,0.71-0.38*g.honey,0.047)
    full_film = root.get_meta("irid_area",0.0)>=0.9999
    var pin := Sprout.grow(root,g.order_seed,_bud,size,tint)
    if not pin.is_empty():
        g.mark("sprout",pin)
        # Reapply the same reservations to all potential plant sites.
        root.set_meta("life_area",ledges)
        root.set_meta("life_spots",spots)
        var count: int = root.get_node("GrowthLight").buds.size()
        for i in count: Ground.reserve(root,disks[i][0],disks[i][1])

func _bud(root: Node3D, rng: RandomNumberGenerator, requested: float, length: float) -> MeshInstance3D:
    var radius := minf(requested,0.71*rooms.pop_front())
    var h := minf(length,5.48*radius)
    var y := h*0.47+maxf(0.0,requested-radius)*0.77
    var body := Habit.new(Vector3.UP*y,Basis.IDENTITY,radius)
    var rise := h*0.5/radius
    var depth := rng.randf_range(0.62,0.86)
    body.shape(rise,0.18,depth,rise*0.975,0.94,depth*0.84,1.07)
    body.finish(rng,0.12)
    var batch := Batch.new()
    body.emit(batch,0)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur_bud.gdshader")
    mat.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
    mat.set_shader_parameter("slopes",body.main)
    mat.set_shader_parameter("irid_area",1.0 if full_film else 0.0)
    batch.finish(root,"SulphurBud",mat,"sprout")
    var bud := root.get_child(-1) as MeshInstance3D
    bud.material_override = mat
    bud.set_meta("sprout_faces",batch.positions)
    return bud
