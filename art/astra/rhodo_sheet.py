"""Assemble the unscaled game reward panels captured by rhodo_cards.gd.
Usage: py art/astra/rhodo_sheet.py <capture directory>. The extra views of
the rind and the wings use the same 520 px studio at pitch 12 in both versions.
"""
from pathlib import Path
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFont

BASE = Path(__file__).resolve().parent
DIR = Path(sys.argv[1]) if len(sys.argv)>1 else BASE / ".rhodo2"
FONTS = Path(os.environ.get("WINDIR","C:/Windows")) / "Fonts"
OLD = (32,51,76,14,87,94)
ROWS = [
    ("Обычные находки", [("Grand rhomb",3,465),("High vein",243,352),("Dogtooth",388,283)]),
    ("Особые формы и крылья", [("Rose lace",14,108),("Stone rose",87,138),("Glass wings",94,5)]),
    ("Следы роста", [("Dendrite",32,67),("Phantom",51,7),("Zoned",76,36)]),
    ("Иризация и необычный рост", [("Rainbow film",4,20),("Iris veil",12,27),("Atypical habit",15,407)]),
    ("Друзы и свободный рост", [("Druzy",29,348),("Floater",6,375),("Living druse",186,290)]),
    ("Спутник и сочетания", [("Quartz",55,59),("Три признака",44,123),("Четыре признака",158),("Три признака",232)]),
    ("Сохранность и жизнь на породе", [("Целый",8),("Лёгкий износ","8_80"),("Со сколом","8_60"),
            ("Сломанный","8_30"),("Растения и бабочки",721,1818)])
]

GAP, MARGIN, WIDTH, HEIGHT = 12, 32, 358, 576
TOTAL = MARGIN*2 + 6*WIDTH + 5*GAP
BG, INK, SOFT, ACCENT, LINE = "#100e16","#fff0de","#dfcdd1","#efad92","#544049"
TITLE = ImageFont.truetype(str(FONTS/"georgiab.ttf"),43)
HEAD = ImageFont.truetype(str(FONTS/"segoeuib.ttf"),24)
TAG = ImageFont.truetype(str(FONTS/"segoeuib.ttf"),20)
NUM = ImageFont.truetype(str(FONTS/"segoeui.ttf"),19)
STEP = HEIGHT+106
TOP = 116
# The game centres the card and grows it vertically with each line of badges.
BOX = (16,134,374,710)
PLAIN = {key for _,*pair in ROWS[0][1] for key in pair}
GARDEN = set(ROWS[-1][1][-1][1:])

def line_offset(key):
    return 16 if key in PLAIN else (-16 if key in GARDEN else 0)

def top_of_row(i):
    # The first row has no chips. The last row has two lines of them.
    return TOP + STEP*i - (32 if i>0 else 0)

def left(c):
    return MARGIN+c*(WIDTH+GAP)

def put(draw,x,y,value,font=TAG,ink=INK,anchor="lm"):
    draw.text((x,y),value,font=font,fill=ink,anchor=anchor)

def canvas(height,subtitle,note):
    sheet=Image.new("RGB",(TOTAL,height),BG)
    draw=ImageDraw.Draw(sheet)
    put(draw,MARGIN,52,"Родохрозит",TITLE)
    put(draw,MARGIN+349,55,subtitle,HEAD,ACCENT)
    put(draw,TOTAL-MARGIN,55,note,NUM,SOFT,"rm")
    draw.line((MARGIN,99,TOTAL-MARGIN,99),LINE,2)
    return sheet,draw

def panel(key):
    with Image.open(DIR / f"card_{key}.png") as src:
        assert src.size==(390,844)
        pad=line_offset(key)
        return src.convert("RGB").crop((BOX[0],BOX[1]+pad,BOX[2],BOX[3]-pad))

def row(sheet,draw,y,number,heading,groups,old=None):
    put(draw,MARGIN,y+22,f"{number:02}",HEAD,ACCENT)
    put(draw,MARGIN+52,y+22,heading,HEAD)
    column=0
    for label,*keys in groups:
        for key in keys:
            x=left(column)
            draw.line((x,y+49,x+WIDTH,y+49),LINE)
            put(draw,x+4,y+73,label,TAG,SOFT)
            caption="№ "+str(key).replace("_","  ·  ")
            if key==8:
                caption+="  ·  100"
            put(draw,x+WIDTH-4,y+73,caption,NUM,ACCENT,"rm")
            image=old.crop((390*column+BOX[0],BOX[1],390*column+BOX[2],BOX[3])) if old else panel(key)
            sheet.paste(image,(x,y+94))
            column+=1
    assert column==6

def main():
    all_keys = [k for _,groups in ROWS for _,*pair in groups for k in pair]
    if "--keys" in sys.argv:
        print(",".join(map(str,dict.fromkeys(all_keys+list(OLD)))))
        return
    sheet,draw=canvas(TOP+STEP*len(ROWS)+MARGIN,"Вторая итерация","Gemcore    /    42 игровые карточки")
    for number,(heading,groups) in enumerate(ROWS):
        row(sheet,draw,top_of_row(number),number+1,heading,groups)
    out=BASE/"iter2_rhodochrosite.png"
    sheet.save(out)
    with Image.open(out) as saved:
        for i,key in enumerate(all_keys):
            x,y=left(i%6),top_of_row(i//6)+94
            expected=panel(key)
            assert ImageChops.difference(saved.crop((x,y,x+WIDTH,y+expected.height)),expected).getbbox() is None
    sheet,draw=canvas(TOP+STEP*2+WIDTH+94+MARGIN,"До и после","Gemcore    /    Те же шесть находок")
    groups=list(zip(("Grand rhomb","High vein","Dogtooth","Rose lace","Stone rose","Glass wings"),OLD))
    with Image.open(BASE / "final_rhodochrosite.png") as original:
        assert original.size==(390*6,844)
        row(sheet,draw,TOP,1,"Первая версия",groups,original.convert("RGB"))
    row(sheet,draw,TOP+STEP,2,"Вторая версия",groups)
    y=TOP+2*STEP
    put(draw,MARGIN,y+22,"03",HEAD,ACCENT)
    put(draw,MARGIN+52,y+22,"Вид сбоку и сзади",HEAD)
    for i,(sd,angle) in enumerate(((14,88),(14,176),(94,176))):
        for j,(key,label) in enumerate((("old","До"),("new","После"))):
            x=left(2*i+j)
            draw.line((x,y+49,x+WIDTH,y+49),LINE)
            put(draw,x+4,y+73,label,TAG,SOFT)
            put(draw,x+WIDTH-4,y+73,f"№ {sd}   ·   {angle}°",NUM,ACCENT,"rm")
            with Image.open(DIR / f"{key}_{sd}_{angle}.png") as shot:
                assert shot.size==(520,520)
                sheet.paste(shot.convert("RGB").resize((WIDTH,WIDTH),Image.Resampling.LANCZOS),(x,y+94))
    out=BASE/"iter2_rhodochrosite_before.png"
    sheet.save(out)
    with Image.open(out) as saved, Image.open(BASE / "final_rhodochrosite.png") as original:
        old=original.convert("RGB")
        for i,key in enumerate(OLD):
            x,y=left(i),TOP+94
            before=old.crop((390*i+BOX[0],BOX[1],390*i+BOX[2],BOX[3]))
            for expected in [before,panel(key)]:
                assert ImageChops.difference(saved.crop((x,y,x+WIDTH,y+HEIGHT)),expected).getbbox() is None
                y+=STEP
    print("Verified",len(all_keys),"game panels and 6 pairs. Comparison:",sheet.size)

if __name__=="__main__":
    main()
