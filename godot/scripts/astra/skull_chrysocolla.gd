## A copper-rich skin precipitates along a split and spills down the brow.
## Each patch is a closed deposit from the species' relief builder, including
## its chipped sides, substrate, height map and soft secondary growth.
extends "res://scripts/astra/skull_mineral.gd"

const Stone := preload("res://scripts/astra/chrysocolla.gd")

class Patch extends Stone.Bed:
    var resolution: int
    var coating := Batch.new()
    var rise := 0.001
    var high := -INF
    var base := Vector3.ZERO

    func _init(sd: int, kind: String, condition: int, steps: int, bare: float) -> void:
        resolution=steps
        super(sd,kind,{kind="guest",open=bare},condition,true)
        var low := INF
        for p in blue.positions:
            rise=maxf(rise,p.y)
            low=minf(low,-p.z)
            high=maxf(high,-p.z)
        # Plant through a solid part of the folded base, even on an
        # asymmetric chart. Only the bottom fifth is inside the bone.
        var target := lerpf(low,high,0.19)
        var best := INF
        for i in blue_tris:
            var p := face[i]
            var gap := 2.4*absf(p.y-target)+absf(p.x)-0.58*(p.z-ground[i].z)
            if gap<best and p.y<high-0.01:
                base=Vector3(p.x,p.y,(p.z+ground[i].z)*0.5)
                best=gap

    func _attitude() -> void:
        super._attitude()
        nx=resolution
        ny=maxi(9,resolution-2)
        dx=2.0*EDGE/(nx-1)
        dy=2.0*EDGE/(ny-1)

    func _encrust() -> void:
        # Keep the large secondary lobes even on a small footprint.
        tiny=resolution<29
        super._encrust()
        tiny=true
        # A patch can stand edge-on in a jaw. Keep one connected deposit
        # even where the standalone species would have rock between islands.
        var anchor := 0
        var best := -INF
        for i in score.size():
            var value := minf(limits[i],score[i])
            if value>best:
                anchor=i
                best=value
        var joined := PackedByteArray()
        joined.resize(score.size())
        var stack := PackedInt32Array([anchor])
        joined[anchor]=1
        var steps := PackedInt32Array([-1,1,-nx,nx])
        while not stack.is_empty():
            var j := stack[-1]
            stack.resize(stack.size()-1)
            for step_v in steps:
                var k := j+step_v
                if k<0 or k>=joined.size() or joined[k]: continue
                if minf(score[k],limits[k])<=0.0: continue
                joined[k]=1
                stack.append(k)
        for i in score.size():
            if not joined[i] and score[i]>0.0: score[i]=-0.014
        if resolution<13: return
        # In a free fold the back is exposed too. Roll that edge away
        # from the fracture, thinning it along the same clipped boundary.
        for i in ground.size():
            var edge := smoothstep(-0.026,0.19,minf(limits[i],score[i]))
            var thickness := 0.21+0.36*relief[i]+0.08*detail[i].x
            ground[i].z-=edge*thickness
            if shape=="pocket":
                var middle := (domain[i]*Vector2(1.0,1.21)).length()
                face[i].z*=0.35+0.65*smoothstep(0.09,0.51,middle)

    # There is no separate host or inclusion placement on a skull. Apply
    # fractures before the first mesh pass so no intact mesh or BVH is needed.
    func _shade_depth() -> void:
        if age>0: _weather()
        super._shade_depth()

    # The smallest buds are only a few pixels wide. Retain the high point
    # and the support polygon of the original deposit, including its chipped
    # rim and underside, instead of carrying the hidden relief of every flake.
    func _clip() -> void:
        super._clip()
        if resolution>9 or blue_tris.is_empty(): return
        var rim := PackedInt32Array()
        const SIDES := 8
        for i in SIDES:
            var dir := Vector2.from_angle(i*TAU/SIDES)
            var best := -INF
            var found := 0
            for edge: int in blue_rim:
                var index := edge>>32
                var point := face[index]
                var d := point.x*dir.x+point.y*dir.y
                if d>best:
                    best=d
                    found=index
            if found not in rim: rim.append(found)
        if rim.size()<3: return
        var polygon := PackedVector2Array()
        for i in rim: polygon.append(Vector2(face[i].x,face[i].y))
        var top := -1
        for i in nx*ny:
            if minf(limits[i],score[i])<0.01: continue
            if top>=0 and face[i].z<face[top].z: continue
            if Geometry2D.is_point_in_polygon(Vector2(face[i].x,face[i].y),polygon): top=i
        if top<0: return
        # A soft shoulder interrupts the slope before it meets the rim.
        var shoulder := PackedInt32Array()
        for i in rim:
            shoulder.append(face.size())
            var p := face[top].lerp(face[i],0.61)
            p.z=lerpf(face[top].z,face[i].z,0.27)
            face.append(p)
            ground.append(ground[top].lerp(ground[i],0.61))
            shade.append(shade[top].lerp(shade[i],0.52))
        blue_tris.clear()
        blue_rim.clear()
        for i in rim.size():
            _triangle(blue_tris,blue_rim,top,shoulder[i-1],shoulder[i])
            _triangle(blue_tris,blue_rim,shoulder[i-1],rim[i-1],rim[i])
            _triangle(blue_tris,blue_rim,shoulder[i-1],rim[i],shoulder[i])

    func cover(p: Vector3, axes: Basis, width: float, depth: float, h: float, upright := false) -> void:
        var sink := minf(0.11*width,0.24*h)
        var size := Vector3(width,depth,(h+sink)/rise)
        var origin := p-axes.z*sink
        if upright:
            size=Vector3(width,h/maxf(0.04,high-base.y),depth*0.50/rise)
            origin=p-axes*(size*base)
        var stretch := axes*Basis.from_scale(size)*frame.transposed()
        var normal := stretch.inverse().transposed()
        coating.origin=origin
        coating.frame=stretch
        coating.rotation=axes.get_rotation_quaternion()
        for i in blue.positions.size():
            var n := (normal*blue.normals[i]).normalized()
            var uv := blue.coords[i]
            if upright and uv.y==0.0: uv.y=0.82
            coating.local_vertex(blue.positions[i],n,blue.tints[i],uv)

    func finish(root: Node3D, label: String, palette: int) -> float:
        if coating.positions.is_empty(): return 0.0
        var mat := Stone._material(self,palette)
        mat.set_shader_parameter("on_bone",true)
        coating.finish(root,label,mat,"crystal")
        return coating.volume()

