## One fractured block, including its bottom. The upper envelope is
## rasterised on the worker for planting and for the two transmitted rays.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const SIDE := 40
const GRID := 128
const CENTER := (GRID-1)*0.5
const STONE := preload("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg")
const RELIEF := preload("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg")

var width: float
var depth: float
var thickness: float
var slope: float
var pitch: float
var hollow: float
var phase: float
var rock_type: int
var surface: ImageTexture
var bedding: Vector4
var joint: Vector4
var points := PackedVector3Array()
var normals := PackedVector3Array()
var tints := PackedColorArray()
var indices := PackedInt32Array()
var envelope := PackedFloat32Array()
var supports := PackedInt32Array()
var contact := PackedByteArray()
var faults := PackedVector3Array()
var ids := {}
var rng := RandomNumberGenerator.new()
var crag := FastNoiseLite.new()
var grit := FastNoiseLite.new()

func _init(seed_v: int, w: float, d: float, h: float, wall: float, stone: int) -> void:
    rng.seed = seed_v ^ 0x4ab7968
    width = w
    depth = d
    thickness = h
    hollow = wall
    rock_type = stone
    slope = _f(-0.2,0.2)
    pitch = _f(0.095,0.235)
    phase = _f(-7,7)
    crag.seed = rng.randi()
    crag.frequency = _f(2.4,4.0)
    crag.fractal_octaves = 3
    grit.seed = rng.randi()
    grit.frequency = _f(10.0,15.0)
    grit.fractal_octaves = 3
    bedding = Vector4(-slope+_f(-0.24,0.24),1.0,pitch+_f(-0.24,0.24),_f(0.19,0.68)*h)
    joint = Vector4(_f(0.53,1.05),_f(-0.83,0.83),_f(-0.78,0.78),_f(-0.6,0.6))
    # Broad joint faces, secondary blows to the underside and a few bites
    # out of the lip. Planes are scaled to dot(n,p) <= 1 on a unit block.
    var sides := rng.randi_range(7,10)
    var direction := _f(0,TAU)
    for i in sides:
        var a := direction+TAU*(i+_f(-0.26,0.26))/sides
        faults.append(Vector3(cos(a),_f(-0.29,0.11),sin(a))/_f(0.79,1.04))
    for i in 6:
        var a := direction+TAU*(i+_f(-0.32,0.32))/6.0
        faults.append(Vector3(cos(a),_f(-1.3,-0.58),sin(a))/_f(1.02,1.47))
    for i in rng.randi_range(2,5):
        var a := _f(0,TAU)
        faults.append(Vector3(cos(a),_f(0.27,0.54),sin(a))/_f(1.10,1.39))
    faults.append(Vector3(_f(-0.45,0.35),-1.0,_f(-0.45,0.45))/_f(0.81,1.08))
    _mesh()
    envelope.resize(GRID*GRID)
    envelope.fill(-4.0)
    contact.resize(envelope.size())
    supports = _raster(points,indices,envelope)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _vertex(key: Vector3i) -> int:
    if ids.has(key):
        return ids[key]
    var id := points.size()
    ids[key] = id
    var ray := Vector3(key)
    for i in 3:
        if absi(key[i])<SIDE:
            ray[i] += _f(-0.52,0.52)
    ray /= float(SIDE)
    var s := ray.y
    for n in faults:
        s = maxf(s,ray.dot(n))
    var q := ray/s
    var height := 0.5*(q.y-1.0)
    var site := Vector3(width*q.x,thickness*height,depth*q.z)
    var broad := crag.get_noise_3dv(site)
    var chip := grit.get_noise_3dv(site)
    var seam := bedding.dot(Vector4(site.x,site.y+slope*site.x-pitch*site.z,site.z,1.0))
    seam += 0.038*broad+0.019*chip
    var rift := joint.dot(Vector4(site.x,site.y,site.z,1.0))+0.031*broad
    var gap := maxf(0.0,1.0-absf(seam)*16.0)
    var fracture := smoothstep(-0.49,0.34,broad+0.33*sin(phase+2.7*site.z))
    var split := maxf(0.0,1.0-absf(rift)*26.0)*fracture
    var soft := smoothstep(-0.62,0.4,broad+0.22*sin(phase))
    var weather := smoothstep(0.19,0.93,q.y+0.38*broad+0.16*chip)
    var torn := 0.26+0.68*soft*soft
    var jag := (0.064*broad+0.039*chip)*torn
    var notch := (0.014+0.053*soft)*gap+0.043*split
    var broken := jag-notch-0.024*soft*smoothstep(-0.01,0.05,seam)
    site.x += q.x*broken
    site.z += q.z*broken
    site.y += slope*site.x-pitch*site.z + q.y*(jag-0.52*notch)
    # A vug is cut into a higher, upturned bed. Its buttresses narrow
    # toward the front, leaving a hollow between the opposed teeth.
    if hollow>0.0:
        var tilt := 0.23*sin(phase)
        var throat := absf(q.x+tilt*q.z)
        var lip := throat+maxf(0.0,-q.z-0.14)*(0.72+0.18*cos(phase))
        var bank := smoothstep(0.26,1.0,lip+0.156*broad+0.043*chip)
        site.y += hollow*bank*(0.93-tilt*q.x)*smoothstep(-0.94,0.89,q.y)
    site.y += 0.046*sin(3.1*site.x+phase+1.4*site.z)
    points.append(site)
    normals.append(Vector3.ZERO)
    tints.append(Color(weather,0.5+0.49*broad,1.0-0.48*gap-0.49*split,soft))
    return id

