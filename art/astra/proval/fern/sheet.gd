## --headless -s <absolute path> -- <output> <columns> <width, 0 to keep> <png...>
## A lossless join for the final full game cards, also used to proof small previews.
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var cols := int(args[1])
    var width := int(args[2])
    var count := args.size() - 3
    var rows := ceili(float(count) / cols)
    var sheet: Image
    var size := Vector2i.ZERO
    for i in count:
        var cell := Image.load_from_file(args[3 + i])
        if not cell or cell.is_empty():
            push_error("Could not load " + args[3 + i])
            quit(2)
            return
        if width > 0 and width != cell.get_width():
            var h := roundi(float(width) * cell.get_height() / cell.get_width())
            cell.resize(width, h, Image.INTERPOLATE_LANCZOS)
        cell.convert(Image.FORMAT_RGB8)
        if i == 0:
            size = cell.get_size()
            sheet = Image.create_empty(size.x * cols, size.y * rows, false, Image.FORMAT_RGB8)
            sheet.fill(Color("0c0d1d"))
        assert(cell.get_size() == size)
        var at := Vector2i(i % cols, floori(float(i) / cols)) * size
        sheet.blit_rect(cell, Rect2i(Vector2i.ZERO, size), at)
    var status := sheet.save_png(args[0])
    print("SHEET ", sheet.get_size(), " ", error_string(status))
    quit(status)