func _frame(z: Vector3, roll: float) -> Basis:
    var x := z.cross(VIEW).normalized()
    if x.length_squared()<0.5: x=z.cross(Vector3.UP).normalized()
    return Basis(x,z.cross(x).normalized(),z).rotated(z,roll)

func _buds(patch: Patch, rind: Patch, s: Site, h: float) -> void:
    # New growth can continue over the exposed shoulder. Use points on
    # the current mesh so that a broken edge never leaves a hanging bud.
    var paint := patch.coating
    var start := paint.positions.size()-patch.blue.positions.size()
    for j in (9 if s.region=="vault" else 3):
        var index := start
        var best := -INF
        var level := f(0.16,0.84)*h
        for trial in 14:
            var i := start+rng.randi_range(0,patch.ore_end-1)
            var p := paint.positions[i]-s.p
            var dot_v := paint.normals[i].dot(VIEW)
            var rank := dot_v-2.8*absf(p.dot(s.axis)-level)/h
            if rank>best:
                index=i
                best=rank
        var normal := paint.normals[index]
        var r := s.r*f(0.37,0.91)
        var seat := paint.positions[index]-normal*r*0.17
        rind.cover(seat,_frame(normal,f(-PI,PI)),r,r*1.35,r*f(0.63,1.05))

