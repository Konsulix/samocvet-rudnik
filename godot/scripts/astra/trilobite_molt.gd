## An impossible sequence of moults, each preserved inside the next.
## Two excavated axial troughs, then a complete, unbroken meraspis.
extends RefCounted

const Fossil = preload("res://scripts/astra/trilobite_shell.gd")
const Testa = preload("res://scripts/astra/trilobite_mesh.gd")

class Cast extends Testa:
    var frame := Transform3D.IDENTITY
    var open := false
    var span := 1.0
    var middle := 1.0
    var scarp := PackedInt32Array()

    # Keep the entire ventral shield. Lower the centre of each dorsal
    # segment into a dark seat and roll the two exposed lips inwards.
    func add(v: Vector3, dye: Color) -> void:
        if open:
            var t := clampf((Fossil.NECK-v.y)/(Fossil.NECK-Fossil.END),0.0,1.0)
            var a := span*middle*(0.229-0.042*t-0.018*t*t)
            var w := span*(0.646+0.052*sin(PI*t)-0.126*t*t)
            var r := absf(v.x)/a
            var f := maxf(0.0,(absf(v.x)-a)/(w-a))
            var lip := span*(0.393+0.014*sin(PI*t)-0.089*t*t)
            lip -= span*(0.188*Fossil.bell((t+0.023)*7.4)+0.163*Fossil.bell((t-1.03)*6.5))
            var wall := smoothstep(0.61,0.91,r)
            var rim := Fossil.bell((r-0.865)*9.0)
            var x := lerpf(lip,w,f) if r>=1.0 else lip*(1.0-pow(1.0-r,1.38))
            v.x = signf(v.x)*x
            if v.z>0.0:
                var spall := 0.0
                if r>0.54 and r<1.17:
                    spall = weather.get_noise_3dv(v*1.72)
                    v.x += 0.059*spall*rim
                    if r<0.92 and r>0.65 and v.z>0.22: scarp.append(p.size())
                v.z = lerpf(0.031+v.z*0.068,v.z,wall)+rim*(0.016+spall*0.076)
                dye.r *= (0.25+0.75*wall)*(1.0-0.30*rim)
                dye.g = maxf(dye.g,rim+spall)
                dye.b += 0.57*(1.0-wall)
        super.add(frame*v,dye)

    # Cleavage fragments grow out of the relief of the broken edges,
    # including inside the second chamber.
    func cleavage(rng: RandomNumberGenerator) -> void:
        var size := frame.basis.x.length()
        var count := 0
        var offset := rng.randi_range(0,scarp.size()-1)
        var direction := pose.basis.y.rotated(pose.basis.z,rng.randf_range(-0.49,0.49))
        for i in scarp.size():
            if count>=roundi(124*size): break
            var k := scarp[(offset+i)%scarp.size()]
            var point := p[k]
            var normal := n[k]
            var grade := weather.get_noise_3dv(point*(0.64/size))
            if rng.randf()>0.126+0.63*grade: continue
            var across := direction.cross(normal).normalized()
            var along := normal.cross(across)
            var axes := Basis(across,along,normal)*Basis(Vector3.BACK,rng.randf_range(-0.91,0.91))
            var scale_v := size*rng.randf_range(0.007,0.024)
            axes.z = axes.z*rng.randf_range(0.63,1.38)+axes.x*0.32
            axes.y *= rng.randf_range(0.88,1.91)
            axes.x *= rng.randf_range(0.39,0.86)
            var chip := Color(rng.randf_range(0.51,0.86),rng.randf_range(0.19,0.76),0.0,0.36)
            flake(point-normal*0.23*scale_v,axes*scale_v,chip)
            count += 1

    # One tall cleavage plane, one short step on its worn edge.
    func flake(q: Vector3, axes: Basis, tint: Color) -> void:
        var x := axes.x
        var y := axes.y
        var z := axes.z
        var a := q-x-y-z
        var b := q+x-y-z
        var d := q+x+y-z
        var e := q-x+y-z
        var cut := weather.get_noise_3dv(q*8.3)
        var lo := q-0.74*x-0.85*y+z*(0.39+cut*0.26)
        var hi := q-0.41*x+y*(0.65+0.42*cut)+z*1.08
        var top := q+x*(0.39+0.42*cut)+y*0.43+z*0.61
        var toe := q+x*0.72-y*0.67+z*(0.18+cut*0.25)
        face(lo,toe,top,hi,tint)
        var side := Color(tint.r*0.62,tint.g*0.46,0.16,0.0)
        face(a,b,toe,lo,side)
        face(b,d,top,toe,side)
        face(d,e,hi,top,side)
        face(e,a,lo,hi,side)
        face(a,e,d,b,side)

static func excavate(shell: Fossil) -> void:
    var mesh := shell.skin as Cast
    shell.shield()
    for side in [-1,1]:
        shell.eye(side)
        shell.genal(side)
    mesh.open = true
    mesh.span = shell.width
    mesh.middle = shell.axis
    shell.thorax()
    mesh.open = false
    shell.pygidium()
    shell.tubercles()
    mesh.cleavage(shell.rng)

static func younger(shell: Fossil, mesh: Cast, last: bool) -> Fossil:
    var rng := shell.rng
    var young := Fossil.new()
    young.configure(mesh,rng,last)
    young.width = shell.width
    young.axis = shell.axis
    young.crown = shell.crown
    young.sweep = shell.sweep
    young.cheek = shell.cheek
    young.tail_span = shell.tail_span
    young.damage = shell.damage*0.67
    young.segments = mini(8,shell.segments-2) if last else shell.segments-1
    var size := rng.randf_range(0.428,0.455)
    var turn := Basis(Vector3.BACK,rng.randf_range(-0.096,0.096))
    var place := Vector3(rng.randf_range(-0.012,0.012),-0.041,0.071)
    mesh.frame = (shell.skin as Cast).frame * Transform3D(turn*size,place)
    return young

static func layers(shell: Fossil, sd: int) -> Cast:
    var mesh := shell.skin as Cast
    shell.width = shell.rng.randf_range(1.04,1.14)
    shell.crown = minf(1.02,shell.crown)
    shell.cheek = minf(0.49,shell.cheek)
    excavate(shell)
    shell.pins.rachis = shell.pins.brow

    var cast := Cast.new()
    cast.setup(sd,mesh.wear*0.56)
    cast.pose = mesh.pose
    cast.sway = mesh.sway
    cast.bend = mesh.bend
    cast.skew = mesh.skew
    cast.crush = mesh.crush
    var inner := younger(shell,cast,false)
    excavate(inner)
    var first := younger(inner,mesh,true)
    mesh.wear *= 0.31
    first.sculpt()
    shell.pins.molt = first.pins.rachis
    shell.pins.instar = first.pins.brow
    return cast
