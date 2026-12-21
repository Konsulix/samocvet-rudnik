## Feather tracts in a common frame with +Z towards the nose. Most vanes
## lie directly on the scan. Only the free ends need extra geometry.
extends RefCounted

const Scan := preload("res://scripts/astra/skull_scan.gd")
const Growth := preload("res://scripts/astra/skull_growth.gd")
const STEPS := 13
# Centre line (height and slope), lower limit relative to that line,
# last row before the muzzle, scale relative to the wolf.
const PROFILE := {
    "wolf":[0.12,-0.10,-0.158,0.37,1.0], "bear":[0.03,0.20,-0.22,0.46,1.12],
    "alligator":[0.0,0.35,0.008,0.415,0.91], "mouflon":[-0.05,0.28,-0.4,0.37,0.95],
    "trex":[0.09,-0.29,-0.19,0.42,1.16], "spoonbill":[-0.10,0.17,-0.18,-0.22,0.58],
    "ram":[0.06,0.23,-0.40,0.29,0.96], "longhorn":[0.0,0.20,-0.41,0.40,1.0],
    "musk_ox":[0.0,0.18,-0.49,0.34,0.94], "fox":[0.0,-0.19,-0.14,0.43,0.97],
    "raven":[0.052,0.13,-0.26,0.08,0.76], "hornbill":[0.0,0.09,-0.31,-0.09,0.78],
    "horse":[0.09,-0.14,-0.14,0.35,0.91], "deer":[0.0,0.31,-0.34,0.27,0.96],
    "lion":[0.03,0.04,-0.16,0.48,1.1], "triceratops":[-0.16,-0.15,-0.19,0.34,1.08]
}
# Lower gum height and slope on scans with both jaws in one mesh.
const GUM := {
    "trex":Vector2(-0.355,-0.30), "horse":Vector2(-0.204,0.19),
    "alligator":Vector2(-0.247,0.24), "fox":Vector2(-0.218,0.025),
    "bear":Vector2(-0.195,0.17), "lion":Vector2(-0.221,0.02),
    "triceratops":Vector2(-0.307,-0.09)
}
var indices := PackedInt32Array()
var mesh := preload("res://scripts/astra/batch.gd").new()
var rng := RandomNumberGenerator.new()
var best := -INF
var pin := []

