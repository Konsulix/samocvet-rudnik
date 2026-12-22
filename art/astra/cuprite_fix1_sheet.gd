## Run with -- <folder with before/ and after/> <output.png>.
## cuprite_cards.gd captured the same queue at --fixed-fps 12, yaw 0.
## The page draws only the captions. Reveal pixels are copied at 1:1.
extends SceneTree

const FACE := preload("res://assets/fonts/IMFellEnglish.ttf")
const TEXT := preload("res://assets/fonts/NunitoSans.ttf")
const PAGE := Vector2i(2400,8160)
const CROP := Rect2i(11,97,368,658)
const PAPER := Color("10151d")
const LIGHT := Color("f6ead7")
const SILVER := Color("b0c1d1")
const GOLD := Color("f3bb78")
const PAIRS := [
    [25,"Кармин"],[7,"Стальной"],[52,"Кошениль"],
    [81,"Кармин"],[41,"Стальной"],[56,"Кошениль"],
    [10,"Малахитовый мираж"],[123,"Красные иглы"],[63,"Лимонит"],
    [20,"Малахитовый мираж"],[278,"Красные иглы"],[154,"Лимонит"],
    [57,"Самородная медь"],[120,"Малахит"],[499,"Спутники"]
]
# First frame on each side, then relative offsets in half-seconds.
const MOTION := [
    [18,"Шкатулка",0,0,[0,4,8]],[253,"Шкатулка",0,0,[0,4,8]],
    [26,"Раскол",0,0,[0,4,8]],[138,"Раскол",0,0,[0,4,8]],
    [141,"Живой прилив",0,0,[0,1,3]],[21,"Живой прилив",4,3,[0,1,3]]
]

var canvas := Node2D.new()
var heavy := FontVariation.new()
var cards := []

func _init() -> void:
    for pair in PAIRS:
        for j in 2:
            cards.append([pair[0],pair[1],j,-1,""])
    for item in MOTION:
        for j in 2:
            for t: int in item[4]:
                var seconds := ("%.1f" % (t*0.5)).replace(".",",")+" с"
                cards.append([item[0],item[1],j,item[2+j]+t,seconds])
    render.call_deferred()

func origin(i: int) -> Vector2i:
    var j := i%6
    var x := 40+380*j+(20*(j/2) if i<30 else 40*(j/3))
    return Vector2i(x,132+726*(i/6))

func label(pos: Vector2, s: String, size: int, color: Color, font: Font, right := false) -> void:
    if right: pos.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    canvas.draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw() -> void:
    canvas.draw_rect(Rect2(Vector2.ZERO,Vector2(PAGE)),PAPER)
    label(Vector2(40,93),"Cuprite",86,LIGHT,FACE)
    label(Vector2(365,57),"МЕДНАЯ ГОРА    /    ПРАВКА 1",26,GOLD,heavy)
    label(Vector2(365,96),"Материал, форма и движение",28,LIGHT,TEXT)
    label(Vector2(2352,57),"21 семя     ·     66 игровых карточек",29,LIGHT,heavy,true)
    label(Vector2(2352,96),"Один ракурс   /   Время от начала каждой серии",25,SILVER,TEXT,true)
    for i in cards.size():
        var info: Array = cards[i]
        var p := Vector2(origin(i))
        var tone := GOLD if info[2] else SILVER
        var tag := "ПОСЛЕ" if info[2] else "ДО"
        canvas.draw_rect(Rect2(p,Vector2(368,2)),Color("394352"))
        canvas.draw_rect(Rect2(p,Vector2(62,3)),tone)
        label(p+Vector2(0,39),tag,20,tone,heavy)
        var desc := "№ %d   %s" % [info[0],info[1]]
        var size := 22
        var room := 215 if i>=30 else 275
        while heavy.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>room:
            size-=1
        label(p+Vector2(86,39),desc,size,LIGHT,heavy)
        if i>=30: label(p+Vector2(368,39),info[4],21,tone,TEXT,true)

func render() -> void:
    var args := OS.get_cmdline_user_args()
    var vp := SubViewport.new()
    vp.size=PAGE
    vp.disable_3d=true
    root.add_child(vp)
    vp.add_child(canvas)
    heavy.base_font=TEXT
    heavy.variation_opentype={0x77676874:790}
    canvas.draw.connect(draw)
    vp.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    var sheet := vp.get_texture().get_image()
    sheet.convert(Image.FORMAT_RGB8)
    for i in cards.size():
        var info: Array = cards[i]
        var name_s := "%d_100_off_clean_0" % info[0]
        if info[3]>=0: name_s+="_series"
        if info[3]>0: name_s+="_"+str(info[3])
        var path := args[0].path_join(["before","after"][info[2]]).path_join(name_s+".png")
        var frame := Image.load_from_file(path)
        if not frame or frame.get_size()!=Vector2i(390,844):
            push_error("Missing or incomplete card "+path)
            quit(2)
            return
        frame.convert(Image.FORMAT_RGB8)
        sheet.blit_rect(frame,CROP,origin(i)+Vector2i(0,51))
    var err := sheet.save_png(args[1])
    print("PLATE ",cards.size()," ",sheet.get_size()," ",error_string(err))
    quit(err)