func draw(root: Node3D, sites: Array[Site]) -> float:
    var palette: int=Stone.traits(seed_v).palette
    root.set_meta("palette",Stone.COLORS[palette])
    var main := Patch.new(seed_v,"scarp" if g.form=="plume" else "lobes",maxi(70,g.integ),41,0.16)
    var fold := Patch.new(seed_v^0x1283c5,"lobes",maxi(g.integ,70),13,0.27)
    var rind := Patch.new(seed_v^0x229c41,"lobes",100,9,0.23)
    var socket: Patch
    if g.iris: socket=Patch.new(seed_v^0x47319,"pocket",g.integ,29,0.13)
    var slant := f(-0.49,0.49)
    var small := 0
    for s in sites:
        if not s.main:
            if small>=59: continue
            small+=1
        var patch := rind
        var axis := s.axis
        var roll := s.spin
        var w := s.r*f(1.38,1.91)
        var d := w*f(0.82,1.49)
        var h := s.r*f(0.86,1.42)
        var foot := s.p
        if s.region=="vault" and s.main:
            var tall: bool = s==lead.form or (g.form=="twins" and s.h==lead.form.h)
            patch=main if tall else fold
            roll=slant+f(-0.29,0.29)
            d=s.r*1.98
            match g.form:
                "seam":
                    w=s.r*2.39
                    h=s.h*(0.78 if tall else f(0.35,0.67))
                    axis=(axis+VIEW*0.68).normalized()
                "plume":
                    w=s.r*(1.70 if tall else 1.53)
                    h=s.h*(1.03 if tall else f(0.51,0.81))
                    axis=axis.slerp(lead.form.axis,0.41)
                "twins":
                    w=s.r*1.55
                    h=s.h*0.94
                    axis=axis.slerp(Vector3.UP,0.23)
                    if axis.x>0: roll+=0.68
                "halo":
                    w=s.r*1.70
                    h=s.h*0.91
        elif s.focus!=Vector3.ZERO:
            var delta := s.focus-s.p
            if delta.length()>0.012: axis=delta.normalized()
            # A hollow rim closes against a short, thick tongue in the
            # orbit. The rim turns outwards, even on a side-facing eye.
            var reach := maxf(delta.length()-s.r*0.34,s.r*0.55)
            fold.cover(s.p,_frame(axis,roll),s.r*1.34,s.r*1.55,reach)
            axis=(s.axis+VIEW*0.28).normalized()
            foot=s.focus-axis*s.r*0.56
            w=s.r*1.88
            d=s.r*2.24
            h=s.r*1.19
            patch=socket
        elif s.region=="eye" and s.main:
            w=s.r*1.46
            h=s.h*f(0.38,0.68)
        elif s.main and s.region in ["tooth","maw"]:
            patch=fold
            w=s.r*(1.26 if s.region=="tooth" else 1.55)
            d=s.r*1.68
            h=s.h*f(0.77,1.01)
            roll=f(-0.43,0.43)
            if s.broken: h*=0.43
        elif s.region=="scar":
            w=s.r*1.52
            d=s.r*2.15
            h=s.r*f(0.66,1.21)
            roll=slant
            if s.main: patch=fold
        elif s.main and s.region=="joint":
            # At the foot of the seam a low, broad crust wets the rock.
            w=s.r*2.28
            d=s.r*2.45
            h=s.h*f(0.31,0.57)
            if s.r>0.042: patch=fold
        elif s.main:
            w=s.r*1.82
            d=s.r*1.97
            h=s.h*f(0.56,0.82)
            if s.r>0.042: patch=fold
        var first := patch.coating.positions.size()
        var upright := s.main and s.region in ["vault","maw","tooth"] and h>w*0.98
        var plane := _frame(axis,0.0)
        if upright: plane=Basis(plane.x,axis,-plane.y)
        patch.cover(foot,plane.rotated(axis,roll),w,d,h,upright)
        if s.main: s.pin(patch.coating,first,foot+axis*h*0.66)
        if s.main and s.region in ["tooth","maw"]:
            rind.cover(s.p,_frame(axis,s.spin),w*0.89,d*0.85,s.r*0.66)
        if patch==main or (upright and s.region=="maw" and s.r>0.042):
            _buds(patch,rind,s,h)
    var volume := main.finish(root,"Chrysocolla",palette)
    volume+=fold.finish(root,"Folds",palette)
    volume+=rind.finish(root,"Rind",palette)
    if socket: volume+=socket.finish(root,"Orbit",palette)
    return volume
