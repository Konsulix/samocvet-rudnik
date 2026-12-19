## Check the live material, including the transient after a sudden
## inversion, in the same kind of scaled parent used by a specimen card.
extends SceneTree

const Fluorite := preload("res://scripts/astra/fluorite.gd")
const Enhydro := preload("res://scripts/astra/fluorite_water.gd")
var failures := 0
var samples := 0
var worst_gap := 0.0
var max_extent := 0.0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        print("WATER FAIL ",message)
        failures += 1

func inspect(drop: Enhydro, frame: Node3D, tilt: Basis) -> void:
    var mat := (drop.get_node("Cleavage") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
    var shell: Vector4 = mat.get_shader_parameter("cavity")
    var axes := Vector3(shell.x,shell.y,shell.z)
    var radius := shell.w
    var before: Vector3 = mat.get_shader_parameter("bubble")
    frame.basis = tilt.scaled(Vector3.ONE*0.386)
    var up := tilt.transposed()*Vector3.UP
    var target := axes*axes*up/(axes*up).length()-radius*up
    for i in 94:
        drop._process(1.0/60)
        var center: Vector3 = mat.get_shader_parameter("bubble")
        if i == 0 and before.distance_to(target)>0.1:
            check(before.distance_to(center)>0.003,"bubble remained fixed")
            check(center.distance_to(target)>0.01,"bubble teleported")
        # Sample the sphere against the boundary throughout the turn.
        for j in 36:
            var y := (j-17.5)/18.0
            var r := sqrt(1.0-y*y)
            var v := Vector3(cos(2.4*j)*r,y,sin(2.4*j)*r)
            var extent := ((center+radius*v)/axes).length()
            max_extent = maxf(max_extent,extent)
            samples += 1
        if i==93:
            var contact := center+radius*up
            var outward := (contact/(axes*axes)).normalized()
            var gap := absf((contact/axes).length()-1.0)
            worst_gap = maxf(worst_gap,gap)
            check(gap<0.0001 and (tilt*outward).distance_to(Vector3.UP)<0.0001,"wrong equilibrium")

func run() -> void:
    var frame := Node3D.new()
    root.add_child(frame)
    for seed_v: int in [31,106,120,124,141,205,258,263,287,302,437]:
        var stone := Fluorite.build(seed_v)
        check(stone is Enhydro,"missing inclusion %s" % seed_v)
        frame.transform = Transform3D.IDENTITY
        frame.add_child(stone)
        if stone is Enhydro:
            for angle: float in [0.0,PI,PI/2,-PI/2,0.64,-0.97]:
                inspect(stone,frame,Basis(Vector3.BACK,angle))
            for i in 6:
                inspect(stone,frame,Basis.from_euler(Vector3(i*1.21,i*0.72,i*0.43)))
        stone.free()
    frame.free()
    check(max_extent<1.00001,"gas crossed the wall")
    print("WATER ",samples," probes, max extent ",max_extent,", equilibrium gap ",worst_gap,", failures ",failures)
    quit(1 if failures else 0)
