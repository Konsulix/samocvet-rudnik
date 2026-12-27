## A crystal growing along a pair of curved cleavage surfaces.
## Coordinates are in half-lengths. The shader intersects these same
## quadrics, bounded by the straight sectors of the outline below.
extends RefCounted

const Batch = preload("res://scripts/astra/batch.gd")
const SIDE := 64
const BASE := Vector3(1.6,0.5,1.6)
var layers := Batch.new()
var rng := RandomNumberGenerator.new()
var samples := PackedByteArray()
var wing := false
var damage := 0
var limit := 1.0
var anchor := Vector3.ZERO
var normal := Vector3.ZERO
var curvature := Vector3(0.43,-0.239,0.127)

func _init(number: int, feathers := false) -> void:
    rng.seed = number
    samples.resize(SIDE*SIDE*SIDE*4)
    wing = feathers
    if wing: curvature = Vector3(-0.049,0.065,-0.032)

func rose(scale: float, hand: float) -> void:
    var axis := Vector3(hand*rng.randf_range(-0.27,0.24),rng.randf_range(0.63,1.12),1).normalized()
    var right := Vector3.UP.cross(axis).normalized()
    var up := axis.cross(right)
    var center := Vector3(0.043*hand,0.59*scale+0.04,-0.126)
    var a := rng.randf()*TAU
    var open := rng.randf_range(-0.067,0.119)
    # Four separate whorls. Alternate seams and change the cup angle
    # between generations. The outermost tips have already turned back.
    var count: Array[int] = [rng.randi_range(7,9),rng.randi_range(6,8),rng.randi_range(5,6),rng.randi_range(4,5)]
    var spread := [1.01,0.797,0.507,0.21]
    var reach := [0.085,0.373,0.61,0.721]
    var width := [0.476,0.411,0.308,0.201]
    for j in 4:
        a += rng.randf_range(0.31,1.86)
        for k in count[j]:
            var phi: float = a+TAU*(k+rng.randf_range(-0.11,0.11))/count[j]
            var radial := right*cos(phi)+up*sin(phi)
            var across := radial.cross(axis).normalized()
            var root := center+(0.027*radial-axis*(0.127-0.032*j))*scale
            var tip := center+radial*float(spread[j])*scale*rng.randf_range(0.92,1.08)
            tip += axis*(float(reach[j])+open*(1.0-j/3.0)+rng.randf_range(-0.089,0.094))*scale
            tip += across*scale*rng.randf_range(-0.09,0.083)
            var swivel := hand*rng.randf_range(0.159,0.469)
            plate(root,tip,across,swivel,float(width[j])*scale*rng.randf_range(0.877,1.089),
                    scale*rng.randf_range(0.049,0.089)*(1.0-0.108*j),float(j)/3.0)
            if j==2 and k==0:
                mark(0.724)

