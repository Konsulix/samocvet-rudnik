## One broken hollow nodule or both sides of the very same break. Both
## halves use the same outline, band fronts and fault at the cutting plane.
## Their outer backs and their final generations of quartz grow separately.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Rock := preload("res://scripts/astra/opal_rock.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var sd: int
var phase: float
var width: float
var depth: float
var radius: float
var shift: Vector2
var pair: bool
var margin: float
var n: int
var breakage: float
var left_pin := []
var fire_pin := []
var crystal_pin := []
var closing_extent := 0.0

func _init(seed_v: int) -> void:
    sd=seed_v
    rng.seed=sd ^ 0x55104fe
    noise.seed=rng.randi()
    noise.frequency=2.78
    noise.fractal_gain=0.46
    phase=rng.randf()*TAU
    width=rng.randf_range(0.79,1.005)
    depth=rng.randf_range(0.64,0.78)
    radius=rng.randf_range(0.896,1.06)
    shift=Vector2(rng.randf_range(-0.093,0.088),rng.randf_range(-0.074,0.088))

func ring(mesh: Surface) -> void:
    var j := mesh.points.size()-n
    for i in n:
        var a := j+i
        var b := j+(i+1)%n
        if j==1: mesh.triangle(0,a,b)
        else: mesh.quad(a-n,a,b,b-n)

func end(mesh: Surface, p: Vector3) -> void:
    var last := mesh.point(p,Color(0.73,0.4,0.1,1.0),Vector2(0.25,0))
    for i in n: mesh.triangle(last,last-n+(i+1)%n,last-n+i)
    mesh.smooth()

