## Join six unscaled 390 x 844 reveal screens and three 1000 px studio
## views. Use -- <olivine_cards directory> <olivine_view directory> <png>.
## The close-ups are cropped only in empty space around each specimen.
extends SceneTree

const SEEDS := [84,315,207,431,554,359]
const CARD := Vector2i(390,844)
const CLOSE := Vector2i(780,820)
const OFFSETS := [Vector2i(110,64),Vector2i(120,76),Vector2i(108,90)]

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()!=3:
        quit(2)
        return
    var cards := Image.load_from_file(args[0].path_join("preview.png"))
    var details := Image.load_from_file(args[1].path_join("preview.png"))
    if not cards or not details or cards.get_size()!=Vector2i(2340,844) or details.get_size()!=Vector2i(3000,1000):
        quit(2)
        return
    var sheet := Image.create_empty(cards.get_width(),CARD.y+CLOSE.y,false,cards.get_format())
    sheet.blit_rect(cards,Rect2i(Vector2i.ZERO,cards.get_size()),Vector2i.ZERO)
    for i in OFFSETS.size():
        var crop := Rect2i(Vector2i(1000*i,0)+OFFSETS[i],CLOSE)
        sheet.blit_rect(details,crop,Vector2i(i*CLOSE.x,CARD.y))
    var err := sheet.save_png(args[2])
    if err!=OK:
        quit(err)
        return
    var saved := Image.load_from_file(args[2])
    if not saved or saved.get_data()!=sheet.get_data():
        quit(2)
        return
    for i in SEEDS.size():
        var frame := Image.load_from_file(args[0].path_join(str(SEEDS[i])+".png"))
        if not frame or saved.get_region(Rect2i(Vector2i(i*CARD.x,0),CARD)).get_data()!=frame.get_data():
            quit(2)
            return
    print("SHEET ",saved.get_size()," exact card pixels ",SEEDS)
    quit()
