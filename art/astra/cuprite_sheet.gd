## Reproduce the two plates from a batch of actual 390 x 844 Reveal cards.
## -- list prints the cuprite_cards.gd queue. Then -- <captures> <output>.
## The viewport draws type and rules only. Card pixels are copied 1:1.
extends SceneTree

const Q := preload("res://scripts/astra/cuprite.gd")
const DISPLAY := preload("res://assets/fonts/IMFellEnglish.ttf")
const TEXT := preload("res://assets/fonts/NunitoSans.ttf")
const PAGE := Vector2i(2400,5656)
const FRAME := Rect2i(11,91,368,668)
const ROW := 786
const TOP := 154
const GOLD := Color("ebc283")
const CREAM := Color("ffefd8")
const STEEL := Color("acc0ce")
const RULE := Color("3e4650")
const FORMS := ["вершина","наклонная жила","кубы","седловина","терраса","винтовой рост","шкатулка"]

# One specimen with clear faces, a second with the corresponding chip selected.
const PAIRS := [
    ["cuprite_carmine",25,81], ["cuprite_steel",7,41], ["cuprite_cochineal",52,56],
    ["cuprite_casket",18,253], ["cuprite_fault",26,138], ["cuprite_halls",20,10],
    ["cuprite_tide",141,21], ["cuprite_rind",11,235], ["cuprite_chalcotrichite",123,278],
    ["irid",195,128], ["zoned",162,167], ["limonite",63,154],
    ["atypical",12,520], ["nativecu",57,110], ["malachite",120,85],
]
const MIX := [95,89,470,499]
const TIME_SERIES := "141_100_off_clean_0_series"
const TIME_FRAMES := [1,4]
const DAMAGE := 11
const LEVELS := [100,77,58,25]
const LIVES := [33,46]
const FINAL := ["167_100_off_clean","10_100_off_clean","520_100_off_clean_-18","195_100_off_clean","22_100_off_clean","48_100_off_clean_24"]

var entries := PackedStringArray()
var headers := []
var notes := PackedStringArray()
var totals := {}
var body := FontVariation.new()
var heavy := FontVariation.new()
var canvas := Node2D.new()
var folder: String
var destination: String

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    _index()
    if args.size()!=2:
        var queue := PackedStringArray()
        for key in entries+PackedStringArray(FINAL):
            var take := TIME_SERIES if key.begins_with(TIME_SERIES) else key
            if take not in queue: queue.append(take)
        print("CARDS ",",".join(queue))
        canvas.free()
        quit()
        return
    folder=args[0]
    destination=args[1]
    render.call_deferred()

func _index() -> void:
    for sd in range(1,2001):
        for key in Q.genes(sd):
            totals[key] = totals.get(key,0)+1
    for pair in PAIRS:
        var key: String = pair[0]
        var name_s: String = Q.genes(pair[1])[key]
        var percent := ("%.2f" % (totals[key]/20.0)).replace(".",",")+" %"
        headers.append([entries.size(),2,name_s,percent])
        assert(pair[1]!=pair[2] and Q.genes(pair[2]).has(key))
        for i in [1,2]:
            var sd: int = pair[i]
            var form := Q.Plan.new(sd,true,true).habit
            var pick := "clean" if i==1 else key.replace("_","+")
            entries.append(str(sd)+"_100_off_"+pick)
            notes.append("№ %d    ·    %s" % [sd,FORMS[form]])
    headers.append([30,4,"Сочетания признаков",""])
    for sd: int in MIX:
        var count := Q.genes(sd).size()
        assert(count>=4 and count<=5)
        entries.append(str(sd)+"_100_off_clean")
        notes.append("№ %d    ·    %d %s" % [sd,count,"гена" if count==4 else "генов"])
    headers.append([34,2,"Smelter's tide","в движении"])
    for step: int in TIME_FRAMES:
        entries.append(TIME_SERIES+("_"+str(step) if step else ""))
        var age := ("%.1f" % ((step-TIME_FRAMES[0])*0.5)).replace(".",",")
        notes.append("№ %s    ·    %s с" % [TIME_SERIES.get_slice("_",0),age])
    headers.append([36,4,"Как меняется скол",""])
    for integrity: int in LEVELS:
        entries.append(str(DAMAGE)+"_"+str(integrity)+"_off_clean")
        notes.append("№ %d    ·    целостность %d %%" % [DAMAGE,integrity])
    headers.append([40,2,"Жизнь на породе","по семени"])
    for sd: int in LIVES:
        entries.append(str(sd)+"_100_roll_clean")
        notes.append("№ %d" % sd)
    var featured := {}
    for key: String in FINAL: featured.merge(Q.genes(int(key.get_slice("_",0))))
    for key in totals: assert(featured.has(key))
    assert(totals.size()==PAIRS.size() and entries.size()==42 and FINAL.size()==6)

