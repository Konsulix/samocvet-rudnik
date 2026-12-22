## Studio plates. Run with -s and the absolute path to this file.
## -- keys prints the job lists for skulls_copper_view.gd. After rendering,
## -- all assembles the four plates, blitting the source frames at 1:1.
extends SceneTree

const ART := "res://../art/astra/"
const TEMP := ".copper_skull/"
const BG := Color("0d1116")
const PAPER := Color("f5eddf")
const DIM := Color("b9c3c9")
const COPPER := Color("eab280")
const RULE := Color("463e39")
const NAMES := ["Азурит","Куприт","Аквамарин","Изумруд","Малахит","Хризоколла","Самородная медь"]
const TITLES := {"mouflon":"Муфлон","alligator":"Аллигатор","human":"Человек","wolf":"Волк",
    "raven":"Ворон","trex":"Тираннозавр","deer":"Олень"}
const SEEDS := [10,12,40,60,105]
const ORIGINAL := ["Ворон  ·  Золото","Человек  ·  Кварц","Аллигатор  ·  Гранат","Муфлон  ·  Дымчатый кварц","Тираннозавр  ·  Пирит"]
const COLUMNS := ["Венец","Глазница","Зубы"]
const BY := ["Четыре состояния","Жизнь на породе, оперение и золото"]
const NOTES := [
    "Тонкие пластины, сросшиеся в пучки",
    "Ступени из тёмных октаэдров",
    "Длинные прозрачные призмы",
    "Широкие шестигранные срезы",
    "Полосчатые почки и натёки",
    "Голубая корка в трещинах кости",
    "Ветвистая медь и тонкие листы"
]
const PAD := 52
const GAP := 12
const UNIT := 552
const S := 376
const L := 768
const STATE := 576

const FINDS := [
    "azurite/mouflon:132",
    "azurite/alligator:717::11:13:1.04",
    "azurite/human:1119",
    "cuprite/mouflon:150::-14:12:1.04",
    "cuprite/alligator:223::-10:13:1.05",
    "cuprite/human:1762",
    "aquamarine/mouflon:377",
    "aquamarine/alligator:594::0:7:1.03",
    "aquamarine/human:592",
    "emerald/mouflon:11::14:8:1.02",
    "emerald/alligator:72::0:8:1.05",
    "emerald/human:438",
    "malachite/mouflon:480",
    "malachite/alligator:619::0:8:1.05",
    "malachite/human:787",
    "chrysocolla/mouflon:940::11:9:1.025",
    "chrysocolla/alligator:238",
    "chrysocolla/human:580",
    "nativecu/mouflon:365",
    "nativecu/alligator:951::0:8:1.04",
    "nativecu/human:1805"
]
const DETAILS := [
    "azurite/human:1119::0:6:2.61:0.64:0.241",
    "azurite/human:580::0:6:4.15:0.477:0.524",
    "azurite/human:1762::0:6:3.65:0.565:0.79",
    "cuprite/human:1762::0:6:2.64:0.46:0.257",
    "cuprite/human:787::0:6:3.95:0.534:0.516",
    "cuprite/alligator:223::4:16:2.41:0.29:0.625",
    "aquamarine/human:1119::-19:14:1.75:0.522:0.307",
    "aquamarine/human:580::0:6:3.85:0.49:0.503",
    "aquamarine/alligator:3::5:18:2.41:0.28:0.61",
    "emerald/human:1119::-16:15:2.13:0.612:0.272",
    "emerald/human:580::0:6:3.5:0.533:0.505",
    "emerald/human:438::0:6:3.7:0.563:0.775",
    "malachite/human:438::0:6:1.94:0.493:0.284",
    "malachite/human:438::0:6:3.74:0.50:0.526",
    "malachite/human:580::0:6:3.45:0.418:0.776",
    "chrysocolla/human:1119::0:6:2.43:0.638:0.25",
    "chrysocolla/human:580::17:8:3.58:0.52:0.492",
    "chrysocolla/alligator:72::0:6:2.66:0.29:0.64",
    "nativecu/human:438::0:6:1.94:0.485:0.295",
    "nativecu/human:438::0:6:3.85:0.505:0.574",
    "nativecu/human:580::0:6:3.5:0.418:0.776"
]
const STATES := [
    "aquamarine/human:580:100",
    "aquamarine/human:580:78",
    "aquamarine/human:580:59",
    "aquamarine/human:580:34",
    "+chrysocolla/alligator:238",
    "+nativecu/mouflon:233",
    "malachite/wolf:1068::0:6:1.067",
    "azurite/mouflon:940"
]
const LABELS := [
    "Без повреждений  ·  100%",
    "Хорошая сохранность  ·  78%",
    "Со сколами  ·  59%",
    "Повреждён  ·  34%",
    "Хризоколла и цветы",
    "Самородная медь и грибы",
    "Малахит и сорочье оперение",
    "Азурит на золотой кости"
]
const STATE_NOTES := [
    "Аквамарин   ·   Сид 580",
    "Папоротники, цветы, грибы и бабочки"
]

