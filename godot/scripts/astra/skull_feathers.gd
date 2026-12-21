## Curved, keeled vanes. Scatter once in scan space, with longer guard
## feathers at the occiput. The growing mantle advances towards the nose.
extends RefCounted

const Scan := preload("res://scripts/astra/skull_scan.gd")
const Growth := preload("res://scripts/astra/skull_growth.gd")
const STEPS := 12
var indices := PackedInt32Array()
var mesh := preload("res://scripts/astra/batch.gd").new()
var rng := RandomNumberGenerator.new()
var best := -INF
var pin := []

func dress(root: Node3D, growth: Growth, light: PackedByteArray) -> void:
    var g := growth.g
    var scan: Scan = growth.parts.cranium
    var bed: PackedFloat32Array = growth.crust.cranium
    var mount: bool = growth.lm.get("mount",false)
    var bird: bool = g.beast in ["raven","hornbill","spoonbill"]
    var eye: Array = growth.lm.get("eye_front",[0.29,-0.09,-0.14])
    var socket := Vector3(eye[0],eye[1],eye[2])
    var radius := float(growth.lm.get("eye_r",0.086))
    var k: float = g.feather_k
    rng.seed = growth.seed_v ^ 0x7ef1
    var spacing := (0.113 if not bird else 0.078)*(1.16-0.31*k)
    var cells := {}
    var rear := {}
    for i in scan.verts.size():
        var p := scan.verts[i]
        var n := scan.normals[i]
        if light[2*i]<122: continue
        if Vector3(absf(p.x),p.y,p.z).distance_to(socket)<radius*1.05: continue
        # The mask wraps the temples before crossing the bridge.
        var u := (0.67-p.y)/1.20 if mount else (p.z+0.725)/1.40
        var brow := p.z if mount else (p.y+0.18 if bird else p.y)
        if brow < -0.18+0.25*u: continue
        if mount:
            if p.y < socket.y-0.18*k or (p.z>socket.z-0.02 and p.y<socket.y+0.14): continue
        elif p.z > socket.z-0.065+0.11*k or (bird and p.z>socket.z-0.06): continue
        var cell := Vector3i((p/spacing).floor())
        if not rear.has(cell): rear[cell] = i
        if bed[i]>0.64: continue
        if u>k*(0.31 if bird else 0.46)+0.074+0.10*brow: continue
        if not cells.has(cell) or light[2*i]>light[2*int(cells[cell])]: cells[cell] = i
    # Even a tiny remnant on a very narrow skull gets a few coverts.
    if cells.size()<4:
        var by_depth := rear.values()
        by_depth.sort_custom(func(a: int,b: int) -> bool:
            return scan.verts[a].y>scan.verts[b].y if mount else scan.verts[a].z<scan.verts[b].z)
        for i: int in by_depth.slice(0,4): cells[Vector3i((scan.verts[i]/spacing).floor())] = i
    for i: int in cells.values():
        var p := scan.verts[i]
        var side := signf(p.x)
        var back := smoothstep(-0.02,0.64,p.y if mount else -p.z)
        var coat := Vector3(p.x*2.7,0.41,1.0) if mount else Vector3(p.x*2.7,0.60,-0.32)
        var n := (scan.normals[i]*0.55+coat.normalized()).normalized()
        var flow := Vector3(side*1.07,-0.82,-0.56) if mount else Vector3(0.28*side,-0.32,-1.0)
        var along := flow.slide(n)
        if along.length_squared()<0.02: along = Vector3.RIGHT.slide(n) if absf(n.y)>0.8 else Vector3.DOWN.slide(n)
        along = along.normalized().rotated(n,rng.randf_range(-0.19,0.19))
        var length := (0.11+0.20*back+0.17*k)*rng.randf_range(0.81,1.21)
        if bird: length *= 0.75
        if mount: length *= 1.12
        var span := length*rng.randf_range(0.155,0.204)
        if g.feather_pal==3: span *= 1.18
        _vane(growth.basis*p,growth.basis*n,growth.basis*along,length,span,back)
    if pin.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/skull_feathers.gdshader")
    mat.set_shader_parameter("bird",g.feather_pal)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = mesh.positions
    arrays[Mesh.ARRAY_NORMAL] = mesh.normals
    arrays[Mesh.ARRAY_TEX_UV] = mesh.coords
    arrays[Mesh.ARRAY_COLOR] = mesh.tints
    arrays[Mesh.ARRAY_INDEX] = indices
    var plumes := MeshInstance3D.new()
    plumes.name = "Plumage"
    plumes.mesh = ArrayMesh.new()
    plumes.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    plumes.mesh.surface_set_material(0,mat)
    root.add_child(plumes)
    growth.marks.skin = [pin]
    if k>=0.75: growth.marks.feather_k = [pin]

func _vane(p: Vector3,n: Vector3,along: Vector3,h: float,w: float,back: float) -> void:
    var across := along.cross(n).normalized()
    var curl := rng.randf_range(-0.58,0.58)
    var lift := rng.randf_range(0.24,0.46)
    var shade := Color(rng.randf(),back,rng.randf(),1.0)
    var start := mesh.positions.size()
    for j in STEPS+1:
        var t := j/float(STEPS)
        var spread := 0.055+0.945*pow(maxf(0.0,sin(PI*pow(t,1.24))),0.56)
        var spine := p+n*(h*t*(lift-0.38*t)-0.011)+along*h*t+across*w*curl*t*t
        var tangent := (along+n*(lift-0.76*t)+across*2.0*w*curl*t/h).normalized()
        var normal := across.cross(tangent).normalized()
        if j==8:
            var quality := spine.z+0.46*normal.z+0.31*h
            if quality>best:
                best = quality
                pin = [spine,normal]
        for x: float in [-1.0,0.0,1.0]:
            var coord := Vector2(x,t)
            var tip := spine+spread*w*(across*x*(1.0+0.11*x)-normal*0.18*absf(x))
            mesh.vertex(tip,(normal+across*0.39*x).normalized(),shade,coord)
        if j==0: continue
        for col in 2:
            var a := start+3*(j-1)+col
            indices.append_array(PackedInt32Array([a,a+3,a+1,a+1,a+3,a+4]))
