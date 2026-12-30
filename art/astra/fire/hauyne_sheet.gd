## Join the six unmodified 390 x 844 in-game captures, left to right.
## Usage: --headless --path godot -s <absolute path> -- <output> <six PNGs>
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var card := Vector2i(390,844)
    if args.size()!=7:
        push_error("Provide one destination and six captures")
        quit(1)
        return
    var image := Image.create_empty(6*card.x,card.y,false,Image.FORMAT_RGB8)
    for i in 6:
        var src := Image.load_from_file(args[i+1])
        if not src or src.get_size()!=card:
            push_error("Invalid capture: "+args[i+1])
            quit(2)
            return
        src.convert(Image.FORMAT_RGB8)
        image.blit_rect(src,Rect2i(Vector2i.ZERO,card),Vector2i(i*card.x,0))
    var err := image.save_png(args[0])
    print("SHEET ",image.get_size()," ",error_string(err))
    quit(err)