var art := ProjectSettings.globalize_path(ART)
var prints := []
var stage: SubViewport
var serif := FontFile.new()
var sans := FontFile.new()
var strong := FontFile.new()
var w := 0
var h := 0
var errors := 0

func _init() -> void:
    run.call_deferred()

func _require(test: bool, why: String) -> void:
    if test: return
    errors+=1
    push_error(why)

func _label(x: int, y: int, copy: String, face: FontFile, sz: int, colour: Color, align := 0, cap := 0) -> void:
    var s := Label.new()
    s.add_theme_font_override("font",face)
    s.add_theme_font_size_override("font_size",sz)
    s.add_theme_color_override("font_color",colour)
    s.text=copy
    stage.add_child(s)
    var box := s.get_minimum_size().ceil()
    var start := x-roundi(box.x*align*0.5)
    s.position=Vector2(start,y-roundi(box.y*0.5))
    _require(start>=0 and start+box.x<=w and s.position.y>=0 and s.position.y+box.y<=h,copy+" outside plate")
    if cap>0: _require(box.x<cap,copy+" too long "+str(box.x))

func _line(x: int, y: int, length: int, colour := RULE, size := 2) -> void:
    var item := ColorRect.new()
    item.position=Vector2(x,y)
    item.size=Vector2(length,size)
    item.color=colour
    stage.add_child(item)

func _begin(width: int, height: int, title: String, sub: String, num: int) -> void:
    w=width
    h=height
    stage=SubViewport.new()
    stage.size=Vector2i(w,h)
    stage.disable_3d=true
    stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
    root.add_child(stage)
    prints.clear()
    _line(0,0,w,BG,h)
    _label(PAD,43,"GEMCORE     /     МЕДНАЯ ГОРА",strong,21,COPPER)
    _label(w-PAD,43,"ЧЕРЕПА     /     %02d   ИЗ   04"%num,strong,21,COPPER,2)
    _label(PAD,109,title,serif,54,PAPER)
    _label(w-PAD,118,sub,sans,25,DIM,2)
    _line(PAD,165,w-PAD*2)
    _line(PAD,165,83,COPPER,3)

func _image(folder: String, key: String, x: int, y: int, dim: int) -> void:
    var file := art+TEMP+folder+"/"+key.replace("/","_").replace(":","_")+".png"
    var rect := Rect2i(x,y,dim,dim)
    _require(Rect2i(0,0,w,h).encloses(rect),"Frame bounds "+file)
    for job: Array in prints: _require(not rect.intersects(job[1]),"Frame overlap "+file)
    prints.append([file,rect])

func _finish(tag: String) -> void:
    stage.render_target_update_mode=SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    var plate := stage.get_texture().get_image()
    stage.free()
    plate.convert(Image.FORMAT_RGB8)
    for item: Array in prints:
        var src := Image.load_from_file(item[0])
        _require(src!=null and src.get_size()==item[1].size,"Missing or wrong dimensions for "+item[0])
        if src==null: continue
        src.convert(Image.FORMAT_RGB8)
        plate.blit_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),item[1].position)
    if errors: return
    var file := art+"skulls_copper_"+tag+".png"
    _require(plate.save_png(file)==OK,file)
    print("PLATE ",tag," ",prints.size()," frames ",plate.get_size()," ",FileAccess.get_sha256(file))
    plate.resize(1120,roundi(1120.0*h/w),Image.INTERPOLATE_LANCZOS)
    plate.save_png(art+TEMP+tag+"_preview.png")

func _name(key: String) -> String:
    return TITLES[key.get_slice(":",0).get_slice("/",1)]

func _seed(key: String) -> String:
    return key.get_slice(":",1)

func _strip(x: int, y: int, index: int, subtitle: String, length: int) -> void:
    _label(x,y,"%02d"%(index+1),strong,22,COPPER)
    _label(x+48,y-1,NAMES[index],serif,33,PAPER)
    _label(x+length,y+3,subtitle,sans,22,DIM,2)

func _sheet() -> void:
    var row := UNIT+132
    _begin(PAD*2+UNIT*3+2*GAP,198+7*row,"Семь минералов на кости","Муфлон, аллигатор и человек   ·   21 находка",1)
    for i in 7:
        var top := 216+i*row
        _strip(PAD,top,i,NOTES[i],w-PAD*2)
        for j in 3:
            var x := PAD+j*(UNIT+GAP)
            var key: String = FINDS[i*3+j]
            _image("finds",key,x,top+37,UNIT)
            _label(x+5,top+UNIT+66,_name(key),strong,22,PAPER)
            _label(x+UNIT-5,top+UNIT+66,"Сид "+_seed(key),sans,21,COPPER,2)
        if i<6: _line(PAD,top+UNIT+90,w-PAD*2,RULE,1)
    await _finish("sheet")

