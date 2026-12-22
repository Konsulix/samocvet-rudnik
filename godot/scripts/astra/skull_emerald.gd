## Short hexagonal barrels push out across a dark bed. Successive columns
## follow a step in the same cleft, exposing wide, flat basal faces.
extends "res://scripts/astra/skull_beryl.gd"

const Emerald := preload("res://scripts/astra/emerald.gd")
const Prism := Emerald.Prism
const Recipe := Emerald.Recipe
func _profiles(wear: float) -> Array[Prism]:
    var templates: Array[Prism] = []
    for size: float in LENGTHS:
        var gem := Prism.new(rng.randi(),Vector3.ZERO,Vector3.UP,size,1.0,0.0,wear,0,false)
        profile(gem.body.faces,gem.body.planes)
        # Shared planes have no fixed location in the neighbour table.
        # A zero radius ends that search. UV.y carries each actual radius.
        gem.radius=0.0
        templates.append(gem)
    return templates

func draw(root: Node3D, sites: Array[Site]) -> float:
    var plan := Recipe.new(seed_v,{})
    root.set_meta("palette",Recipe.PALETTE[plan.palette])
    var wear := plan.wear*0.45
    var gems: Array[Prism] = []
    var templates := _profiles(wear)
    var lead_axis: Vector3 = lead.form.axis
    var strike := f(-0.42,0.42)
    sites.sort_custom(func(a: Site,b: Site) -> bool: return priority(a)>priority(b))
    for s in sites:
        var first := batch.positions.size()
        var axis := s.axis
        var r := s.r
        var h := s.h
        var spin := s.spin
        if s.region=="vault":
            spin=strike+f(-0.35,0.35)
            if s.main:
                match g.form:
                    "seam":
                        # A shallow front shows an oblique section through the brow.
                        axis=(axis+Vector3.BACK*0.63).normalized()
                        h*=f(0.49,0.78)
                        r*=1.33
                    "plume":
                        axis=axis.slerp(lead_axis,0.54)
                        h*=0.72 if s==lead.form else f(0.39,0.69)
                        r*=1.32 if s==lead.form else 1.03
                    "twins":
                        axis=(axis+Vector3.BACK*0.38).normalized()
                        h*=0.87
                        r*=1.19
                    "halo":
                        h*=0.78
                        r*=1.21
            else:
                r*=1.04
                h*=0.68
        elif s.focus!=Vector3.ZERO:
            # The crystal starts in the orbital wall. Let the terminal
            # hexagon come almost flush with the rim, tilted into the light.
            var delta := s.focus-s.p
            if delta.length()>0.012: axis=delta.normalized()
            h=delta.length()+r*0.26
            r*=1.22
            spin=strike
        elif s.region=="eye":
            r*=0.95
            h*=0.64
        elif s.region in ["tooth","maw"]:
            h*=f(0.64,0.93)
            r*=0.96 if s.region=="maw" else 0.91
            spin=f(-0.22,0.22)
        else:
            h*=0.77
            r*=1.09
        if s.broken: h*=0.47
        var heel := r*0.73
        var foot := s.p-axis*heel
        if gems.size()<MAIN:
            var damage := maxi(0,int(g.stage)-gems.size()/2)
            var gem := Prism.new(rng.randi(),foot,axis,h+heel,r,spin,wear,damage,false)
            gem.emit(batch,gems.size())
            gems.append(gem)
            # Unequal side growth emerges right through the edge of the large barrel.
            if s.region=="vault" and r>0.093 and sites.size()>=MAIN:
                var axis2 := axis.rotated(gem.frame.z,0.16*plan.hand)
                var root2 := foot+gem.frame.x*plan.hand*r*0.83
                young(root2,axis2,h*f(0.49,0.78)+heel,r*0.49,spin,Color(rng.randf(),wear,0,rng.randf()),true)
        else:
            young(foot,axis,h+heel,r,spin,Color(rng.randf(),wear,0,rng.randf()),true)
        if s.main: s.pin(batch,first,s.p+axis*h*0.62)
    if gems.size()==MAIN: gems.append_array(templates)
    var mat := Emerald._glass(plan,gems)
    batch.finish(root,"Beryl",mat,"crystal")
    return batch.volume()
