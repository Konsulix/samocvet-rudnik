## A meniscus and a separate, moving drop per source. The rest envelope
## frames the specimen even when the last drop is already off the card.
extends RefCounted

const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const Group := preload("res://scripts/astra/hauyne_group.gd")
const Habit := preload("res://scripts/astra/hauyne_habit.gd")

var drops := Batch.new()
var roots := PackedVector4Array()
var flows := PackedVector4Array()
var pin := []
var rng := RandomNumberGenerator.new()
var hand: float

func _init(sd: int, group: Group) -> void:
    rng.seed = sd ^ 0x7d1fd49
    hand = group.hand
    var lead := group.stones[0]
    var sister := group.stones[1]
    var wind := rng.randf_range(-0.19,-0.06)
    var phase := rng.randf()
    # Stagger the large drops. The smallest lift off a little later in
    # their wake. The streams share a breeze but start on different faces.
    _source(lead,Vector3(-0.23,1,0.12),0.099,wind,phase)
    _source(lead,Vector3(-0.91,0.63,0.25),0.065,wind-0.18,phase+0.38)
    _source(lead,Vector3(0.54,0.87,0.47),0.077,wind+0.16,phase+0.69)
    _source(sister,Vector3(0.29,1,0.22),0.043,wind+0.29,phase+0.19)
    _source(lead,Vector3(-0.04,0.58,0.9),0.039,wind+0.12,phase+0.84)
    _source(lead,Vector3(-0.64,0.96,-0.2),0.029,wind-0.07,phase+0.55)
    # Two more of a middling size, in the gaps of the others: four or five in sight at once.
    _source(lead,Vector3(0.83,0.72,0.12),0.068,wind+0.24,phase+0.28)
    _source(lead,Vector3(-0.47,0.92,0.44),0.061,wind-0.12,phase+0.77)
    pin = lead.pin(Vector3(-0.14*hand,0.76,0.84))

func _source(body: Habit, anchor: Vector3, width: float, lean: float, phase: float) -> void:
    var j := roots.size()
    anchor.x *= hand
    var p := body.shoulder(anchor.normalized())
    var r := width*rng.randf_range(0.87,1.08)
    var x := hand*(lean+rng.randf_range(-0.047,0.047))
    var z := rng.randf_range(-0.04,0.18)+anchor.z*0.15
    var axis := Vector3(x,1,z).normalized()
    roots.append(Vector4(p.x,p.y,p.z,r))
    flows.append(Vector4(x,z,fposmod(phase+rng.randf_range(-0.025,0.025),1.0),rng.randf()))
    for part in 2:
        var lift := 0.68 if part==1 and j==0 else (0.32 if part==1 else 0.02)
        _shell(j,part,p+lift*axis,r,28 if r>0.06 else 18)

func _shell(j: int, part: int, center: Vector3, r: float, count: int) -> void:
    # NORMAL holds a unit sphere sample. The vertex shader maps it onto
    # a closed, asymmetric surface and evaluates its exact gradient.
    var rows := count*3/4
    var uv := Vector2(j,part)
    var pole := drops.point(center-Vector3.UP*r,Vector3.DOWN,uv,Vector2.ZERO,Color.WHITE)
    var last := -1
    for ring in range(1,rows):
        var a := PI*ring/rows
        var row := drops.positions.size()
        for k in count:
            var az := TAU*k/count
            var n := Vector3(sin(a)*cos(az),-cos(a),sin(a)*sin(az))
            drops.point(center+r*n,n,uv,Vector2.ZERO,Color.WHITE)
        for k in count:
            var nxt := (k+1)%count
            if last<0:
                drops.tri(pole,row+k,row+nxt)
            else:
                drops.quad(last+k,row+k,row+nxt,last+nxt)
        last = row
    var tip := drops.point(center+Vector3.UP*r,Vector3.UP,uv,Vector2.ZERO,Color.WHITE)
    for k in count:
        drops.tri(last+k,tip,last+(k+1)%count)

func finish(parent: Node3D, group: Group) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne_rain.gdshader")
    mat.set_shader_parameter("wells",roots)
    mat.set_shader_parameter("flows",flows)
    mat.set_shader_parameter("field",load("res://assets/astra/hauyne_growth.png"))
    mat.set_shader_parameter("tone",group.plan.opacity)
    group.bed.bind(mat)
    drops.finish(parent,"Upward rain",mat)
