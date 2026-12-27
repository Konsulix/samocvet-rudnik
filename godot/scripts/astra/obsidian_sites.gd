## Clearance on welded tuff, shared by live blades and the game's optional
## plants. Keep each glass outline separate, including the hole in a blister.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const SIDE := 52

var outlines: Array[PackedVector2Array] = []
var _points := PackedVector2Array()

func outline(vertices: PackedVector3Array) -> void:
    _points.resize(vertices.size())
    for i in vertices.size():
        var p := vertices[i]
        _points[i]=Vector2(p.x,p.z)
    if not _points.is_empty(): outlines.append(Geometry2D.convex_hull(_points))

func publish(root: Node3D, glass: Shell, rock: Shell, extra: Array, sprout: bool) -> void:
    Survey.publish(root,glass.faces,[rock.faces]+extra)
    if sprout and not root.has_meta("life_geometry"): root.set_meta("life_geometry",[])
    if rock.faces.is_empty(): return
    root.set_meta("companion_slot",{})
    if not Survey.crowns and not Survey.ground and not sprout: return
    for part in glass.parts(): outline(part)
    for part: PackedVector3Array in extra: outline(part)
    var top := rock.surface()
    if Survey.ground: root.set_meta("life_top",[top,1.0])
    var box: AABB=root.get_node("Matrix").get_aabb()
    var field := Survey.Field.new()
    for poly in outlines: field.add(poly)
    var width := maxf(box.size.x,box.size.z)
    var mask := Survey.Mask.new(field,box.get_center(),width)
    var stride := width/(SIDE-2)
    var half := Vector3(0.5*stride,0,0.5*stride)
    var origin := box.get_center()-half*(SIDE-1)
    origin.y=box.end.y+width
    var free := PackedInt32Array()
    free.resize(SIDE*SIDE)
    var samples := {}
    for z in range(1,SIDE-1):
        for x in range(1,SIDE-1):
            var p := origin+Vector3(x*stride,0,z*stride)
            if not mask.clear(p-half,p+half): continue
            var hit := top.intersect_ray(p,Vector3.DOWN)
            if hit.is_empty() or hit.normal.y<0.44: continue
            var i := z*SIDE+x
            samples[i]=[hit.position,hit.normal]
            free[i]=1+mini(mini(free[i-1],free[i-SIDE]),mini(free[i-SIDE-1],free[i-SIDE+1]))
    # Two passes give the distance to the nearest blocked square in the
    # Chebyshev metric. Keep half a cell in reserve at the edge of a ledge.
    for i in range(free.size()-SIDE-2,SIDE,-1):
        if not free[i]: continue
        var reach := mini(mini(free[i+1],free[i+SIDE]),mini(free[i+SIDE-1],free[i+SIDE+1]))
        free[i]=mini(free[i],reach+1)
    var dense := []
    var spots := []
    for i: int in samples:
        var row: Array=samples[i]
        row.append((free[i]-0.64)*stride)
        dense.append(row)
        if (i%SIDE)%4==2 and (i/SIDE)%4==2: spots.append(row)
    root.set_meta("life_spots",spots)
    root.set_meta("life_area",dense)
    if Survey.crowns: root.set_meta("life_field",{outlines=outlines})

# The common grower deliberately flares a bud above its narrow socket.
# Pull its shoulders in on tight ledges. The transform keeps the point
# where the stem breaks the tuff fixed, including during the growth pulse.
func fit_buds(root: Node3D) -> void:
    var bodies: Array=root.get_node("GrowthLight").buds
    var geometry: Array=root.get_meta("life_geometry")
    var sockets := PackedVector3Array()
    var radii := PackedFloat32Array()
    for bud: MeshInstance3D in bodies:
        var size: Vector2=bud.material_override.get_shader_parameter("bud_extent")
        sockets.append(bud.position+bud.basis.y*size.x*0.77)
        radii.append(size.x)
    for i in bodies.size():
        var bud: MeshInstance3D=bodies[i]
        var p := sockets[i]
        var q := Vector2(p.x,p.z)
        var safe := INF
        for poly in outlines:
            for j in range(1,poly.size()):
                safe=minf(safe,q.distance_to(Geometry2D.get_closest_point_to_segment(q,poly[j-1],poly[j])))
        for j in sockets.size():
            if j==i: continue
            var gap := q.distance_to(Vector2(sockets[j].x,sockets[j].z))
            safe=minf(safe,gap*radii[i]/(radii[i]+radii[j]))
        var radius := 0.0
        var index := geometry.size()-bodies.size()+i
        var triangles: PackedVector3Array=geometry[index]
        for point in triangles:
            var d := point-p
            radius=maxf(radius,d.x*d.x+d.z*d.z)
        radius=sqrt(radius)
        var fit := minf(1.0,0.96*safe/radius)
        var scale_v := Vector3(fit,1,fit)
        var xf := Transform3D(Basis.from_scale(scale_v),p-p*scale_v)
        bud.transform=xf*bud.transform
        bud.set_meta("sprout",bud.basis)
        Ground.reserve(root,p,radius*fit)
        geometry[index]=xf*triangles
        outline(geometry[index])
    if not Survey.enabled and not Survey.crowns: root.remove_meta("life_geometry")
