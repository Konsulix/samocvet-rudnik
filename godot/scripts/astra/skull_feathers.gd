## Feather tracts in a common frame with +Z towards the nose. Most vanes
## lie directly on the scan. Only the free ends need extra geometry.
extends RefCounted

const Scan := preload("res://scripts/astra/skull_scan.gd")
const Growth := preload("res://scripts/astra/skull_growth.gd")
const STEPS := 13
# Centre line (height and slope), lower limit relative to that line,
# last row before the muzzle, scale relative to the wolf.
const PROFILE := {
    "wolf":[0.12,-0.10,-0.166,0.37,1.0], "bear":[0.03,0.20,-0.22,0.46,1.12],
    "alligator":[0.0,0.35,0.008,0.415,0.91], "mouflon":[-0.05,0.28,-0.4,0.37,0.95],
    "trex":[0.09,-0.29,-0.19,0.42,1.16], "spoonbill":[-0.10,0.17,-0.18,-0.22,0.58],
    "ram":[0.06,0.23,-0.40,0.29,0.96], "longhorn":[0.0,0.20,-0.41,0.40,1.0],
    "musk_ox":[0.0,0.18,-0.49,0.34,0.94], "fox":[0.0,-0.19,-0.14,0.43,0.97],
    "raven":[0.052,0.13,-0.26,0.08,0.76], "hornbill":[0.0,0.09,-0.31,-0.09,0.78],
    "horse":[0.09,-0.14,-0.14,0.35,0.91], "deer":[0.0,0.31,-0.34,0.27,0.96],
    "lion":[0.03,0.04,-0.16,0.48,1.1], "triceratops":[-0.16,-0.15,-0.19,0.34,1.08]
}
# Finish the bridge and cheeks only as the coat reaches Fully Fledged.
# The bill and the frill have long, narrow ends in the scan frame.
const FULL := {"wolf":0.59, "ram":0.36, "deer":0.397, "raven":0.494, "triceratops":0.49}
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
    var reach := lerpf(rear,profile[3],minf(k/0.75,1.0))
    reach += (float(FULL.get(g.beast,profile[3]))-float(profile[3]))*smoothstep(0.55,0.75,k)
    reach += maxf(0.0,k-0.75)*(0.054 if g.beast=="wolf" else 0.17)
    skin.set_shader_parameter("bird",g.feather_pal)
    skin.set_shader_parameter("lower_gum",GUM.get(g.beast,Vector2.ZERO))
    skin.set_shader_parameter("canines",g.beast=="wolf")
    skin.set_shader_parameter("shield",g.beast=="triceratops")
    skin.set_shader_parameter("vertical",mount)
    skin.set_shader_parameter("socket",Vector4(socket.x,socket.y,socket.z,radius))
    skin.set_shader_parameter("to_coat",pose.transposed())
    skin.set_shader_parameter("profile",Vector4(profile[0],profile[1],reach,profile[2]))
    skin.set_shader_parameter("covert_scale",scale_v)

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
    var rims := {}
    for i in scan.verts.size():
        var p := frame*scan.verts[i]
        if g.beast=="triceratops" and p.y>0.036 and p.z>-0.15: continue
        if p.z>reach or light[2*i]<99 or bed[i]>0.32: continue
        var dy := float(p.y-profile[0]-profile[1]*p.z)
        if dy<profile[2]: continue
        if g.beast=="wolf" and p.y<lerpf(-0.02,0.046,smoothstep(0.27,0.47,p.z)): continue
        var radial := Vector3(p.x,dy,0).normalized()
        var n := frame*scan.normals[i]
        if n.dot(radial)<0.18: continue
        var rel := p-Vector3(signf(p.x)*socket.x,socket.y,socket.z)
        var orbit := rel.length()/radius
        # Short outward-facing tufts sit on the actual lip of the orbit.
        # Choose an exposed root per arc, never a point on the recessed wall.
        if orbit>0.72 and orbit<1.46 and bed[i]<0.16 and absf(p.x)>socket.x-0.42*radius:
            var angle := atan2(rel.y,rel.z)
            var sector := Vector2i(roundi(angle*2.85),int(signf(p.x)))
            var quality := absf(p.x)/radius-absf(orbit-1.04)+0.4*light[2*i]/255.0
            if not rims.has(sector) or rims[sector][0]<quality:
                rims[sector] = [quality,p,n,rel,angle]
        if orbit<1.13: continue
        var back := 1.0-smoothstep(rear+0.07,rear+0.39*scale_v,p.z)
        var split := smoothstep(0.026,0.24,bed[i])
        var edge := smoothstep(0.56,0.97,absf(radial.x))
        var fringe := 1.0-smoothstep(0.0,0.092*scale_v,reach-p.z)
        var large := 1.0-smoothstep(-0.19,0.33,(p.z-socket.z)/scale_v)
        var az := atan2(radial.x,radial.y)
        var row := floori((p.z-rear)/(0.145*scale_v)+0.24*sin(5.0*az))
        var col := floori(az*(3.25+1.6*(1.0-large))+row*0.52)
        var cell := Vector2i(row,col)
        var ruff := maxf(edge,maxf(split,back))
        var score := light[2*i]/255.0+0.21*n.dot(radial)+split*0.29+0.17*fringe+0.13*ruff
        if not rows.has(cell) or rows[cell][0]<score:
            rows[cell] = [score,i,p,radial,back,split,large,ruff,rel,fringe]
    var train := []
    for cell: Vector2i in rows:
        var data: Array = rows[cell]
        var i: int = data[1]
        # Extending the coat must not reshuffle already exposed feathers.
        rng.seed = growth.seed_v ^ 0x7ef1 ^ (i*7919)
        var p: Vector3 = data[2]
        var radial: Vector3 = data[3]
        var back: float = data[4]
        var split: float = data[5]
        var large: float = data[6]
        var ruff: float = data[7]
        var rel: Vector3 = data[8]
        var fringe: float = data[9]
        var n := (frame*scan.normals[i]+radial*1.38).normalized()
        var flow := Vector3(0,-profile[1]-0.09*ruff,-1)
        var away := (frame*parting[i]).slide(n).normalized()
        var along := (flow.slide(n).normalized()+away*split*0.68).normalized()
        if along.length_squared()<0.5: continue
        var lifted := rng.randf()<0.14
        var turn := 0.42 if lifted else 0.19
        along = along.rotated(n,rng.randf_range(-turn,turn))
        var length := scale_v*(0.112+0.146*large+0.084*back)*rng.randf_range(0.77,1.22)
        length *= 1.0-0.49*split
        # A feather growing on the brow either skirts the orbit or stays short.
        var closest := clampf(-rel.dot(along),0.0,length)
        if (rel+along*closest).length()<radius*1.18:
            along = (along+rel.slide(n).normalized()*1.23).normalized()
            length = minf(length,radius*0.85)
            large = 0.0
        var span := length*rng.randf_range(0.139,0.198)
        var az := atan2(radial.x,radial.y)
        var z := p.z/scale_v
        var field := cos(7.5*z+1.26+0.76*cos(2.0*az))
        var shade := Color(rng.randf(),large,smoothstep(0.29,0.56,field),light[2*i]/255.0)
        var lift := 0.14*ruff+0.65*split+(0.44 if lifted else 0.0)
        if g.feather_pal==3:
            shade.b = 0.0
            if large>0.43 and split<0.44 and length>0.165*scale_v:
                # Rank potential eyes by clearance and exposure, then space
                # them by their projected positions on the finished vane.
                var merit := shade.a+0.44*(pose*n).z+0.23*large+0.12*shade.r
                train.append([merit,p,n,along,length,shade,back])
        _vane(pose*p,pose*n,pose*along,length,span,shade,lift,back)
        # A fine, shorter neighbour breaks up the outside edge of each tuft.
        if maxf(ruff,fringe)>0.51 and rng.randf()<0.68:
            var stray := along.rotated(n,rng.randf_range(-0.56,0.56))
            shade.r = rng.randf()
            _vane(pose*p,pose*n,pose*stray,length*0.77,span*0.61,shade,lift+0.28,back)
    rng.seed = growth.seed_v ^ 0x7ef1
    if not train.is_empty(): _train(train,pose,scale_v)
    if g.beast=="wolf" and reach>-0.31 and growth.parts.has("mandible"):
        _chin(growth,pose,reach)
    for data: Array in rims.values():
        var p: Vector3 = data[1]
        var n: Vector3 = (data[2]+Vector3.RIGHT*signf(p.x)*1.7).normalized()
        var outward: Vector3 = Vector3(0,data[3].y,data[3].z).normalized()
        var axis := (outward+Vector3.FORWARD*0.34).slide(n).normalized()
        var length := radius*rng.randf_range(0.35,0.64)
        var shade := Color(rng.randf(),0.0,0.0,0.85)
        if g.feather_pal==0: shade.b = smoothstep(0.29,0.56,0.55+0.28*sin(data[4]))
        _vane(pose*p,pose*n,pose*axis,length,length*0.29,shade,0.50,0.0)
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

