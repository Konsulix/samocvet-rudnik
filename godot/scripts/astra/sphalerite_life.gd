## Open ledges on a broken, overhanging sulphide host. The game places
## its own plants and flyers later, sometimes on a different thread.
extends RefCounted

const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const N := Host.GRID
const FACTOR := 32.

var field := Survey.Field.new()
var rest := []
var host: Host

func _init(rock: Host) -> void:
    host=rock
    if rock: rest.append(rock.mesh.positions)

# Never merge neighbouring bodies: a gap between them can be home to
# a fern. The bridge applies this same skyline to the actual plant hulls.
func crystals(grains: Array[Grain]) -> void:
    for g in grains:
        var points := PackedVector2Array()
        for face in g.crystal.faces:
            for v in face:
                var q := g.world(v)
                points.append(Vector2(q.x,q.z))
        field.add(points)

func obstacle(vertices: PackedVector3Array, stride := 0) -> void:
    if vertices.is_empty(): return
    rest.append(vertices)
    if stride<=0: stride=vertices.size()
    for start in range(0,vertices.size(),stride):
        var points := PackedVector2Array()
        for i in range(start,mini(start+stride,vertices.size())):
            points.append(Vector2(vertices[i].x,vertices[i].z))
        field.add(points)

func publish(root: Node3D, glass: PackedVector3Array) -> void:
    # Perches reserve part 1 for rock. On a free crystal the first
    # obstacle can be Druzy, which must never become a rock landing.
    if not host and not rest.is_empty(): rest.push_front(PackedVector3Array())
    Survey.publish(root,glass,rest)
    if not host: return
    if Survey.crowns: root.set_meta("life_field",{outlines=field.outlines})
    if Survey.ground:
        var top := TriangleMesh.new()
        top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*FACTOR)*host.mesh.positions)
        root.set_meta("life_top",[top,FACTOR])
    var box := (root.get_node("Gangue") as MeshInstance3D).get_aabb()
    var span: float=root.get_meta("mass").span
    var mask := Survey.Mask.new(field,box.get_center(),span)
    var pitch := host.size*Host.BORDER*2./(N-1)
    var stride := minf(pitch.x,pitch.y)
    var delta := Vector3(pitch.x,0.,pitch.y)*.5
    var room := PackedInt32Array()
    room.resize(N*N)
    var positions := PackedVector3Array()
    positions.resize(N*N)
    # Measure distance in clear cells, using the smaller pitch as a
    # conservative lower bound. Include diagonals and the broken rim.
    for j in range(1,N-1):
        for i in range(1,N-1):
            var k := i+j*N
            if host.levels[k]<-.33 or host.slopes[k].y<.32: continue
            var p := Vector3((i-.5*(N-1))*pitch.x,host.levels[k],(j-.5*(N-1))*pitch.y)
            if not mask.clear(p-delta,p+delta): continue
            positions[k]=p
            room[k]=1+mini(mini(room[k-1],room[k-N]),mini(room[k-N-1],room[k-N+1]))
    var pool := []
    for k in range(N*N-N-2,N,-1):
        if room[k]==0: continue
        room[k]=mini(room[k],1+mini(mini(room[k+1],room[k+N]),mini(room[k+N-1],room[k+N+1])))
        if host.slopes[k].y<.51: continue
        pool.append([positions[k],host.slopes[k],(room[k]-.5)*stride])
    var area := []
    var count := mini(580,pool.size())
    for i in count:
        area.append(pool[floori((i+.5)*pool.size()/count)])
    var sites := []
    var chosen := {}
    for site: Array in area:
        var p: Vector3=site[0]
        var tile := Vector2i((Vector2(p.x,p.z)/(.069*span)).floor())
        if not chosen.has(tile) or chosen[tile][2]<site[2]:
            chosen[tile]=site
    sites=chosen.values()
    sites.sort_custom(func(a: Array,b: Array)->bool: return a[2]>b[2])
    if sites.size()>48: sites.resize(48)
    root.set_meta("life_spots",sites)
    root.set_meta("life_area",area)
    root.set_meta("companion_slot",{})
