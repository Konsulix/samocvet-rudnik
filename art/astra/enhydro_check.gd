## Exercise the same material and node as the live card, under a scaled
## parent. The full gas sphere must clear all fourteen planes on every frame.
extends SceneTree

const Fluorite := preload("res://scripts/astra/fluorite.gd")
const Garnet := preload("res://scripts/astra/garnet.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
var failures := 0
var samples := 0
var worst_gap := INF
var least_pitch := INF
var least_roll := INF
var max_yaw := 0.0
var low_crest := INF
var high_crest := 0.0
var seed_id := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        if failures < 16: print("WATER FAIL ",seed_id," ",message)
        failures += 1

# At grazing angles a bubble pushes into the narrowest corners of the
# fissure. Check a spherical distribution of tilts and over-travel in each
# direction against the same plane offsets as the material.
func wall_gap(center: Vector3, axes: Vector3, cuts: PackedVector4Array, radius: float) -> float:
    var margin := axes-center.abs()
    var gap := margin[margin.min_axis_index()]-radius
    for wall in cuts:
        var n := Vector3(wall.x,wall.y,wall.z)
        gap = minf(gap,wall.w-n.dot(center)-radius)
    return gap

func sweep(drop: Enhydro) -> void:
    var travel := drop._ceiling(Vector3.RIGHT).x-drop._ceiling(Vector3.LEFT).x
    check(travel>drop.axes.x-drop.radius,"short travel on inversion")
    for j in 64:
        var y := (j-31.5)/32.0
        var r := sqrt(1.0-y*y)
        var up := Vector3(r*cos(j*2.39996),y,r*sin(j*2.39996))
        var ceiling := drop._ceiling(up)
        var edge := drop._contain(drop.axes*up*3.0)
        var gap := wall_gap(ceiling,drop.axes,drop.planes,drop.radius)
        var swept := wall_gap(edge,drop.axes,drop.planes,drop.radius)
        check(minf(gap,swept)>-0.00001,"gas intersects a bevel on inversion")
        check(ceiling.dot(up)>0.0,"gas settled below the pocket centre")

# At +/-60 degrees an axial pocket can keep the same end uppermost.
# Measure that response across its width, and full travel in sweep().
func tilt_span(drop: Enhydro) -> float:
    if drop.axial: return 2.0*minf(drop.axes.y,drop.axes.z)
    return 2.0*(drop.axes.x-drop.radius)

func inspect(drop: Enhydro, frame: Node3D, tilt: Basis, fps: int = 60) -> Vector3:
    var mat := drop.glass
    var shell: Vector4 = mat.get_shader_parameter("cavity")
    var cut: PackedVector4Array = mat.get_shader_parameter("wet_planes")
    var axes := Vector3(shell.x,shell.y,shell.z)
    var before: Vector3 = mat.get_shader_parameter("bubble")
    frame.basis = tilt.scaled(Vector3.ONE*0.386)
    var up := (tilt*drop.pocket).transposed()*Vector3.UP
    var target := drop._ceiling(up)
    var first := 0.0
    var crest := 0.0
    var settled := 0.0
    var center := before
    for i in ceili(2.5*fps):
        drop._process(1.0/fps)
        center = mat.get_shader_parameter("bubble")
        if i==0: first = before.distance_to(center)
        var gap := wall_gap(center,axes,cut,shell.w)
        worst_gap = minf(worst_gap,gap)
        check(gap>=-0.00001,"gas crossed a wall")
        samples += 1
        if absf(target.x-before.x)>0.05:
            var past := (center.x-target.x)/(target.x-before.x)
            if past>crest:
                crest = past
        if settled==0.0 and center.distance_to(target)<=0.05*before.distance_to(target):
            settled = float(i+1)/fps
    check(center.distance_to(target)<0.0001,"did not settle")
    if target.distance_to(before)>0.28:
        check(first>0.00001 and first<0.24*before.distance_to(target),"no lag")
    return Vector3(center.distance_to(before),crest,settled)

func yaw(drop: Enhydro, frame: Node3D, speed: float, fps: int) -> float:
    inspect(drop,frame,Basis.IDENTITY)
    var begin := drop.offset
    var drift := 0.0
    var lateral := 0.0
    var squash := 1.0
    for i in 3*fps:
        var angle := speed*minf(0.3,float(i+1)/fps)
        frame.basis = Basis(Vector3.UP,angle).scaled(Vector3.ONE*0.386)
        drop._process(1.0/fps)
        var move := drop.offset-begin
        drift = maxf(drift,absf(move.x))
        lateral = maxf(lateral,Vector2(move.y,move.z).length())
        squash = maxf(squash,drop.glass.get_shader_parameter("gas_squash"))
        var gap := wall_gap(drop.offset,drop.axes,drop.planes,drop.radius)
        worst_gap = minf(worst_gap,gap)
        check(gap>=-0.00001,"gas crossed a wall on yaw")
        samples += 1
    check(lateral>0.001,"no lateral movement")
    check(squash>1.0 and squash<=1.161,"missing or excessive squash")
    check(drop.glass.get_shader_parameter("gas_squash")==1.0,"gas stayed squashed")
    check(begin.distance_to(drop.offset)<0.0001,"yaw left the bubble pinned")
    return drift/(2.0*(drop.axes.x-drop.radius))

# Validate the actual point used by the game against the emitted triangles,
# including hopper risers and the new surfaces on broken corners.
func pin_on_face(drop: Enhydro, host: Fluorite.Cell) -> bool:
    var pin := drop.anchor(host.surface,host.center,host.size)
    var batch := Fluorite.Batch.new()
    host.draw(batch,0)
    var points := batch.positions
    for i in range(0,points.size(),3):
        var hit: Variant = Geometry3D.segment_intersects_triangle(
                pin[0]+pin[1]*0.25,pin[0]-pin[1]*0.25,points[i],points[i+1],points[i+2])
        if hit != null and pin[0].distance_to(hit) < 0.0001:
            return true
    return false

# Verify the eight corners of the entire enclosing box as well as the
# animated gas. Sample each damage tier, including the deep hopper floors.
func catalogue(last: int) -> void:
    var count := 0
    var axial_count := 0
    var pitch := INF
    var roll := INF
    var shortest := INF
    var smallest := INF
    var closest := INF
    var worst := 0
    for i in range(1,last+1):
        var f := Fluorite.new()
        f._arrange(i)
        if not f.genes.has("enhydro"): continue
        seed_id = i
        for condition: int in [100,80,60,30]:
            if condition < 100:
                f = Fluorite.new()
                f._arrange(i,condition)
            var host := f.cells[1] if f.habit == Fluorite.Habit.STAIR else f.cells[0]
            var drop := Enhydro.new()
            var mat := ShaderMaterial.new()
            mat.shader = load("res://shaders/astra/fluorite.gdshader")
            host.water_shape(drop)
            if drop.axial:
                axial_count += 1
                check(drop.pocket.x.angle_to(host.basis.y)<=deg_to_rad(20.001),"off crystal axis")
            drop.seal(mat)
            sweep(drop)
            check(pin_on_face(drop,host),"callout off host at %s" % condition)
            for k in 8:
                var corner := Vector3(1 if (k & 1) != 0 else -1,1 if (k & 2) != 0 else -1,1 if (k & 4) != 0 else -1)
                var p := drop.origin+drop.pocket*(drop.axes*corner)
                var q := (host.surface(p)[0]-host.center)/host.size
                var gap := q.length()-p.length()
                closest = minf(closest,gap)
                check(gap>0.001,"pocket breaks through host at %s" % condition)
            var room := 2.0*(drop.axes.x-drop.radius)
            var inv := drop.pocket.transposed()
            var a := drop._ceiling(inv*Vector3.UP.rotated(Vector3.RIGHT,1.05))
            var b := drop._ceiling(inv*Vector3.UP.rotated(Vector3.RIGHT,-1.05))
            var c := drop._ceiling(inv*Vector3.UP.rotated(Vector3.BACK,1.05))
            var d := drop._ceiling(inv*Vector3.UP.rotated(Vector3.BACK,-1.05))
            pitch = minf(pitch,a.distance_to(b)/tilt_span(drop))
            roll = minf(roll,c.distance_to(d)/tilt_span(drop))
            if drop.radius*host.size < smallest:
                smallest = drop.radius*host.size
                worst = i
            shortest = minf(shortest,room*host.size)
            count += 1
            drop.free()
    check(count>0,"no water pockets in sample")
    if count>=100:
        check(axial_count>0 and axial_count<count,"missing pocket orientation")
    check(pitch>0.2 and roll>0.2,"short travel in catalogue")
    print("WATER ",count," pockets, ",axial_count," axial, ",count*64," directions, min pitch ",pitch,", roll ",roll,", closest ",closest,
            ", shortest ",shortest,", smallest ",smallest," on ",worst)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() > 0: catalogue(int(args[0]))
    var frame := Node3D.new()
    root.add_child(frame)
    for id: int in [31,106,120,124,141,205,258,263,287,302,317,437,-1,-30,-88,-103,-150]:
        var seed_v := absi(id)
        seed_id = seed_v
        var stone := Fluorite.build(seed_v) if id>0 else Garnet.build(seed_v)
        check(stone is Enhydro,"missing inclusion")
        frame.transform = Transform3D.IDENTITY
        frame.add_child(stone)
        if stone is Enhydro:
            var drop := stone as Enhydro
            sweep(drop)
            inspect(drop,frame,Basis(Vector3.RIGHT,-1.05))
            var b := inspect(drop,frame,Basis(Vector3.RIGHT,1.05))
            least_pitch = minf(least_pitch,b.x/tilt_span(drop))
            inspect(drop,frame,Basis(Vector3.BACK,-1.05))
            var right := inspect(drop,frame,Basis(Vector3.BACK,1.05))
            least_roll = minf(least_roll,right.x/tilt_span(drop))
            for fps: int in [30,60,120]:
                inspect(drop,frame,Basis(Vector3.BACK,PI),fps)
                var rest := inspect(drop,frame,Basis.IDENTITY,fps)
                low_crest = minf(low_crest,rest.y)
                high_crest = maxf(high_crest,rest.y)
                check(rest.z>0.0 and rest.z<1.0,"slow return to the roof")
            var slow := yaw(drop,frame,0.2,60)
            var swing := yaw(drop,frame,3.84,60)
            var reverse := yaw(drop,frame,-3.84,60)
            check(slow>0.001 and slow<0.2 and swing>slow*3.0,"yaw speed response")
            check(minf(reverse,swing)>0.15,"short yaw travel: %s / %s"%[swing,reverse])
            for fps: int in [30,120]:
                check(absf(yaw(drop,frame,3.84,fps)-swing)<0.04,"frame-dependent flick")
            max_yaw = maxf(max_yaw,maxf(swing,reverse))
            if seed_v==258:
                print("WATER ",seed_v," pitch ",b.x," roll ",right.x,
                        " yaw slow/fast ",slow," / ",swing," radius ",drop.radius," half sizes ",drop.axes)
            for angle: float in [0.0,PI,PI/2,-PI/2,0.64,-0.97]:
                inspect(drop,frame,Basis(Vector3.BACK,angle))
            for i in 6:
                inspect(drop,frame,Basis.from_euler(Vector3(i*1.21,i*0.72,i*0.43)))
        stone.free()
    frame.free()
    check(least_pitch>0.20 and least_roll>0.20,"short travel")
    check(high_crest>0.01 and high_crest<0.25,"unexpected overshoot")
    print("WATER ",samples," frames, min wall gap ",worst_gap,
            ", min pitch ",least_pitch,", roll ",least_roll,", max yaw ",max_yaw,
            ", overshoot ",low_crest," to ",high_crest,", failures ",failures)
    quit(1 if failures else 0)