func dress(root: Node3D, growth: Growth, light: PackedByteArray, skin: ShaderMaterial) -> void:
    var g := growth.g
    var scan: Scan = growth.parts.cranium
    var bed: PackedFloat32Array = growth.crust.cranium
    var mount: bool = growth.lm.get("mount",false)
    var frame := Basis(Vector3.RIGHT,-PI*0.5) if mount else Basis.IDENTITY
    var pose := growth.basis*frame.transposed()
    var eye: Array = growth.lm.get("eye_front",Scan.FRILL_EYE)
    var socket := frame*Vector3(eye[0],eye[1],eye[2])
    var radius := float(growth.lm.get("eye_r",Scan.FRILL_RADIUS))
    var profile: Array = PROFILE[g.beast]
    var scale_v: float = profile[4]
    var k: float = g.feather_k
    var rear := -0.56 if g.beast=="mouflon" else -0.69
    var reach := lerpf(rear,profile[3],minf(k/0.75,1.0))+maxf(0.0,k-0.75)*0.17
    skin.set_shader_parameter("bird",g.feather_pal)
    skin.set_shader_parameter("lower_gum",GUM.get(g.beast,Vector2.ZERO))
    skin.set_shader_parameter("shield",g.beast=="triceratops")
    skin.set_shader_parameter("vertical",mount)
    skin.set_shader_parameter("socket",Vector4(socket.x,socket.y,socket.z,radius))
    skin.set_shader_parameter("to_coat",pose.transposed())
    skin.set_shader_parameter("profile",Vector4(profile[0],profile[1],reach,profile[2]))
    skin.set_shader_parameter("covert_scale",scale_v)
    rng.seed = growth.seed_v ^ 0x7ef1

    # Along a broken edge comb the vanes away from the darker, deeper
    # side of the fissure. Accumulate a gradient from incident triangles.
    var parting := PackedVector3Array()
    parting.resize(scan.verts.size())
    for i in range(0,scan.faces.size(),3):
        for j in 3:
            var a := scan.faces[i+j]
            var b := scan.faces[i+(j+1)%3]
            var delta := (scan.verts[b]-scan.verts[a])*(bed[a]-bed[b])
            parting[a] += delta
            parting[b] += delta
    var rows := {}
    for i in scan.verts.size():
        var p := frame*scan.verts[i]
        if g.beast=="triceratops" and p.y>0.036 and p.z>-0.15: continue
        if p.z>reach or light[2*i]<102 or bed[i]>0.49: continue
        if Vector3(absf(p.x),p.y,p.z).distance_to(socket)<radius*1.54: continue
        var dy := float(p.y-profile[0]-profile[1]*p.z)
        if dy<profile[2]: continue
        var radial := Vector3(p.x,dy,0).normalized()
        var n := frame*scan.normals[i]
        if n.dot(radial)<0.2: continue
        var back := 1.0-smoothstep(rear+0.12,rear+0.35*scale_v,p.z)
        var split := smoothstep(0.035,0.27,bed[i])
        var edge := smoothstep(0.73,0.96,absf(radial.x))
        if maxf(back,maxf(split,edge))<0.44: continue
        var row := floori((p.z-rear)/(0.139*scale_v))
        var col := floori(atan2(radial.x,radial.y)*2.23+row*0.5)
        var cell := Vector2i(row,col)
        var score := light[2*i]/255.0+0.24*n.dot(radial)+split*0.27
        if not rows.has(cell) or rows[cell][0]<score:
            rows[cell] = [score,i,p,radial,back,split]
    for cell: Vector2i in rows:
        var data: Array = rows[cell]
        var i: int = data[1]
        var p: Vector3 = data[2]
        var radial: Vector3 = data[3]
        var back: float = data[4]
        var split: float = data[5]
        var n := (frame*scan.normals[i]+radial*1.16).normalized()
        var flow := Vector3(0,-profile[1],-1)
        var away := (frame*parting[i]).slide(n).normalized()
        var along := (flow.slide(n).normalized()+away*split*0.67).normalized()
        if along.length_squared()<0.5: continue
        along = along.rotated(n,rng.randf_range(-0.14,0.14))
        var length := scale_v*(0.094+back*0.135)*rng.randf_range(0.81,1.12)
        length *= 1.0-0.31*split
        var span := length*rng.randf_range(0.18,0.236)
        if g.feather_pal==3: span *= 1.14
        var az := atan2(radial.x,radial.y)
        var z := p.z/scale_v
        var field := cos(7.5*z+1.26+0.76*cos(2.0*az))
        var large := 1.0-smoothstep(0.0,0.45*scale_v,p.z-socket.z-(0.18 if mount else 0.085)*scale_v)
        var shade := Color(rng.randf(),large,smoothstep(0.36,0.49,field),light[2*i]/255.0)
        _vane(pose*p,pose*n,pose*along,length,span,shade,split)
    if pin.is_empty():
        if k>=0.75: growth.marks.feather_k = growth.marks.form
        return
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

func _vane(p: Vector3,n: Vector3,along: Vector3,h: float,w: float,shade: Color,split: float) -> void:
    var across := along.cross(n).normalized()
    var curl := rng.randf_range(-0.92,0.92)
    var roll := rng.randf_range(-0.47,0.47)
    var rounded := rng.randf_range(0.51,0.88)
    var lift := rng.randf_range(0.12,0.25)+0.41*split
    var bend := rng.randf_range(-0.18,0.085)
    var start := mesh.positions.size()
    for j in STEPS+1:
        var t := j/float(STEPS)
        var spread := 0.012+0.988*pow(maxf(0.0,sin(PI*pow(t,1.09))),rounded)
        var spine := p+n*(h*t*(lift+bend*t*t)-0.004)+along*h*t+across*w*curl*t*t
        var tangent := (along+n*(lift+3.0*bend*t*t)+across*2.0*w*curl*t/h).normalized()
        var side := across.rotated(tangent,roll*t*t)
        var normal := side.cross(tangent).normalized()
        if j==8:
            var quality := spine.z+0.46*normal.z+0.31*h
            if quality>best:
                best = quality
                pin = [spine,normal]
        for x: float in [-1.0,0.0,1.0]:
            var coord := Vector2(x,t)
            var tip := spine+spread*w*(side*x*(1.0+0.11*x)-normal*0.21*absf(x))
            mesh.vertex(tip,(normal+side*0.49*x).normalized(),shade,coord)
        if j==0: continue
        for col in 2:
            var a := start+3*(j-1)+col
            indices.append_array(PackedInt32Array([a,a+3,a+1,a+1,a+3,a+4]))
