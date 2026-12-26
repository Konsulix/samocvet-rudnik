## Convert the precomputed field to a filterable 3D texture. This is an
## offline import helper. The runtime build only loads the finished resource.
extends SceneTree

func _init() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Use the Mobile renderer for the offline 3D texture conversion")
        quit(1)
        return
    const W := 112
    const H := 144
    const D := 64
    var folder: String = get_script().resource_path.get_base_dir()
    var bytes := FileAccess.get_file_as_bytes(folder.path_join("hauyne_work/fire.rgb"))
    if bytes.size()!=W*H*D*3:
        push_error("Run hauyne_plume.py first")
        quit(1)
        return
    var images: Array[Image] = []
    for z in D:
        var first := z*W*H*3
        images.append(Image.create_from_data(W,H,false,Image.FORMAT_RGB8,bytes.slice(first,first+W*H*3)))
    var volume := ImageTexture3D.new()
    var err := volume.create(Image.FORMAT_RGB8,W,H,D,false,images)
    if err==OK:
        err = ResourceSaver.save(volume,"res://assets/astra/hauyne_flame.res",ResourceSaver.FLAG_COMPRESS)
    print("PLUME ",volume.get_width()," x ",volume.get_height()," x ",volume.get_depth()," ",error_string(err))
    quit(err)