# Separate blades of spar hang along the arch of a wing. Adjacent
# pairs can cross in silhouette without sharing a rigid root or a pivot.
func wings(hand: float) -> void:
    var span := rng.randf_range(0.885,1.04)
    var reach := rng.randf_range(0.92,1.061)
    var sweep := rng.randf_range(0.17,0.36)
    var tilt := rng.randf_range(0.116,0.284)
    var angle := rng.randf_range(0.054,0.242)
    for k in 2:
        var side := hand if k==0 else -hand
        var height := reach*(1.0 if k==0 else rng.randf_range(0.81,0.97))
        var shoulder := Vector3(0.14*side,0.49,-0.151)
        var turn := Basis(Vector3.BACK,side*(angle if k==0 else -angle*0.68))
        var stretch := Vector3(side*span,height,1.0)
        var count := rng.randi_range(6,8)
        var cross_at := rng.randi_range(2,count-3)
        for row in 2:
            var feathers := count if row==0 else 5
            for i in feathers:
                var t := (i+rng.randf_range(-0.09,0.09))/(feathers-1.0)
                var arc := sin(PI*t)
                var root: Vector3
                var tip: Vector3
                var width: float
                var depth: float
                if row==0:
                    var ix := 1.0 if i==cross_at else (-1.0 if i==cross_at+1 else 0.0)
                    var origin := t+ix*0.187
                    var end := t-ix*0.029
                    root = Vector3(0.371+0.285*(1.0-origin)+0.143*sin(PI*origin),
                            0.142+0.774*(1.0-origin),0.11*ix)
                    tip = Vector3(1.125+0.436*sin(PI*end)-0.041*end,1.94-1.972*end,
                            -sweep*(1.0-end)+0.19*ix)
                    width = rng.randf_range(0.068,0.094)*(1.08-0.18*t)
                    depth = rng.randf_range(0.026,0.043)
                else:
                    root = Vector3(0.186+0.067*arc,0.007+0.247*(1.0-t),0.117)
                    tip = Vector3(0.552+0.174*arc+0.152*t,0.957-1.031*t,0.134+0.026*t)
                    width = rng.randf_range(0.061,0.085)
                    depth = rng.randf_range(0.032,0.057)
                tip.z += tip.y*(tilt if k==0 else -0.61*tilt)+0.162*arc-0.056*t
                tip += Vector3(rng.randf_range(-0.09,0.057),rng.randf_range(-0.08,0.078),rng.randf_range(-0.061,0.076))
                root = shoulder+turn*(root*stretch)
                tip = shoulder+turn*(tip*stretch)
                var across := (tip-root).cross(Vector3.BACK).normalized()
                var swivel := side*rng.randf_range(-0.297,0.621)
                plate(root,tip,across,swivel,width,depth,row*0.58+rng.randf_range(0,0.202))
                if row==0 and i==2 and k==1: mark(0.04)

func mark(t: float) -> void:
    t = minf(t,limit-0.06)
    var dims := layers.coords[-1]
    anchor = layers.origin+layers.frame*grid(0.0,t,1.0,dims)*layers.scale
    var u := -curvature.z*t/dims.x
    var v := -2.0*curvature.y*t+0.18*dims.y
    normal = layers.frame*Vector3(u,v,1.0).normalized()

func breadth(y: float) -> float:
    if wing:
        return minf(minf(0.91+0.65*y,0.98-0.39*y),1.77-1.71*y)
    return minf(minf(0.73+0.50*y,1.08-0.31*y),minf(2.10-1.60*y,4.07-3.85*y))

func grid(x: float, y: float, z: float, dims: Vector2) -> Vector3:
    var curve := curvature.x*x*x+curvature.y*y*y+curvature.z*x*y
    return Vector3(x*dims.x,y,curve+z*dims.y*(1.0-0.18*y))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,patina: Color,uv: Vector2) -> void:
    layers.local_tri(a,b,c,n,patina,uv)
    layers.local_tri(c,d,a,n,patina,uv)

