## Crystal pockets in the heart. Use only the host-independent game point
## builders: never call a full species build, its roll or its companion pass.
extends RefCounted

const Timber := preload("res://scripts/astra/wood_timber.gd")
const Quartz := preload("res://scripts/astra/quartz_cluster.gd")
const Violet := preload("res://scripts/astra/amethyst2_point.gd")
const Bed := preload("res://scripts/astra/amethyst2_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const LIMIT := 16

var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var glass: Quartz
var kind: String
var wear: float
var shades := PackedVector4Array()
var pin: Array[Vector3]
var volume := 0.0

func _start(sd: int, heart: String, damage: float) -> void:
    kind = heart
    wear = damage
    rng.seed = sd
    if kind!="amethyst":
        glass = Quartz.new()
        glass.facets.seed = sd^0x4a37
        glass.cast = 0.19
        if kind=="citrine":
            glass.asset_quartz = load("res://shaders/astra/wood_druse.gdshader")

func _prism(site: Vector3, axis: Vector3, length: float, radius: float) -> void:
    var start := batch.positions.size()
    if kind=="amethyst":
        # The same free, bevelled purple point as the game's amethyst bud.
        var prism := Violet.new(site-axis*radius,axis,radius,length+radius,rng.randf()*TAU,
                rng.randf_range(0.08,0.27)+0.4*wear,rng)
        prism.draw(batch,-1)
    else:
        glass.companion_piece(batch,site,axis,length,radius)
    if start==0:
        # The cap can have lost a corner. Pin an actual vertex of the
        # longest crystal facing out of the hollow, including its bevels.
        var best := -INF
        for i in batch.positions.size():
            var p := batch.positions[i]
            var n := batch.normals[i]
            var score := axis.dot(p-site)+radius*(n.z*0.43+0.28*n.y)
            if score>best:
                best = score
                pin = [p,n]
    shades.append(Vector4(site.x,site.y,site.z,1.53*radius))

func _finish(sd: int, root: Node3D, timber: Timber) -> void:
    if kind=="amethyst":
        var mat := ShaderMaterial.new()
        mat.shader = load("res://shaders/astra/amethyst2.gdshader")
        mat.set_shader_parameter("free_crystal",true)
        mat.set_shader_parameter("fields",load(Bed.FIELDS))
        mat.set_shader_parameter("hue",rng.randf_range(0.13,0.81))
        mat.set_shader_parameter("quartz_density",rng.randf_range(1.09,1.32))
        batch.finish(root,"Amethyst",mat,"crystal")
    else:
        # finish_companion() would roll Zoned on the host. The unadorned
        # glass pass takes exactly the same planes without rolling a gene.
        glass._glass(root,batch,sd)
    var piece := root.get_child(-1) as MeshInstance3D
    piece.name = kind.capitalize()
    piece.set_meta("wood_companion",kind)
    timber.shade_joint(shades)
    volume = batch.volume()

func attach(sd: int, root: Node3D, timber: Timber, heart: String, damage: float) -> void:
    _start(sd,heart,damage)
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var bed_angle := -PI*0.5+side*rng.randf_range(0.24,0.92)
    var radius := timber.hollow
    # A loose asymmetric fan. Sink every heel in the actual eroded wall.
    for j in LIMIT:
        var w := 0.0 if j==0 else rng.randf_range(-1.0,1.0)
        var a := bed_angle+w*(0.91 if j<8 else 1.94)
        if j>=8: a += 0.41*side
        var t := 0.83 if j==0 else rng.randf_range(0.61,0.95)
        var inward := -timber.outward(t,a)
        var turn := inward.cross(timber.axes.z)
        var length := radius*rng.randf_range(1.14,1.37)
        length *= 1.0 if j==0 else (rng.randf_range(0.58,0.89) if j<8 else rng.randf_range(0.31,0.58))
        length *= 1.0-wear*(0.08 if j==0 else rng.randf_range(0.06,0.29))
        var size := length*rng.randf_range(0.224,0.311)
        var axis := (inward+timber.axes.z*rng.randf_range(0.18,0.85)+turn*(0.35*w+rng.randf_range(-0.2,0.25))).normalized()
        _prism(timber.wall_point(t,a)-inward*size*0.20,axis,length,size)
    _finish(sd,root,timber)

# The flower's stamens use the same citrine optics. This is part of the
# blossom, never an additional companion badge on the same crystal.
func pollen(sd: int, root: Node3D, timber: Timber, pith: Vector2, damage: float) -> void:
    _start(sd,"citrine",damage)
    var axis := timber.axes.z
    var u := timber.axes.x
    var v := timber.axes.y*timber.squash
    var centre := timber.centre(1.0)+u*pith.x+v*pith.y+axis*timber.bias.dot(pith)
    var spin := rng.randf()*TAU
    for j in LIMIT:
        var r := sqrt(float(j)/LIMIT)
        var d := Vector2.from_angle(spin+j*2.399963)
        var radial := u*d.x+v*d.y
        var height := rng.randf_range(0.43,0.61)*(1.0-0.39*r)
        var stem := (axis+radial*r*rng.randf_range(0.10,0.29)).normalized()
        _prism(centre+radial*(r*0.139),stem,height,rng.randf_range(0.031,0.062))
    _finish(sd,root,timber)