# Keep the small feathers under the tooth row when the jaw opens.
func _chin(growth: Growth,pose: Basis,reach: float) -> void:
    var jaw: Scan = growth.parts.mandible
    var joint: Array = growth.lm.hinge
    var hinge := Vector3(joint[0],joint[1],joint[2])
    var opened := Basis(Vector3.RIGHT,growth.lm.open*0.68) if growth.g.maw else Basis.IDENTITY
    var rows := {}
    for i in jaw.verts.size():
        var p := hinge+opened.transposed()*(jaw.verts[i]-hinge)
        if p.z>reach or p.y>-0.213-0.027*p.z or absf(p.x)<0.06: continue
        var n := opened.transposed()*jaw.normals[i]
        var exposure := signf(p.x)*n.x-0.54*n.y
        if exposure<0.44: continue
        var cell := Vector2i(floori(11.0*p.z),int(signf(p.x)))
        var merit := exposure+1.5*absf(p.x)+rng.randf()*0.13
        if not rows.has(cell) or rows[cell][0]<merit:
            rows[cell] = [merit,i,p,n]
    for data: Array in rows.values():
        var p: Vector3 = data[2]
        var n: Vector3 = data[3]
        var axis := Vector3.FORWARD.slide(n).normalized().rotated(n,rng.randf_range(-0.3,0.3))
        var length := rng.randf_range(0.113,0.18)
        var shade := Color(rng.randf(),0.19,0.0,0.90)
        if growth.g.feather_pal==0: shade.b = smoothstep(0.32,0.56,cos(7.5*p.z+0.65))
        _vane(pose*jaw.verts[data[1]],pose*opened*n,pose*opened*axis,length,length*0.18,shade,0.18,0.0)

