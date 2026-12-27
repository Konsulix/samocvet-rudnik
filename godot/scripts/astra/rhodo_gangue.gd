## Sparse pockets of juvenile spar and a single colony of the game's
## quartz on an open shoulder. Both contribute to the projected relief.
extends RefCounted

const Young = preload("res://scripts/astra/quartz_young.gd")
const Sites = preload("res://scripts/astra/rhodo_sites.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const CUBE := [
    [0,1,3,2],[4,6,7,5],[0,2,6,4],[1,5,7,3],[0,4,5,1],[2,3,7,6]
]
var grains := Batch.new()
var rng := RandomNumberGenerator.new()
var young: Young
var pin := []
var patches := []

func grow(number: int, bed: RefCounted, quartz: bool, side: float, sites: Sites) -> void:
    rng.seed = number
    if quartz:
        companion(number,sites,side)
        bed.chart.stamp(young.batch,2)
    # Pockets stay small and discontinuous. Keep the wide ledges clear
    # and keep the young rhombs close to the buried edge of the host.
    var offset := rng.randf_range(-1.0,1.0)
    var clusters := rng.randi_range(3,6)
    for i in clusters:
        var a := TAU*(float(i)+rng.randf_range(-0.25,0.25))/clusters+offset
        var rx := rng.randf_range(0.38,0.69)
        var center := Vector3(bed.width*cos(a)*rx,0.0,bed.depth*sin(a)*rx)
        var color := rng.randf_range(0.23,0.81)
        var span := rng.randf_range(0.051,0.12)
        var east := Vector3(rng.randf_range(-0.65,0.65),1,rng.randf_range(-0.51,0.51))
        var start := grains.positions.size()
        for j in rng.randi_range(8,21):
            var p := center + Vector3(rng.randfn(0,span),0,rng.randfn(0,span*0.69))
            var info: Vector4 = bed.chart.sample(p.x,p.z)
            if info.x< -0.35 or info.w<info.x+0.008 or info.y>info.x+0.009: continue
            p.y = info.x
            var dir := (east+Vector3(rng.randfn(0,0.27),0,rng.randfn(0,0.27))).normalized()
            var r := rng.randf_range(0.011,0.039)
            if variation(bed,p.x,p.z,p.y,r*1.35)>0.015+0.93*r: continue
            var at := sites.pin(Vector2(p.x,p.z))
            if at.is_empty() or at.normal.y<0.42: continue
            small_rhomb(at.position,dir,r,color)
        if grains.positions.size()>start:
            patches.append([start,grains.positions.size()])
    bed.chart.stamp(grains,1)

func companion(number: int, sites: Sites, hand: float) -> void:
    young = Young.new()
    young.rng.seed = number ^ 0x364bdd24
    young.cut.seed = number ^ 0x4ab67462
    var slot := sites.shoulder(hand)
    var p: Vector3 = slot[0]
    var radius := clampf(slot[2]*0.64,0.072,0.119)
    var axis := Vector3(clampf(p.x*0.52,-0.57,0.57),1.0,rng.randf_range(0.11,0.36)).normalized()
    var height := radius*rng.randf_range(4.09,5.06)
    young._add(p,axis,radius,height)
    var best := -INF
    var mesh := young.batch
    for i in range(0,mesh.positions.size(),3):
        var n := mesh.normals[i]
        var at := (mesh.positions[i]+mesh.positions[i+1]+mesh.positions[i+2])/3.0
        var score := at.y+0.25*at.z+0.071*n.z
        if n.z+0.25*n.y>0.23 and score>best:
            pin = [at,n]
            best = score
    # The low generation follows the fan rather than encircling the rock.
    for i in 23:
        var lean := Vector2.from_angle(i*2.4+rng.randf_range(-0.23,0.23))
        var q := Vector2(p.x,p.z)+lean*radius*rng.randf_range(0.83,2.1)
        var at := sites.pin(q)
        if at.is_empty() or at.normal.y<0.5 or at.position.y<p.y-0.128: continue
        if sites.rock.chart.sample(q.x,q.y).w<at.position.y+0.08: continue
        var r := radius*rng.randf_range(0.27,0.72)
        if not young._clear(at.position,r): continue
        var dir := (axis+Vector3(lean.x,0,lean.y)*rng.randf_range(0.15,0.76)).normalized()
        young._add(at.position,dir,r,r*rng.randf_range(2.28,4.78))

func reserve(root: Node3D, sites: Sites) -> void:
    for patch: Array in patches:
        reserve_group(root,sites,grains.positions,patch[0],patch[1])
    if not young: return
    var start := 0
    var mesh := young.batch
    for i in range(3,mesh.positions.size(),3):
        if mesh.coords[i].x!=mesh.coords[start].x:
            reserve_group(root,sites,mesh.positions,start,i)
            start = i
    reserve_group(root,sites,mesh.positions,start,mesh.positions.size())

func reserve_group(root: Node3D, sites: Sites, vertices: PackedVector3Array, start: int, end: int) -> void:
    var rect := Rect2(Vector2(vertices[start].x,vertices[start].z),Vector2.ZERO)
    for i in range(start,end):
        rect = rect.expand(Vector2(vertices[i].x,vertices[i].z))
    var q := rect.get_center()
    sites.reserve(root,Vector3(q.x,0,q.y),rect.size.length()*0.5+0.002)

func variation(bed: RefCounted, x: float, z: float, h: float, r: float) -> float:
    return maxf(maxf(absf(bed.bed_at(x-r,z)-h),absf(bed.bed_at(x+r,z)-h)),
            maxf(absf(bed.bed_at(x,z+r)-h),absf(bed.bed_at(x,z-r)-h)))

func small_rhomb(p: Vector3, dir: Vector3, r: float, color: float) -> void:
    var frame := Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,rng.randf()*TAU)
    var points := PackedVector3Array()
    grains.origin = p+dir*r*0.26
    grains.frame = frame
    grains.rotation = frame.get_rotation_quaternion()
    grains.height = 1.0
    grains.scale = r
    for i in 8:
        var v := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        v += Vector3(v.z,v.x,v.y)*0.35
        v.y *= 1.16
        points.append(v)
    var tint := Color(color,rng.randf(),1.0,1.0)
    for face: Array in CUBE:
        var a := points[face[0]]
        var b := points[face[1]]
        var c := points[face[2]]
        var d := points[face[3]]
        var n := (a+c)*0.5
        grains.local_tri(a,b,c,n,tint,Vector2.ZERO)
        grains.local_tri(a,d,c,n,tint,Vector2.ZERO)

func finish(root: Node3D, atlas: Texture2D) -> void:
    if young: young.finish(root,0.21,preload("res://assets/astra/quartz_growth.png"))
    if grains.positions.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/rhodo_gangue.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("mist",preload("res://assets/astra/rhodo_mist.png"))
    grains.finish(root,"Pocket",mat,"crystal")