func _triangle(a: int,b: int,c: int) -> void:
    var n := (points[c]-points[a]).cross(points[b]-points[a])
    normals[a] += n
    normals[b] += n
    normals[c] += n
    indices.append(a)
    indices.append(b)
    indices.append(c)

func _mesh() -> void:
    # Each boundary point belongs to one vertex, even at the eight corners.
    for axis in 3:
        for sign_v: int in [-1,1]:
            var previous := PackedInt32Array()
            for j in range(-SIDE,SIDE+1,2):
                var row := PackedInt32Array()
                for i in range(-SIDE,SIDE+1,2):
                    var key := Vector3i.ZERO
                    key[axis] = SIDE*sign_v
                    key[(axis+1)%3] = i
                    key[(axis+2)%3] = -j*sign_v
                    row.append(_vertex(key))
                    if row.size()<2 or previous.is_empty():
                        continue
                    var k := row.size()-1
                    var a := previous[k-1]
                    var b := previous[k]
                    var c := row[k]
                    var d := row[k-1]
                    if points[a].distance_squared_to(points[c])<points[b].distance_squared_to(points[d]):
                        _triangle(a,b,c)
                        _triangle(a,c,d)
                    else:
                        _triangle(a,b,d)
                        _triangle(b,c,d)
                previous = row
    ids.clear()
    for i in normals.size():
        normals[i] = normals[i].normalized()

# Keep the nearest corner of each winning triangle. The same projection
# works for indexed matrix geometry and for unindexed younger crystals.
func _raster(vertices: PackedVector3Array,order: PackedInt32Array,heights: PackedFloat32Array) -> PackedInt32Array:
    var closest := PackedInt32Array()
    closest.resize(GRID*GRID)
    closest.fill(-1)
    var projected := PackedVector3Array()
    var scale_v := Vector3(GRID/(width*2.9),1,GRID/(depth*2.9))
    for p in vertices:
        projected.append(p*scale_v+Vector3(CENTER,0,CENTER))
    var indexed := not order.is_empty()
    var size := order.size() if indexed else vertices.size()
    for k in range(0,size,3):
        var a := projected[order[k] if indexed else k]
        var b := projected[order[k+1] if indexed else k+1]
        var c := projected[order[k+2] if indexed else k+2]
        var area := (b.x-a.x)*(c.z-a.z)-(c.x-a.x)*(b.z-a.z)
        if area<0.00001:
            continue
        var low := a.min(b).min(c).ceil()
        var high := a.max(b).max(c).floor()
        b -= a
        c -= a
        for z in range(maxi(0,int(low.z)),mini(GRID,int(high.z)+1)):
            for x in range(maxi(0,int(low.x)),mini(GRID,int(high.x)+1)):
                var u := ((x-a.x)*c.z-(z-a.z)*c.x)/area
                var v := ((z-a.z)*b.x-(x-a.x)*b.z)/area
                if u>=-0.00001 and v>=-0.00001 and u+v<=1.00001:
                    var ix := x+GRID*z
                    var height := a.y+b.y*u+c.y*v
                    if height>heights[ix]:
                        heights[ix] = height
                        var corner := 0 if 1.0-u-v>maxf(u,v) else (1 if u>v else 2)
                        closest[ix] = order[k+corner] if indexed else k+corner
    return closest

