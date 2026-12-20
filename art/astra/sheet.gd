## Copy PNGs into a contact sheet. No colour, lighting or post-processing changes.
## --headless --script <absolute path> -- output.png columns tile_width input1.png input2.png ...
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var inputs := args.slice(3)
    var cols := int(args[1])
    var width := int(args[2])
    var sheet := Image.new()
    var size := Vector2i()
    var rows := ceili(float(inputs.size()) / cols)
    var index := 0
    for path in inputs:
        var picture := Image.load_from_file(path)
        if not picture or picture.is_empty():
            push_error("Could not read " + path)
            quit(2)
            return
        if width > 0 and width != picture.get_width():
            picture.resize(width, roundi(float(width) * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
        picture.convert(Image.FORMAT_RGB8)
        if index == 0:
            size = picture.get_size()
            sheet = Image.create(size.x * cols, size.y * rows, false, Image.FORMAT_RGB8)
        assert(size == picture.get_size())
        var pos := Vector2i(index % cols, floori(float(index) / cols)) * size
        sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), pos)
        index += 1
    var err := sheet.save_png(args[0])
    print("SHEET ", sheet.get_size(), " ", args[0], " ", error_string(err))
    quit(err)
