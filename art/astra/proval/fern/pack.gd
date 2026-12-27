## Run headless after bake.py and --import. Only this offline tool reads PNGs.
extends SceneTree

const Record := preload("res://scripts/astra/fern_record.gd")
const HERE := "res://assets/astra/fern/"
const PRINTS := "res://assets/specimen/fern_prints/"

func _init() -> void:
    var temp: String = get_script().resource_path.get_base_dir().path_join("tmp")
    for tag in ["fern","ginkgo","redwood","eremopteris","calamites","lepido","maidenhair",
            "frond_a","frond_b","curl_a","curl_b","bracken_a","bracken_b","bracken_c","palm","annul2","dfly"]:
        var path: String = (PRINTS if tag in ["palm","annul2","dfly"] else HERE)+tag+".png"
        var record := Record.new()
        record.field = load(path)
        var pic := Image.new()
        var decoded := pic.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
        assert(decoded == OK)
        pic.generate_mipmaps()
        pic.resize(Record.GRID, Record.GRID, Image.INTERPOLATE_TRILINEAR)
        for y in Record.GRID:
            for x in Record.GRID:
                record.footprint.append(pic.get_pixel(x,y).r8)
        if tag in ["frond_a","frond_b"]:
            var data := FileAccess.open(temp.path_join(tag+".bin"),FileAccess.READ)
            var count := data.get_32()
            var raw := data.get_buffer(12*count).to_float32_array()
            for j in count:
                record.frond.append(Vector3(raw[3*j],raw[3*j+1],raw[3*j+2]))
            record.faces = data.get_buffer(data.get_length()-data.get_position()).to_int32_array()
            assert(record.faces.size()%3 == 0)
        var result := ResourceSaver.save(record,HERE+tag+".res",ResourceSaver.FLAG_COMPRESS)
        if result != OK:
            push_error(error_string(result))
            quit(2)
            return
        print("BAKED ",tag," ",record.field.get_size()," ", record.faces.size()/3)
    quit()