# Contact of late growth with the topmost face, in the same grid that
# bends the substrate under the crystal. Ignore ledges at other heights.
func shade(p: Vector3,r: float) -> void:
    var u := GRID/(width*2.9)
    var v := GRID/(depth*2.9)
    var cx := CENTER+p.x*u
    var cy := CENTER+p.z*v
    for z in range(maxi(0,ceili(cy-r*v)),mini(GRID,floori(cy+r*v)+1)):
        for x in range(maxi(0,ceili(cx-r*u)),mini(GRID,floori(cx+r*u)+1)):
            var i := x+GRID*z
            var d := Vector3((x-cx)/u,envelope[i]-p.y,(z-cy)/v)
            var dark := 1.0-d.length_squared()/(r*r)
            if dark>0.0:
                contact[i] = maxi(contact[i],roundi(dark*dark*255))

# RG = bare bed and contact, BA = upper face and tone with the druse.
# Keeping the envelopes separate lets an internal ray end on the bare
# rock, while rays that have left the glass see the young teeth as well.
func bake(druse: Batch) -> void:
    var relief := envelope.duplicate()
    var faces := _raster(druse.positions,PackedInt32Array(),relief)
    var data := PackedByteArray()
    data.resize(envelope.size()*4)
    for i in envelope.size():
        data[4*i] = clampi(roundi(envelope[i]*84+106),0,255)
        data[4*i+1] = contact[i]
        data[4*i+2] = clampi(roundi(relief[i]*84+106),0,255)
        var k := faces[i]
        if k>=0:
            var n := druse.normals[k]
            var light := 52+94*druse.tints[k].r+93*n.y-51*n.x+31*n.z
            data[4*i+3] = clampi(roundi(light),33,255)
    surface = ImageTexture.create_from_image(Image.create_from_data(GRID,GRID,false,Image.FORMAT_RGBA8,data))

func _index(x: float,z: float) -> int:
    var u := clampi(roundi(CENTER+GRID*x/(width*2.9)),0,GRID-1)
    var v := clampi(roundi(CENTER+GRID*z/(depth*2.9)),0,GRID-1)
    return u+GRID*v

func point(x: float,z: float) -> Vector3:
    return Vector3(x,envelope[_index(x,z)],z)

# A sample at the steep edge of a vug can be far from any corner in Y.
# Grow from a vertex of the actual topmost triangle instead.
func anchor(x: float,z: float) -> Vector3:
    var i := _index(x,z)
    while supports[i]<0:
        x *= 0.89
        z *= 0.89
        i = _index(x,z)
    return points[supports[i]]

func bind_stone(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone",STONE)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("shelf",Vector4(width*2.9,depth*2.9,slope,pitch))

func bind(mat: ShaderMaterial) -> void:
    bind_stone(mat)
    mat.set_shader_parameter("bed_profile",surface)
    mat.set_shader_parameter("rock_type",rock_type)
    mat.set_shader_parameter("bedding",bedding)
    mat.set_shader_parameter("joint",joint)

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    bind(mat)
    mat.set_shader_parameter("relief",RELIEF)
    mat.set_shader_parameter("wall",hollow)
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = points
    data[Mesh.ARRAY_NORMAL] = normals
    data[Mesh.ARRAY_COLOR] = tints
    data[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    mesh.surface_set_material(0,mat)
    var instance := MeshInstance3D.new()
    instance.name = "Lode"
    instance.mesh = mesh
    instance.set_meta("base",true)
    parent.add_child(instance)
    parent.set_meta("rock_mineral",["slate","dolomite","limestone"][rock_type])
