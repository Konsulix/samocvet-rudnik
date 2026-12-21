## The upper suture feeds tall, subparallel rock crystal. The rare second
## deposition starts halfway up a thin stem, sharing its actual open neck.
extends "res://scripts/astra/skull_mineral.gd"

const Cluster := preload("res://scripts/astra/quartz_cluster.gd")
const Point := preload("res://scripts/astra/quartz_point.gd")
const Young := preload("res://scripts/astra/quartz_young.gd")

func draw(root: Node3D, sites: Array[Site]) -> float:
    var bed := Cluster.new()
    var buds := Young.new()
    buds.rng = rng
    buds.cut = rng
    bed.cast = f(0.01,0.34)
    var tilt: Vector3 = lead.form.axis
    for s in sites:
        var axis := s.axis
        var r := s.r
        var h := s.h
        if s.region=="vault":
            axis = axis.slerp(tilt,0.13 if g.form in ["halo","twins"] else 0.53)
            h *= f(1.09,1.31) if s.main else 0.83
            r *= f(0.74,0.94)
            if g.sceptre and s!=lead.form and s.p.distance_to(lead.form.p)<lead.form.r*2.35:
                h *= 0.47
                r *= 0.76
        elif s.region=="eye":
            r *= 0.83
        if s.broken: h *= 0.52
        if bed.points.size()>=Cluster.LIMIT or not s.main:
            var first := buds.batch.positions.size()
            buds._add(s.p,axis,r,h)
            if s.main: s.pin(buds.batch,first,s.p+axis*h*0.68)
            continue
        var base := s.p-axis*r
        var slot := bed.points.size()
        var p: Point
        if slot==0 and g.sceptre:
            r = s.r*1.13
            h = maxf(h,5.7*r)
            var shaft := h*0.53
            p = Point.new(rng,base+axis*shaft,axis,s.spin,h+r-shaft,r,0.04,true)
            bed.neck = 0.396*p.widths.w
            p.open_base(bed.neck)
            var stem := Point.new(rng,base,axis,s.spin,shaft+r*bed.neck,r*0.46,0.24)
            stem.open_stem(0.396/0.46)
            stem.emit(batch,1)
            bed.points.append(p)
            bed.points.append(stem)
        else:
            p = Point.new(rng,base,axis,s.spin,h+r,r,f(0.02,0.16))
            bed.points.append(p)
        if slot<g.stage*2: p.break_tip(g.integ,false,slot==0)
        p.emit(batch,slot)
        s.hit = p.anchor(0.62,VIEW)
    bed._glass(root,batch,seed_v)
    buds.finish(root,bed.cast,bed.asset_quartz_growth)
    return batch.volume()+buds.batch.volume()
