## Contact prints, with no cropping, scaling, lighting or colour changes.
## --script <this .gd> -- <input_@.png> <seeds,comma-separated> <columns> <out.png>
extends SceneTree

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds := args[1].split(",",false)
    var cols := int(args[2])
    var rows := ceili(float(seeds.size())/cols)
    var sheet: Image
    var sz := Vector2i.ZERO
    for i in seeds.size():
        var path := args[0].replace("@",seeds[i])
        var pic := Image.load_from_file(path)
        if not pic or pic.is_empty():
            push_error("Missing capture "+path)
            quit(2)
            return
        if not sheet:
            sz = pic.get_size()
            sheet = Image.create_empty(cols*sz.x,rows*sz.y,false,pic.get_format())
            sheet.fill(Color("070811"))
        if sz!=pic.get_size() or sheet.get_format()!=pic.get_format():
            push_error("Mismatched capture "+path)
            quit(3)
            return
        sheet.blit_rect(pic,Rect2i(Vector2i.ZERO,sz),Vector2i(i%cols,floori(float(i)/cols))*sz)
    var err := sheet.save_png(args[3])
    print("SHEET ",args[3]," ",sheet.get_size()," ",error_string(err))
    quit(0 if err==OK else 1)