func _train(candidates: Array,pose: Basis,scale_v: float) -> void:
    candidates.sort_custom(func(a,b): return a[0]>b[0])
    var centres := PackedVector3Array()
    for data: Array in candidates:
        var p: Vector3 = pose*data[1]
        var n: Vector3 = pose*data[2]
        var along: Vector3 = pose*data[3]
        var h := clampf(data[4]*1.41,0.334*scale_v,0.451*scale_v)
        var centre := p+h*(0.72*along+0.29*n)
        var clearance := INF
        for other in centres:
            clearance = minf(clearance,centre.distance_to(other))
        if clearance<scale_v*0.32: continue
        centres.append(centre)
        var shade: Color = data[5]
        shade.b = 1.0
        _vane(p,n,along,h,h*0.23,shade,0.72,data[6],true)
        if centres.size()==6: break

func _vane(p: Vector3,n: Vector3,along: Vector3,h: float,w: float,shade: Color,ruffle: float,back: float,eye := false) -> void:
    var across := along.cross(n).normalized()
    var curl := rng.randf_range(-0.92,0.92)
    var roll := rng.randf_range(-0.47,0.47)
    var rounded := rng.randf_range(0.46,0.74) if h>0.083 else 0.42
    var lift := rng.randf_range(0.13,0.22)+0.38*ruffle
    var bend := rng.randf_range(-0.16,0.06)-0.07*back
    var fall := Vector3.DOWN*back*rng.randf_range(0.09,0.46)
    if eye:
        rounded = 0.44
        roll *= 0.42
        curl *= 0.56
    var start := mesh.positions.size()
    for j in STEPS+1:
        var t := j/float(STEPS)
        var spread := 0.012+0.988*pow(maxf(0.0,sin(PI*pow(t,1.81 if eye else 1.09))),rounded)
        var spine := p+n*(h*t*(lift+bend*t*t)-0.004)+along*h*t+across*w*curl*t*t
        spine += fall*h*t*t*t
        var tangent := (along+fall*3.0*t*t+n*(lift+3.0*bend*t*t)+across*2.0*w*curl*t/h).normalized()
        var side := across.slide(tangent).normalized().rotated(tangent,roll*t*t)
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
