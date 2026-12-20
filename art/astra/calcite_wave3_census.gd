## --headless --path godot -s <absolute script path> -- first last output.csv
extends SceneTree

const Calcite := preload("res://scripts/astra/calcite.gd")
const Seam := Calcite.Seam

# The first section of each fibre is a triangle. Its centre should be
# slightly below the uppermost rock triangle at exactly the same x,z.
func roots(stone: Node3D, style: String) -> int:
    var top: Array = stone.get_meta("life_top")
    var rock: TriangleMesh = top[0]
    var scale_v: float = top[1]
    var faces: PackedVector3Array = stone.get_meta("life_geometry")[-1]
    var part := stone.get_node("Tufts") as MeshInstance3D
    if part.mesh.surface_get_array_len(0)!=faces.size(): return -1
    var stride := 45 if style.begins_with("puff") else 27
    if faces.size()%stride: return -1
    var count := 0
    for i in range(0,faces.size(),stride):
        var foot := (faces[i]+faces[i+1]+faces[i+7])/3.0
        var hit := rock.intersect_segment(Vector3(foot.x,4,foot.z)*scale_v,Vector3(foot.x,-2,foot.z)*scale_v)
        if hit.is_empty(): return -1
        var depth: float = hit.position.y/scale_v-foot.y
        if depth<=0 or depth>Calcite.SHARED.tufts.radius*0.062+0.0001: return -1
        count+=1
    return count

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    Calcite.LifeSurvey.enabled = true
    Calcite.LifeSurvey.ground = true
    var file := FileAccess.open(args[2],FileAccess.WRITE)
    file.store_line("seed,rock,layout,palette,genes,dendrite,tufts,roots,irid_area")
    for sd in range(int(args[0]),int(args[1])+1):
        var stone := Calcite.build(sd)
        var genes: Dictionary = stone.get_meta("astra_genes")
        var pins: Dictionary = stone.get_meta("grown")
        var mat: ShaderMaterial = stone.get_node("Spar").mesh.surface_get_material(0)
        var group: int = mat.get_shader_parameter("group")
        var palette: String = stone.get_meta("palette")
        var style: String = stone.get_meta("tuft_style","")
        var area: float = stone.get_meta("irid_area")
        var rock: String = stone.get_meta("rock_share").kind
        var valid := genes.size()<=5 and pins.size()==genes.size() and not genes.has("nailheads")
        valid = valid and genes.has("iceland_spar") == (group==Seam.Group.SPAR)
        valid = valid and genes.has("atypical") == (group==Seam.Group.FRAME)
        valid = valid and genes.has("floater") == (rock=="none")
        valid = valid and not genes.has(palette) and not genes.has("azurite")
        valid = valid and stone.get_meta("astra_palette")==palette.capitalize()
        valid = valid and stone.get_meta("composition")==Seam.GROUP_NAMES[group]
        valid = valid and genes.get("irid","")==("Rainbow film %d%%" % roundi(area*100) if area>0 else "")
        for key in genes:
            if not pins.has(key) or pins[key].is_empty(): valid=false
            for pin: Array in pins.get(key,[]):
                if not pin[0].is_finite() or not pin[1].is_normalized(): valid=false
        var form := ""
        if genes.has("inkspots"):
            var channel: Vector3 = mat.get_shader_parameter("dendrite_channel")
            form = "coral" if channel==Vector3.UP else "plume"
            valid = valid and genes.inkspots=="Dendrite" and not genes.has("iris_veil")
            valid = valid and channel in [Vector3.UP,Vector3.BACK] and pins.inkspots.size()==1
        if genes.has("iris_veil"):
            valid = valid and genes.iris_veil=="Iris veil" and palette=="clear"
            valid = valid and group in [Seam.Group.SPAR,Seam.Group.FREE] and pins.iris_veil.size()==1
        var count := 0
        if genes.has("tufts"):
            valid = valid and genes.tufts=="Tufts" and rock!="none" and pins.tufts.size()==1
            count = roots(stone,style)
            valid = valid and count>0
        if not valid:
            printerr("INVALID ",sd," ",genes," ",count)
            stone.free()
            quit(2)
            return
        file.store_csv_line(PackedStringArray([str(sd),rock,Seam.GROUP_NAMES[group],palette,
                " ".join(genes.keys()),form,style,str(count),"%.8f"%area]))
        stone.free()
        if sd%10==0: file.flush()
    file.close()
    quit()
