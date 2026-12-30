## Native card contact sheets. Supply the directory of siderite_cards
## output groups. Each source is copied without scaling or a colour pass.
## --path godot --resolution 168x148 -s <path>/siderite_sheet.gd -- <dir>
extends SceneTree

const CW := 390
const CH := 844
const PAD := 32
const STEP := CW+12
const WIDTH := PAD*2+STEP*6-12
const TITLE := 108
const BAND := 88
const ROW := BAND+CH
const DARK := Color("12161c")
const LIGHT := Color("f6edde")
const GOLD := Color("eab471")
const MUTE := Color("b8c2ce")
const JADE := Color("8ed4c2")
const RULE := Color("514332")
const SAME := [25,37,27,553,35,29]

var source: String
var destination: String
var cells := []
var errors := 0

func _init() -> void:
    _run.call_deferred()

func _page(count: int) -> Image:
    cells.clear()
    var page := Image.create_empty(WIDTH,TITLE+ROW*count+PAD,false,Image.FORMAT_RGB8)
    page.fill(DARK)
    return page

func _strip(height: int) -> SubViewport:
    var vp := SubViewport.new()
    vp.size = Vector2i(WIDTH,height)
    vp.render_target_update_mode = SubViewport.UPDATE_ONCE
    root.add_child(vp)
    _line(vp,0,0,WIDTH,DARK,height)
    return vp

func _line(p: Node, x: int, y: int, width: int, color: Color, h := 2) -> void:
    var v := ColorRect.new()
    v.color=color
    v.position=Vector2(x,y)
    v.size=Vector2(width,h)
    p.add_child(v)

func _say(p: Node, s: String, x: int, y: int, px: int, color: Color, to := -1) -> void:
    var label := Label.new()
    label.add_theme_color_override("font_color",color)
    label.add_theme_font_size_override("font_size",px)
    label.text=s
    p.add_child(label)
    var w := ceili(label.get_minimum_size().x)
    var left := to-w if to>=0 else x
    if left<x or left+w>WIDTH:
        push_error("Clipped heading "+s)
        errors+=1
    label.position = Vector2(left,y)

func _stamp(vp: SubViewport, page: Image, y: int) -> void:
    await RenderingServer.frame_post_draw
    var bar := vp.get_texture().get_image()
    bar.convert(page.get_format())
    page.blit_rect(bar,Rect2i(Vector2i.ZERO,bar.get_size()),Vector2i(0,y))
    vp.queue_free()

func _title(page: Image, name: String, detail: String) -> void:
    var vp := _strip(TITLE)
    _say(vp,"Сидерит",PAD,17,54,LIGHT)
    _line(vp,PAD+268,37,2,GOLD,44)
    _say(vp,name,PAD+300,33,32,GOLD)
    _say(vp,detail,1120,41,23,MUTE,WIDTH-PAD)
    _line(vp,PAD,TITLE-2,WIDTH-2*PAD,RULE)
    await _stamp(vp,page,0)

func _row(page: Image, r: int, samples: Array, caption := "") -> void:
    var band := _strip(BAND)
    var y := TITLE+ROW*r
    var left := PAD+STEP*(6-samples.size())/2
    if not caption.is_empty():
        _say(band,caption,PAD,14,24,GOLD)
    for i in samples.size():
        var info: Array = samples[i]
        var x := left+i*STEP
        var name := str(info[1])
        var marker := "№ "+name.get_slice("_",0)
        var path: String = source.path_join(info[0]).path_join(name+".png")
        var org := Vector2i.ZERO
        if info[0]=="archive":
            path=destination.path_join("final_siderite.png")
            org.x=i*CW
        var tile := Rect2i(org,Vector2i(CW,CH))
        var target := Vector2i(x,y+BAND)
        var pic := Image.load_from_file(path)
        if pic==null or pic.get_height()!=CH or pic.get_width()!=(6*CW if info[0]=="archive" else CW):
            push_error("Unexpected card size or missing file "+path)
            errors+=1
            continue
        pic.convert(Image.FORMAT_RGB8)
        page.blit_rect(pic,tile,target)
        cells.append([path,tile,Rect2i(target,tile.size)])
        var color := JADE if info[0]=="flora" else GOLD
        _line(band,x,BAND-4,CW,RULE)
        _line(band,x,BAND-4,52,color)
        if caption.is_empty():
            _say(band,info[2],x,27,24,color)
            _say(band,marker,x+255,28,23,LIGHT,x+CW)
        else:
            _say(band,info[2],x,48,21,MUTE)
            _say(band,marker,x+260,47,22,LIGHT,x+CW)
    await _stamp(band,page,y)