func col(i: int) -> int:
    return 48+776*((i%6)/2)+384*(i%2)

func row(i: int) -> int:
    return TOP+(i/6)*ROW

func label(p: Vector2, text: String, size: int, color: Color, font: Font, right := false) -> void:
    var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
    if right: p.x-=width
    canvas.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func heading() -> void:
    canvas.draw_rect(Rect2(Vector2.ZERO,Vector2(PAGE)),Color("10141b"))
    label(Vector2(50,108),"Cuprite",92,CREAM,DISPLAY)
    label(Vector2(410,71),"МЕДНАЯ ГОРА",29,GOLD,heavy)
    label(Vector2(410,111),"Куприт  ·  формы, гены и спутники",26,STEEL,body)
    label(Vector2(2352,71),"2 000 семян",32,CREAM,heavy,true)
    label(Vector2(2352,111),"Доля находок с каждым признаком",25,STEEL,body,true)
    for it in headers:
        var i: int = it[0]
        var x := col(i)
        var y := row(i)
        var end := col(i+it[1]-1)+FRAME.size.x
        canvas.draw_rect(Rect2(x,y,end-x,2),RULE)
        canvas.draw_rect(Rect2(x,y,66,2),GOLD)
        label(Vector2(x,y+47),it[2],33,CREAM,heavy)
        label(Vector2(end,y+45),it[3],25,GOLD,body,true)
    for i in notes.size():
        label(Vector2(col(i),row(i)+83),notes[i],23,STEEL,body)

func copy(plate: Image, key: String, source: Rect2i, pos: Vector2i) -> bool:
    var frame := Image.load_from_file(folder.path_join(key+".png"))
    if not frame or frame.get_size()!=Vector2i(390,844):
        push_error("Missing or incomplete Reveal card "+key)
        return false
    frame.convert(Image.FORMAT_RGB8)
    plate.blit_rect(frame,source,pos)
    return true

func render() -> void:
    var vp := SubViewport.new()
    vp.size=PAGE
    vp.disable_3d=true
    root.add_child(vp)
    vp.add_child(canvas)
    body.base_font=TEXT
    heavy.base_font=TEXT
    body.variation_opentype={0x77676874:540}
    heavy.variation_opentype={0x77676874:810}
    canvas.draw.connect(heading)
    vp.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    var plate := vp.get_texture().get_image()
    plate.convert(Image.FORMAT_RGB8)
    var six := Image.create_empty(390*6,844,false,Image.FORMAT_RGB8)
    for i in FINAL.size():
        if not copy(six,FINAL[i],Rect2i(0,0,390,844),Vector2i(i*390,0)):
            quit(2)
            return
    for i in entries.size():
        if not copy(plate,entries[i],FRAME,Vector2i(col(i),row(i)+97)):
            quit(2)
            return
    var err := six.save_png(destination.path_join("final_cuprite.png"))
    if err==OK: err=plate.save_png(destination.path_join("genes_cuprite.png"))
    print("SHEET ",six.get_size()," ",plate.get_size()," ",error_string(err))
    quit(err)
