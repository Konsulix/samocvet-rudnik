## Boundary cases and volume loss. No camera or scene needed.
## --script <absolute path> -- 1-12,313,329
extends SceneTree

const Barite := preload("res://scripts/astra/barite.gd")
const TESTS := [100,88,87,70,69,50,49,0]

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var sets := args[0] if not args.is_empty() else "1-12,313,329"
    var bad := 0
    var count := 0
    for series in sets.split(","):
        var rg := series.split("-")
        for sd in range(int(rg[0]),int(rg[-1])+1):
            var whole := Barite.build(sd)
            var genes := Barite.genes(sd)
            var rock: float = whole.get_meta("mass").rock
            var previous: float = whole.get_meta("mass").units
            var scaled_mass: float = (previous*4.48+rock)/pow(whole.get_meta("mass").span,3)
            var samples := PackedFloat32Array()
            var prior := hash(whole.get_node("Tablets").mesh.surface_get_arrays(0))
            whole.free()
            for integ: int in TESTS:
                var model := Barite.build(sd,{"integ":integ})
                var mass: Dictionary = model.get_meta("mass")
                var fingerprint := hash(model.get_node("Tablets").mesh.surface_get_arrays(0))
                var issue: bool = model.get_meta("astra_genes")!=genes or mass.rock!=rock
                var weight: float = (mass.min+rock)/pow(mass.span,3)
                if integ in [87,69,49]:
                    if mass.units>=previous or weight>=scaled_mass or prior==fingerprint: issue = true
                elif prior!=fingerprint or mass.units!=previous:
                    issue = true
                if mass.min<=0 or not is_equal_approx(mass.min,mass.units*4.48): issue = true
                if issue:
                    print("BAD ",sd," / ",integ," ",mass," after ",previous)
                    bad += 1
                prior = fingerprint
                previous = mass.units
                scaled_mass = weight
                if integ in [100,87,69,49]: samples.append(previous)
                model.free()
            print("BAR volume ",sd," ",samples)
            count += 1
    print("BAR integrity ",count," seeds, ",count*TESTS.size()," boundaries, ",bad," issues")
    quit(int(bad>0))