func _save(page: Image, title: String, expected: int) -> void:
    if cells.size()!=expected or errors>0:
        errors+=1
        return
    var file := destination.path_join(title+".png")
    if page.save_png(file)!=OK:
        errors+=1
        return
    # Compare every pixel of every card against the decoded final PNG.
    var actual := Image.load_from_file(file)
    var matches := 0
    for cell: Array in cells:
        var pic := Image.load_from_file(cell[0])
        pic.convert(Image.FORMAT_RGB8)
        if pic.get_region(cell[1]).get_data()==actual.get_region(cell[2]).get_data():
            matches+=1
        else:
            push_error("Changed pixels in "+str(cell[0]))
            errors+=1
    print("SHEET ",title," ",page.get_size()," matched=",matches,"/",expected)
    actual.resize(actual.get_width()/3,actual.get_height()/3,Image.INTERPOLATE_LANCZOS)
    actual.save_png(source.path_join(title+"_preview.png"))

func _compare() -> void:
    var page := _page(2)
    await _title(page,"До и после","Шесть находок   /   одинаковые семена и ракурсы")
    var names := ["Saddles","Iron rose","Comb","Septaria","Stone loom","Moebius"]
    for r in 2:
        var samples := []
        for i in SAME.size():
            samples.append(["archive" if r==0 else "past",SAME[i],names[i]])
        await _row(page,r,samples,"До   /   первая версия" if r==0 else "После   /   вторая версия")
    _save(page,"iter2_siderite_before",12)

func _collection() -> void:
    var page := _page(8)
    await _title(page,"Карточки находок","Вторая версия   /   46 карточек   /   390 × 844")
    await _row(page,0,[
        ["plain",31,"Saddles  ·  Chestnut"],["plain",12,"Saddles  ·  Bronze"],
        ["plain",32,"Saddles  ·  Chestnut"],["plain",10,"Comb  ·  Chestnut"],
        ["plain",89,"Comb  ·  Bronze"],["plain",94,"Comb  ·  Chestnut"]
    ],"Обычные находки")
    await _row(page,1,[
        ["color",98,"Honey"],["color",38,"Honey"],
        ["color",4,"Coffee"],["color",310,"Coffee"],
        ["color",78,"Milky quartz"],["color",127,"Milky quartz"]
    ])
    await _row(page,2,[
        ["past",25,"Rutile"],["optic",179,"Rutile"],
        ["optic",8,"Phantom"],["optic",112,"Phantom"],
        ["optic",117,"Rainbow film"],["optic",143,"Rainbow film"]
    ])
    await _row(page,3,[
        ["optic",206,"Zoned"],["optic",66,"Zoned"],
        ["shapes",33,"Atypical habit"],["shapes",51,"Atypical habit"],
        ["shapes",6,"Floater"],["shapes",13,"Floater"]
    ])
    await _row(page,4,[
        ["shapes",130,"Iron rose"],["shapes",149,"Iron rose"],
        ["shapes",61,"Septaria"],["shapes",137,"Septaria"],
        ["past",35,"Stone loom"],["folds",147,"Stone loom"]
    ])
    await _row(page,5,[
        ["past",29,"Moebius"],["folds",68,"Moebius"],
        ["dust",99,"Druzy"],["dust",56,"Druzy"],
        ["folds",95,"Living druse"],["folds",87,"Living druse"]
    ])
    await _row(page,6,[
        ["multi",392,"Четыре гена"],["multi",118,"Четыре гена"],
        ["multi",289,"Четыре гена"],["multi",722,"Пять генов"],
        ["flora",110,"Жизнь на породе"],["flora",46,"Жизнь на породе"]
    ])
    await _row(page,7,[
        ["stages","246_100","100  ·  Целый"],["stages","246_80","80  ·  Потёртый"],
        ["stages","246_60","60  ·  Со сколами"],["stages","246_30","30  ·  Сломанный"]
    ],"Состояние   /   один образец в четырёх состояниях")
    _save(page,"iter2_siderite",46)

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    source = args[0]
    destination = get_script().resource_path.get_base_dir().get_base_dir()
    await _compare()
    if not args.has("compare"): await _collection()
    print("RESULT errors=",errors)
    quit(1 if errors else 0)