func shells(root: Node3D, stone: Rock, mat: ShaderMaterial, pose: Transform3D, hand: float) -> void:
    var coat := Surface.new()
    var outer := stone.skin
    var lip := PackedVector2Array()
    var cracks := PackedFloat32Array()
    var bends := PackedFloat32Array()
    var splits := PackedFloat32Array()
    var centre := shift*Vector2(hand,1)
    var mantle := 0.815-0.54*(margin-1.0)
    var base := 0.165
    var ledge := 0.0 if pair else 0.052
    for i in n:
        var a := TAU*i/n
        var dir := Vector2.from_angle(a)*Vector2(hand,1)
        var v := noise.get_noise_2dv(dir*0.68)
        var chip := noise.get_noise_2dv(dir*2.7)
        var edge := 1.0+0.14*v+0.036*chip+0.061*sin(phase+atan2(dir.y,dir.x)*3.0)
        var flank := maxf(0.0,dir.dot(Vector2.from_angle(phase)))
        edge-=breakage*smoothstep(0.69,1.0,flank)*(1.12+0.53*chip)
        lip.append(dir*Vector2(width*hand,1.0)*edge*radius)
        cracks.append(chip)
        bends.append(0.08*v+0.019*chip)
        var faults := 0.086*v+0.039*chip
        if not pair:
            faults+=0.12*dir.y+0.087*noise.get_noise_2dv(dir*1.52)
        splits.append(faults*hand)
    # The cavity floor sits below the broken rim. The outer wall of the
    # coat runs back under this floor, not through the whole nodule.
    coat.point(Vector3(centre.x,centre.y,-base),Color(0.53,0.54,0.25,1.0),Vector2(-0.17,0))
    var rows := 39 if pair else 54
    for j in rows:
        var t := float(j+1)/rows
        var bank := smoothstep(0.38,0.81,t)
        var trace := smoothstep(0.56,0.94,t)
        for i in n:
            var r := t*mantle
            var point := lip[i]*r+centre*(1.0-t)
            var same_face := point*Vector2(hand,1.0)
            var veins := noise.get_noise_2dv(same_face*1.47)
            var fine := noise.get_noise_2dv(same_face*4.8)
            var profile := t+0.036*veins+0.022*cracks[i]+0.066*bends[i]
            var knot := 0.5+0.5*sin(29.0*profile+phase+1.81*veins)
            var band := smoothstep(0.42,0.71,profile)
            var z := lerpf(-base,ledge+splits[i],band)
            z+=hand*(0.012*veins+0.006*fine+0.018*knot*bank*(1.0-trace))
            z-=(1.0-smoothstep(0.0,0.106,1.0-t))*0.027*hand
            var worn := smoothstep(0.86,1.005,profile)
            var shade := 0.46+0.51*bank+0.071*veins
            var ink := Color(shade,0.18+0.23*worn+0.12*fine,0.13*worn,trace)
            var grit := -0.29+0.29*worn+0.11*fine
            coat.point(Vector3(point.x,point.y,z),ink,Vector2(grit,profile))
        ring(coat)
    # Rear skin follows the same contour as the stone saddle.
    for j in range(10,0,-1):
        var t := float(j)/10.0
        for i in n:
            var p := lip[i]*(t*mantle)+centre*(1.0-t)
            var z := lerpf(-0.313,splits[i]-0.111,smoothstep(0.43,1.0,t))
            coat.point(Vector3(p.x,p.y,z),Color(0.42,0.7,0.2,0),Vector2(0.2,t))
        ring(coat)
    end(coat,Vector3(centre.x,centre.y,-0.313))
    outer.point(Vector3(centre.x,centre.y,-0.309),Color(0.39,0.58,0.4,1),Vector2(0.0,0))
    for j in 23:
        var t := float(j+1)/23
        var plane := smoothstep(mantle-0.053,mantle+0.028,t)
        for i in n:
            var point := lip[i]*t+centre*maxf(0,1.0-t/mantle)
            var grit := noise.get_noise_2dv(point*Vector2(hand,1.0)*6.7)
            var z := lerpf(-0.309,splits[i]-0.108,smoothstep(0.43*mantle,mantle,t))
            z+=plane*(0.108+(0.025+0.027*grit+0.037*cracks[i])*hand)
            var ink := Color(0.83+0.23*grit,0.35+0.29*cracks[i],0.26+0.38*grit,1.0)
            outer.point(Vector3(point.x,point.y,z),ink,Vector2(t-mantle+0.026,t))
        ring(outer)
    var rear := depth*(1.0 if hand>0 else 0.86)
    for j in 28:
        var a := 0.5*PI*(j+1)/29
        for i in n:
            var p := lip[i]*cos(a)
            var z := -rear*sin(a)+splits[i]*cos(a)
            var v := noise.get_noise_3d(p.x*hand,p.y,z*hand)
            var fine := noise.get_noise_3d(p.x*4.2,p.y*4.2,z*4.2)
            var erosion := 0.094*v+0.047*fine
            p*=1.0+erosion*smoothstep(0,0.45,a)
            z+=erosion*sin(a)
            outer.point(Vector3(p.x,p.y,z),Color(0.87+0.21*fine,0.71+0.37*v,0.3,1),Vector2(1.0,p.y))
        ring(outer)
    end(outer,Vector3(0,0,-rear))
    if pair:
        # Measure in the closing direction; a long lobe on one side
        # must not penetrate its counterpart on a narrow specimen.
        var normal := Vector3(cos(0.219)*hand,0.0,sin(0.219))
        for p in outer.points: closing_extent=maxf(closing_extent,p.dot(normal)+absf(p.y)*0.043)
    if hand<0:
        stone.strata*=Basis(Vector3.UP,PI)
        stone.paint(stone.material)
    stone.profile()
    stone.beneath(mat,Transform3D.IDENTITY)
    stone.mount(root,pose)
    var chart := Relief.new()
    chart.inside(mat,coat)
    mat.set_shader_parameter("wear",0.26)
    mat.set_shader_parameter("geode",true)
    mat.set_shader_parameter("cut_hand",hand)
    coat.create("OpalLining",mat,root,pose)
    if hand>0:
        left_pin=coat.anchor(pose,Vector3(-0.49*width,0.31,0.08))
    if hand<0 or not pair:
        fire_pin=coat.anchor(pose,Vector3(0.46*width,0.37,0.09))
    dust(root,chart,pose,centre,stone,hand)

