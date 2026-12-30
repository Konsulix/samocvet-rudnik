## A fossil growing its own ancestor inside its hollow. A single opaque
## metal mesh, with fluted roots gripping actual sites in the agate lining.
extends RefCounted

const Timber := preload("res://scripts/astra/wood_timber.gd")

var rng := RandomNumberGenerator.new()
var host: Timber
var origin: Vector3
var scale: float
var wind: float
var hand: float
var pin: Array[Vector3]
var grain := RandomNumberGenerator.new()
var buds: float

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var metal := PackedColorArray()
var indices := PackedInt32Array()

func _at(x: float, y: float, z: float) -> Vector3:
    return origin + host.axes*Vector3(x*hand,y*host.squash,z)*scale

func _local(p: Vector3) -> Vector3:
    var d := host.axes.transposed()*(p-origin)/scale
    return Vector3(hand*d.x,d.y/host.squash,d.z)

func _joint(first: int, n: int) -> void:
    for j in n:
        var a := first+j
        var b := first+(j+1)%n
        indices.append(a)
        indices.append(a+n)
        indices.append(b)
        indices.append(b)
        indices.append(a+n)
        indices.append(b+n)

# Transport a cross section along a crooked spine. Lobes twist along its
# length and terminate on a small fracture instead of a mathematical point.
func _wood(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, root: bool) -> void:
    var u := host.axes.z
    var phase := rng.randf()*TAU
    var tint := rng.randf()
    var torsion := rng.randf_range(-1.25,1.25)
    var initial := vertices.size()
    for i in path.size():
        var p := path[i]
        var tangent := (path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
        u = u.slide(tangent).normalized()
        if u.length_squared()<0.5:
            u = tangent.cross(host.axes.x).normalized()
        var v := tangent.cross(u)
        var f := float(i)/(path.size()-1)
        var exposure := (0.53+0.47*smoothstep(0.0,0.24,f))*(1.0-0.53*float(root)*f)
        for j in sides:
            var a := TAU*float(j)/sides+torsion*f
            var lobe := sin(a*5+phase+3.1*f)+0.62*sin(a*3+phase)
            var rr := radii[i]*scale*(1.0+0.125*lobe+rng.randf_range(-0.085,0.085))
            var out := u*cos(a)+v*sin(a)
            vertices.append(p+out*rr)
            normals.append(out)
            metal.append(Color(tint,exposure,0.49+0.29*lobe,rng.randf()))
        if i>0:
            _joint(initial+sides*(i-1),sides)
    var top := vertices.size()-sides
    for j in range(1,sides-1):
        indices.append(initial)
        indices.append(initial+j)
        indices.append(initial+j+1)
        indices.append(top)
        indices.append(top+j+1)
        indices.append(top+j)

func _root(start: Vector3, angle: float, radius: float, main: bool) -> void:
    var depth := rng.randf_range(0.34,0.92)
    var bed := host.wall_point(depth,angle)
    var target := bed+host.outward(depth,angle)*(radius*scale*0.68)
    var source := _local(start)
    var end := _local(target)
    var middle := source.lerp(end,0.49)
    middle.y += rng.randf_range(-0.082,0.089)
    middle.z += rng.randf_range(0.04,0.22)
    var spread := rng.randf_range(-0.17,0.17)
    var path := PackedVector3Array()
    var radii := PackedFloat32Array()
    for i in 12:
        var u := i/11.0
        var p := source.bezier_interpolate(source.lerp(middle,0.72),middle,end,u)
        p.y += sin(PI*u)*sin(9*u)*spread*0.38
        p.x += sin(u*TAU)*spread*0.42
        p.z += sin(12*u)*sin(PI*u)*0.043
        path.append(_at(p.x,p.y,p.z))
        radii.append(radius*(1.0-u*0.73+0.057*sin(u*13.0)))
    _wood(path,radii,10 if main else 6,true)
    if main and rng.randf()<0.67:
        _root(path[5],angle+rng.randf_range(-0.41,0.41),radius*0.49,false)

func _bud(p: Vector3, direction: Vector3) -> void:
    # Flattened octahedral growths at the tips. They share the metal
    # with the twig, but break into little planar facets.
    var u := direction.cross(host.axes.z).normalized()
    var size := scale*grain.randf_range(0.018,0.035)
    for i in grain.randi_range(1,3):
        var lean := grain.randf_range(-1.28,1.28)
        var angle := grain.randf_range(-1.04,1.04)
        var axis := direction.rotated(host.axes.z,lean)
        var a := u.rotated(host.axes.z,lean).rotated(axis,angle)
        var b := axis.cross(a)
        var origin_bud := p-axis*size*0.14
        var start := vertices.size()
        var length := grain.randf_range(1.37,2.77)
        for v: Vector3 in [Vector3.ZERO,axis*length,axis+0.79*a,axis+0.26*b,axis-0.68*a,axis-0.32*b]:
            vertices.append(origin_bud+v*size)
            normals.append((v-axis).normalized())
            metal.append(Color(0.81,0.96,grain.randf_range(0.34,0.98),0.39))
        for j in 4:
            var k := start+j+2
            var m := start+((j+1)%4)+2
            indices.append(start)
            indices.append(k)
            indices.append(m)
            indices.append(start+1)
            indices.append(m)
            indices.append(k)

func _spray(start: Vector3, goal: Vector3, radius: float, level: int, sign_x: float) -> void:
    var base := _local(start)
    var limb := goal-base
    var reach := limb.length()
    if reach<0.043:
        return
    var count := 9 if level>1 else (6 if level==1 else 4)
    var points := PackedVector3Array()
    var girth := PackedFloat32Array()
    var sideways := Vector3(-limb.y,limb.x,0.0).normalized()
    var bend := rng.randf_range(-0.16,0.095)
    var yaw := rng.randf_range(-0.22,0.19)
    var phase := rng.randf_range(0.0,TAU)
    for i in count:
        var u := float(i)/(count-1)
        var p := base.lerp(goal,u)
        var arc := reach*sin(PI*u)
        p += sideways*arc*(bend+0.088*sin(8.7*u+phase)+rng.randf_range(-0.034,0.034))
        p.y -= arc*(0.16 if level==2 else 0.091)
        p.z += arc*(yaw+0.09*cos(11*u+phase))
        points.append(_at(p.x,p.y,p.z))
        girth.append(maxf(0.0048,radius*(1.0-0.88*u)*(1.0+0.16*cos(12*u))))
    _wood(points,girth,10 if level==2 else (7 if level==1 else 5),false)
    if level==0:
        if grain.randf()<buds:
            _bud(points[-1],(points[-1]-points[-2]).normalized())
        return
    var branches := rng.randi_range(4,6) if level==2 else rng.randi_range(2,3)
    var direction := Vector2(limb.x,limb.y).angle()
    for i in branches:
        var index := clampi(roundi((count-1)*(0.20+0.71*(i+rng.randf()*0.39)/branches)),1,count-2)
        var side := sign_x if i%2==0 else -sign_x
        var delta := rng.randf_range(0.44,1.16)*side
        var axis := Vector2.from_angle(direction+delta)
        axis.y = lerpf(axis.y,1.0,rng.randf_range(0.12,0.46))
        axis.x += 0.17*wind
        var size := reach*rng.randf_range(0.29,0.56)*(1.0-0.32*float(i)/branches)
        var aim := _local(points[index])+Vector3(axis.x,axis.y,rng.randf_range(-0.46,0.46))*size
        # The leading shoots run into the roof. Others turn along it.
        var radial := Vector2(aim.x,aim.y)
        if radial.length()>0.92:
            radial = radial.limit_length(rng.randf_range(0.86,1.01))
            aim.x = radial.x
            aim.y = radial.y
        _spray(points[index],aim,maxf(0.0098,girth[index]*rng.randf_range(0.49,0.76)),level-1,side)

func _oak() -> void:
    var foot := -PI*0.5+hand*rng.randf_range(-0.25,0.37)
    var base := host.wall_point(0.57,foot)
    var curve := rng.randf_range(0.51,1.27)
    var lift := rng.randf_range(-0.12,0.089)
    var lean := rng.randf_range(-0.27,0.19)
    var heave := rng.randf_range(-0.13,0.21)
    var sway := rng.randf_range(0.10,1.0)
    var guides := [
        _local(base+host.outward(0.57,foot)*scale*0.08),
        Vector3(0.06,-0.75,0.01),
        Vector3(-0.12*curve,-0.56,0.10),
        Vector3(-0.21*curve,-0.37,0.035),
        Vector3(-0.09,-0.18+lift,0.13),
        Vector3(0.024*curve,0.03+lift,0.06),
        Vector3(-0.051,0.17+lift,-0.015),
        Vector3(-0.15*curve,0.32,0.045),
        Vector3(-0.05,0.51,0.07),
        Vector3(0.081,0.63,-0.04),
        Vector3(0.24,0.75,0.02),
    ]
    for i in range(1,guides.size()):
        var height := i/10.0
        var guide: Vector3 = guides[i]
        guide.x = guide.x*sway + 0.62*guides[0].x*(1.0-height)
        guide.x += lean*sin(PI*height)+heave*sin(2.0*PI*height)
        guide.x += rng.randf_range(-0.061,0.061)
        guide.z += rng.randf_range(-0.092,0.099)
        guides[i] = guide
    var widths := [0.159,0.127,0.099,0.079,0.071,0.057,0.046,0.034,0.025,0.014,0.006]
    var path := PackedVector3Array()
    var beam := PackedFloat32Array()
    for i in range(guides.size()-1):
        var a: Vector3 = guides[maxi(0,i-1)]
        var b: Vector3 = guides[i]
        var c: Vector3 = guides[i+1]
        var d: Vector3 = guides[mini(i+2,guides.size()-1)]
        for j in 4:
            var t := j*0.25
            var v := b.cubic_interpolate(c,a,d,t)
            var f := (i+t)/10.0
            v.x += 0.31*wind*f+0.016*sin(30*f)
            v.z += 0.035*sin(16*f)
            path.append(_at(v.x,v.y,v.z))
            beam.append(lerpf(widths[i],widths[i+1],t)*(1.0+0.079*sin(49*f)))
    const SIDES := 21
    var row := vertices.size()+13*SIDES
    _wood(path,beam,SIDES,false)
    var front := row
    for j in range(row+1,row+SIDES):
        if vertices[j].z>vertices[front].z:
            front = j
    pin = [vertices[front],normals[front]]
    var feet := rng.randi_range(5,7)
    for i in feet:
        var phi := foot+hand*lerpf(-0.99,1.08,(i+rng.randf()*0.52)/feet)
        _root(path[rng.randi_range(3,7)],phi,rng.randf_range(0.041,0.058),true)
    # Spread the crown in unequal tiers with light showing between them.
    var aims := [
        Vector3(-0.79,-0.06,0.0),Vector3(0.77,-0.059,0.04),
        Vector3(-0.68,0.29,-0.03),Vector3(0.67,0.33,-0.08),
        Vector3(-0.46,0.59,0.04),Vector3(0.46,0.58,0.07),
        Vector3(-0.07,0.81,-0.06),
    ]
    var nodes := [12,15,20,22,27,29,33]
    for i in aims.size():
        var goal: Vector3 = aims[i]
        goal += Vector3(rng.randf_range(-0.07,0.08),rng.randf_range(-0.105,0.11),rng.randf_range(-0.15,0.15))
        goal.x += 0.29*wind*maxf(0.0,goal.y)
        goal.y += goal.x*wind*0.21
        var index: int = nodes[i]+rng.randi_range(-1,1)
        var r := maxf(0.022,beam[index]*rng.randf_range(0.58,0.79))
        _spray(path[index],goal,r,2,signf(goal.x))

func attach(sd: int, parent: Node3D, timber: Timber) -> void:
    rng.seed = sd
    grain.seed = sd^0x7d9132
    host = timber
    scale = host.width*host.hollow
    origin = host.centre(0.55)+host.axes*Vector3(host.drift.x,host.drift.y,0.0)
    hand = -1.0 if rng.randf()<0.5 else 1.0
    wind = rng.randf_range(-0.64,1.0)
    buds = grain.randf_range(0.15,0.53)
    _oak()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_COLOR] = metal
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/astra/wood_ancestor.gdshader")
    material.set_shader_parameter("mineral",load("res://assets/astra/wood_mineral.png"))
    material.set_shader_parameter("purity",rng.randf_range(0.20,0.94))
    mesh.surface_set_material(0,material)
    var tree := MeshInstance3D.new()
    tree.name = "Ancestor"
    tree.mesh = mesh
    parent.add_child(tree)