func _close() -> void:
    var small_row := S+127
    var large_row := L+137
    _begin(PAD*2+3*L+2*GAP,198+small_row*2+large_row*3,"Венец, глазницы и зубы","21 деталь   ·   Съёмка крупным планом",2)
    for i in 7:
        var side := S if i<4 else L
        var span := 3*side+2*GAP
        var x0 := PAD+(i%2)*(span+24) if i<4 else PAD
        var y := 213+(i/2)*small_row if i<4 else 216+small_row*2+(i-4)*large_row
        _strip(x0,y,i,NOTES[i],span)
        for j in 3:
            var x := x0+j*(side+GAP)
            var key: String = DETAILS[i*3+j]
            var sz := 20 if i<4 else 24
            _image("fine" if i<4 else "large",key,x,y+37,side)
            _label(x+3,y+side+66,COLUMNS[j],strong,sz,PAPER)
            _label(x+side-3,y+side+66,_name(key)+"  ·  "+_seed(key),sans,sz,COPPER,2)
        if i<6: _line(x0,y+side+92,span,RULE,1)
    await _finish("close")

func _old() -> void:
    const DIMENSION := 512
    var cell := DIMENSION+GAP
    _begin(PAD*2+5*cell-GAP,1490,"Старая штольня","Пять исходных находок   ·   Одни и те же ракурсы",3)
    _label(PAD,213,"До изменений",serif,32,PAPER)
    _label(w-PAD,215,"Исходная версия  2dc56428",sans,23,DIM,2)
    _label(PAD,881,"После изменений",serif,32,PAPER)
    _label(w-PAD,883,"Все пять пар совпадают попиксельно",sans,23,DIM,2)
    for j in 5:
        var x := PAD+j*cell
        var key := "roll:"+str(SEEDS[j])
        var file := key.replace(":","_")+".png"
        var a := FileAccess.get_sha256(art+TEMP+"before/"+file)
        var b := FileAccess.get_sha256(art+TEMP+"after/"+file)
        _require(not a.is_empty() and a==b,"Original frame changed "+file)
        _image("before",key,x,251,DIMENSION)
        _image("after",key,x,920,DIMENSION)
        _label(x+DIMENSION/2,794,ORIGINAL[j],strong,23,PAPER,1,DIMENSION)
        _label(x+DIMENSION/2,833,"Сид "+str(SEEDS[j]),sans,21,COPPER,1)
    await _finish("old")

func _states() -> void:
    var cell := STATE+GAP
    var row := STATE+186
    _begin(PAD*2+cell*4-GAP,188+row*2,"Сохранность и окружение","Один череп в четырёх состояниях   ·   Ещё четыре находки",4)
    for i in 2:
        var y := 219+i*row
        if i: _line(PAD,y-47,w-PAD*2)
        _label(PAD,y,BY[i],serif,32,PAPER)
        _label(w-PAD,y+2,STATE_NOTES[i],sans,23,DIM,2)
        for j in 4:
            var k := i*4+j
            var x := PAD+j*cell
            var key: String=STATES[k]
            _image("states",key,x,y+39,STATE)
            _label(x+3,y+STATE+74,LABELS[k],strong,24,PAPER,0,STATE-40)
            _label(x+3,y+STATE+109,_name(key)+"  ·  Сид "+_seed(key),sans,20,COPPER)
    await _finish("states")

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var mode := args[0] if not args.is_empty() else "all"
    if mode=="keys":
        print("JOBS finds ",UNIT," ",",".join(FINDS))
        print("JOBS fine ",S," ",",".join(DETAILS.slice(0,12)))
        print("JOBS large ",L," ",",".join(DETAILS.slice(12)))
        print("JOBS states ",STATE," ",",".join(STATES))
        quit()
        return
    _require(serif.load_dynamic_font("C:/Windows/Fonts/georgia.ttf")==OK,"Georgia")
    _require(sans.load_dynamic_font("C:/Windows/Fonts/segoeui.ttf")==OK,"Segoe UI")
    _require(strong.load_dynamic_font("C:/Windows/Fonts/seguisb.ttf")==OK,"Segoe UI Semibold")
    if mode in ["all","old"]: await _old()
    if mode in ["all","sheet"]: await _sheet()
    if mode in ["all","close"]: await _close()
    if mode in ["all","states"]: await _states()
    quit(1 if errors else 0)