# Let common Druzy choose clusters, grain axes and terminations. Each
# grain is then seated on the actual curved floor as a rigid unit.
func dust(root: Node3D, chart: Relief, pose: Transform3D, centre: Vector2, stone: Rock, hand: float) -> void:
    var grains := Batch.new()
    var gem := Facets.new(Vector3(centre.x,centre.y,-0.165),Basis.IDENTITY,0.94)
    var face := PackedVector3Array()
    for i in 26:
        var a := TAU*i/26.0
        var r := (0.432 if pair else 0.493)*radius*(1.0+0.094*sin(3.0*a+phase)+0.059*cos(7.0*a-phase))
        face.append(Vector3(r*width*cos(a),r*sin(a),0))
    gem.add(face,Vector3.BACK)
    var floor_gems: Array[Facets]=[gem]
    var style := {slope=-0.1,front=0.0,scale=2.05 if pair else 1.71,density=0.22}
    # Expose some of the lining in the heart and at two channels.
    var reserved := func(p: Vector3,_r: float) -> bool:
        var q := Vector2(p.x,p.y)-centre
        var valley := q.dot(Vector2.from_angle(phase))*0.84+0.067*noise.get_noise_2dv(4.0*q)
        return absf(valley)<0.046 and q.length()<0.206
    var on_lining := func(p: Vector3) -> bool: return chart.front(Vector2(p.x,p.y))>-0.31
    var coating := Druzy.new(sd ^ (0x41733 if hand<0 else 0),grains,floor_gems,{},style,reserved,on_lining)
    var best := -INF
    # Common six-sided quartz grain: four triangles on each of six faces.
    for first in range(0,grains.positions.size(),72):
        var foot := grains.positions[first+6]
        var pos := Vector2(foot.x,foot.y)
        var floor_z := chart.front(pos)
        var lift := floor_z+0.165
        # The last crystals branch into the void. Stretch along each
        # grain's own axis, correcting normals by the inverse transpose.
        # Batch.triangle may reverse the last two corners. The apex
        # is the common vertex of the opposite caps in either winding.
        var tip := grains.positions[first+10]
        if tip!=grains.positions[first+46] and tip!=grains.positions[first+47]:
            tip=grains.positions[first+11]
        var axis := (tip-foot).normalized()
        var gain := 0.13+0.91*grains.tints[first].g
        for k in range(first,first+72):
            var p := grains.positions[k]
            grains.positions[k]=p+axis*(p-foot).dot(axis)*gain+Vector3.BACK*lift
            var normal := grains.normals[k]
            grains.normals[k]=(normal-axis*normal.dot(axis)*gain/(1.0+gain)).normalized()
        for k in range(first+9,first+72,12):
            var p := grains.positions[k+1] if grains.positions[k+1].z>=grains.positions[k+2].z else grains.positions[k+2]
            var normal := pose.basis*grains.normals[k]
            if normal.z<0.44: continue
            var score := p.z-0.51*pos.distance_squared_to(centre+Vector2(0.017,-0.084))
            if score>best and hand>0:
                best=score
                crystal_pin=[pose*p,normal.normalized()]
    var tint := Vector3(0.24,0.71,1.21) if root.get_meta("palette")!="opal_honey" else Vector3(0.97,0.45,0.19)
    var style_mat := Grains.material(PackedVector4Array(),tint,
        {tint=Vector3(0.56,0.91,1.27),bounce=0.62},{shine=0.0,bounce=0.0})
    style_mat.set_shader_parameter("strata",stone.strata)
    style_mat.set_shader_parameter("stone",Rock.scan)
    style_mat.set_shader_parameter("relief",Rock.bumps)
    grains.finish(root,"Druzy",style_mat,"druzy")
    var crystals := root.get_child(-1) as MeshInstance3D
    crystals.transform=pose
    crystals.set_meta("opal_volume",grains.volume())
    crystals.set_meta("opal_grains",coating.coverage)

func grow(root: Node3D, plan: Dictionary, mat: ShaderMaterial) -> Dictionary:
    pair=plan.shape=="pair"
    margin=Rock.margin(root)
    breakage=Surface.damage(root.get_meta("integ"))
    n=128 if pair else 172
    var rotation := rng.randf_range(-0.24,0.24)
    var tilt := rng.randf_range(-0.19,-0.061)
    if pair:
        # Open the second face like a book. Its rim, stratigraphy and
        # cutting plane map back onto the first under a half-turn about Y.
        var slope := rng.randf_range(0.53,0.75)
        var apart := Vector3(1.025*radius*width+0.036,0,0)
        var hinge := Basis(Vector3.BACK,slope)
        var other := mat.duplicate() as ShaderMaterial
        for hand: float in [1.0,-1.0]:
            var pose := Transform3D(hinge*Basis(Vector3.UP,0.219*hand)*Basis(Vector3.RIGHT,tilt),
                hinge*(-hand*apart)+Vector3.BACK*0.04*hand)
            shells(root,Rock.new(sd,plan.rock),mat if hand>0 else other,pose,hand)
        var room := hinge.x*maxf(0.0,closing_extent+0.026-apart.x)
        for child in root.get_children():
            child.position+=room*(-1.0 if child.get_index()<3 else 1.0)
        left_pin[0]-=room
        crystal_pin[0]-=room
        fire_pin[0]+=room
    else:
        var pose := Transform3D(Basis(Vector3.BACK,rotation)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)
        shells(root,Rock.new(sd,plan.rock),mat,pose,1.0)
    return {body=left_pin,flash=fire_pin,druzy=crystal_pin}
