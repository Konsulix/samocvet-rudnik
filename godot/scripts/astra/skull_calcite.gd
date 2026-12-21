## A tall scalenohedron sets the direction of a row of smaller dogteeth.
## Clear spar instead cleaves into a broad rhomb across the upper brow.
extends "res://scripts/astra/skull_mineral.gd"

const Spar := preload("res://scripts/astra/calcite.gd")
const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Growth := preload("res://scripts/astra/calcite_growth.gd")

func _tooth(b: Batch, p: Vector3, axes: Basis, r: float, length: float) -> void:
    var angle := f(0.20,0.42)
    b.height = maxf(1.37,length/r*0.84)
    b.scale = r
    b.frame = axes
    b.rotation = axes.get_rotation_quaternion()
    b.origin = p+axes.y*r*b.height*0.18
    Growth.tooth(b,b.height,angle,Color(rng.randf(),0.18,0.91,f(0.15,0.72)),Vector2(angle,r))

func draw(root: Node3D, sites: Array[Site]) -> float:
    var spar := Spar.new()
    var seam := Seam.new(seed_v,Vector2.ONE,true)
    seam.gems.clear()
    seam.deposit = Seam.Deposit.NONE
    seam.group = Seam.Group.CREST
    if g.iceland_spar:
        seam.body = Seam.Body.CLEAR
        seam.core = Seam.COLOURS[seam.body][0]
        seam.rim = Seam.COLOURS[seam.body][1]
    spar.seam = seam
    var late := Growth.new(seed_v,seam)
    var grit := FastNoiseLite.new()
    grit.seed = seed_v & 0x7fffffff
    if g.iceland_spar:
        sites.erase(lead.rare)
        sites.push_front(lead.rare)
    for s in sites:
        var rhomb := s.region=="spar" and s.main
        var big := s.main and seam.gems.size()<Seam.MAX_GEMS
        var r := s.r
        var h := s.h*(0.49 if s.broken else 1.0)
        if s.region=="vault": h *= f(0.71,0.96)
        if not big:
            var first := late.young.positions.size()
            _tooth(late.young,s.p,s.frame(),r,h)
            if s.main: s.pin(late.young,first,s.p+s.axis*h*0.47)
            continue
        var centre := s.p+s.axis*h*0.18
        var gem: Habit
        if rhomb:
            centre = s.p+s.axis*r*0.94
            var frame := Basis.from_euler(Vector3(0.25,0.53,f(-1.23,-0.72)))
            gem = Habit.new(centre,frame,r,Habit.Form.RHOMB,1.21,0.0,0.93,0.07,rng.randf(),Vector3(0.81,1.17,0.94))
        else:
            gem = Habit.new(centre,s.frame(),r,Habit.Form.TOOTH,clampf(h/r*0.86,1.44,4.35),
                f(0.20,0.40),f(0.91,0.99),f(0.08,0.41),rng.randf())
        gem.finish(rng,Plane(),Plane())
        var i := seam.gems.size()
        if i<g.stage*2: gem.break_corner(g.stage,0.42,signf(s.spin))
        seam.gems.append(gem)
        spar._pack(gem)
        var first := batch.positions.size()
        gem.emit(batch,i,grit)
        s.pin(batch,first,centre+s.axis*h*0.32)
        if not rhomb:
            var row := s.axis.cross(VIEW).normalized()
            for sign_x: float in [-1,1]:
                var tilt := (s.axis+row*sign_x*f(0.21,0.49)).normalized()
                var frame := Basis(Quaternion(Vector3.UP,tilt))*Basis(Vector3.UP,s.spin)
                _tooth(late.young,s.p+row*r*0.73*sign_x,frame,r*f(0.39,0.59),h*f(0.32,0.71))
    spar.labels = Spar.Labels.new(batch,late,null)
    if g.iceland_spar: seam.group = Seam.Group.SPAR
    var glass := spar._optics(seed_v)
    batch.finish(root,"Spar",glass,"crystal")
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/calcite_growth.gdshader")
    spar._bind(mat)
    mat.set_shader_parameter("veils",Spar.VEILS)
    mat.set_shader_parameter("terraces",Spar.TERRACES)
    mat.set_shader_parameter("water",seam.core)
    mat.set_shader_parameter("rim",seam.rim)
    late.young.finish(root,"Dogteeth",mat,"crystal")
    return batch.volume()+late.young.volume()