func plate(start: Vector3, tip: Vector3, tangent: Vector3, roll: float, width: float, depth: float, heart: float) -> void:
    var length_v := tip.distance_to(start)*0.5
    var y := (tip-start).normalized()
    var z := tangent.cross(y).normalized()
    var frame := Basis(y.cross(z),y,z)*Basis(Vector3.UP,roll)
    layers.origin = (tip+start)*0.5-frame.z*(length_v*curvature.y)
    layers.frame = frame
    layers.rotation = frame.get_rotation_quaternion()
    layers.scale = length_v
    layers.height = length_v
    var dims := Vector2(width,depth)/length_v
    var tint := Color(rng.randf(),rng.randf_range(0.14,0.82),heart,0.0)
    var side := tint
    side.a = 1.0
    var rows := [-1.0,-0.74,-0.49,-0.21,0.0,0.233,0.4321,0.621,0.7907,0.87556,1.0]
    if wing: rows = [-1.0,-0.64,-0.3,0.0,0.06731,0.42,0.59848,0.775,1.0]
    # Keep the shaft and truncate the outer edge of the same plate.
    limit = 1.0
    if damage>0 and tint.r<0.24+0.157*damage:
        var chip: float = [0.0,0.17,0.53,1.16][damage]
        limit -= chip*(0.61+0.43*tint.g)
        while rows[-1]>limit: rows.pop_back()
        rows.append(limit)
    var first := layers.positions.size()
    var cols := 6 if wing else 10
    var last := PackedVector3Array()
    for j in rows.size():
        var ring := PackedVector3Array()
        var v := float(rows[j])
        var r := breadth(v)
        for i in range(cols+1):
            var u := (2.0*i/cols-1.0)*r
            ring.append(grid(u,v,1.0,dims))
            ring.append(grid(u,v,-1.0,dims))
            var k := i*2
            if j>0 and i>0:
                quad(last[k-2],last[k],ring[k],ring[k-2],Vector3.BACK,tint,dims)
                quad(last[k-1],last[k+1],ring[k+1],ring[k-1],Vector3.FORWARD,tint,dims)
            if j>0 and (i==0 or i==cols):
                var n := Vector3.LEFT if i==0 else Vector3.RIGHT
                quad(last[k],last[k+1],ring[k+1],ring[k],n,side,dims)
            if i>0 and (j==0 or j+1==rows.size()):
                var n := Vector3.DOWN if j==0 else Vector3.UP
                quad(ring[k-2],ring[k],ring[k+1],ring[k-1],n,side,dims)
        last = ring
    if damage>0:
        layers.film.resize(layers.positions.size())
        for i in range(first,layers.positions.size()): layers.film[i]=Vector2(limit,1)
    stamp(dims,tint)

# One filterable, 64³ impression of the layers. A transmitted ray can
# meet several petals. Do not iterate over the whole flower per pixel.
func stamp(dims: Vector2, tint: Color) -> void:
    var ny := ceili(layers.scale*58.0)
    var shade := clampf(0.51+layers.frame.z.y*0.26-layers.frame.z.x*0.21,0.0,1.0)
    for j in range(ny+1):
        var v := j*(1.0+limit)/ny-1.0
        var r := breadth(v)
        var nx := maxi(2,ceili(ny*r*dims.x))
        for i in range(nx+1):
            var u := (i*2.0/nx-1.0)*r
            var local := grid(u,v,0.0,dims)
            var p := layers.origin+layers.frame*local*layers.scale+BASE
            var half_h := layers.frame.z*layers.scale*dims.y*(1.0-0.18*v)
            for s in 3:
                var q := (p+half_h*(s-1))*20.0
                # The longest primaries may cross the volume boundary.
                # Never wrap such a tip onto the opposite wing.
                if q.x<0 or q.y<0 or q.z<0 or q.x>=SIDE or q.y>=SIDE or q.z>=SIDE: continue
                var key := (int(q.x)+SIDE*(int(q.y)+SIDE*int(q.z)))*4
                samples[key] = int(127.0*(v+1.0))
                samples[key+1] = int(255.0*shade)
                samples[key+2] = int(255.0*tint.b)
                samples[key+3] = 255

func impression() -> ImageTexture3D:
    var stack: Array[Image] = []
    const SLAB := SIDE*SIDE*4
    for i in SIDE:
        stack.append(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,samples.slice(i*SLAB,(i+1)*SLAB)))
    var volume := ImageTexture3D.new()
    var error := volume.create(Image.FORMAT_RGBA8,SIDE,SIDE,SIDE,false,stack)
    assert(error==OK)
    return volume

func finish(root: Node3D, atlas: Texture2D, grade: float) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/rhodo_petals.gdshader")
    mat.set_shader_parameter("map_bed",atlas)
    mat.set_shader_parameter("inside",impression())
    mat.set_shader_parameter("mist",preload("res://assets/astra/rhodo_mist.png"))
    mat.set_shader_parameter("skin",preload("res://assets/astra/rhodo_skin.png"))
    mat.set_shader_parameter("threads",preload("res://assets/astra/rhodo_vessels.png"))
    mat.set_shader_parameter("curve",curvature)
    mat.set_shader_parameter("wing",wing)
    mat.set_shader_parameter("grade",grade)
    layers.finish(root,"Pinions" if wing else "Corolla",mat,"crystal")
