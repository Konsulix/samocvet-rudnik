## Same studio and unretouched rendering as the broad turntable.
## Two lenses for the printed sheet. Yaw 00 repeats 0 to check for movement.
## -- fulgurite 37_100,6_60 <absolute_path>/detail_@_%.png 794 0,00,-15,21 12 1 portrait condition roll
extends "../studio.gd"

func set_backdrop(color: Color, distance: float) -> void:
    var rock := spin.get_child(0) as Node3D
    var frozen: bool = rock.get_meta("astra_genes").has("stillfall")
    var draw := load("res://scripts/astra/fulgurite_stroke.gd") as GDScript
    var plan = draw.new(37 if frozen else 6,false,100 if frozen else 60)
    var target: Vector4
    if frozen:
        target = plan.break_sites[0]
        target.x += 0.02
        target.y -= 0.023
    else:
        var channel: PackedVector4Array = plan.bolts[0].knots
        target = channel[0].lerp(channel[1],0.33)
    rock.position = -Vector3(target.x,target.y,target.z)
    var focus := distance*(0.39 if frozen else 0.427)
    camera.position = camera.position.normalized()*focus
    super.set_backdrop(color,focus)
