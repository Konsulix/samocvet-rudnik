"""Assemble the three sets of 512 px SpecView cards and four 800 px detail views."""
from pathlib import Path
import re
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).parent
src = out / "life_tmp"
report = (out / "life_fix2_quartz.txt").read_text(encoding="utf-8")
data = {}
for k in ["original", "double", "x3"]:
    block = report.split("\n"+k+"\n")[1].split("OVERHANG")[0]
    data[k] = {int(i): (int(bad), int(n), float(h)) for i, bad, n, h in re.findall(
        r"RIM (\d+) .*?over=(\d+)/(\d+) px=[\d.]+,([\d.]+),", block)}

seeds = [(10,"Лилии"), (5,"Скипетр на узком основании"), (3,"Розы"), (38,"Вёшенки и азалии"),
         (31,"Белые цветы"), (20,"Скипетр с радужной плёнкой"), (8,"Мухоморы"), (25,"Лисички")]
paper = Image.new("RGB", (2544, 2460), "#0e1920")
draw = ImageDraw.Draw(paper)
white, mint, grey, amber = "#f3f5f4", "#86e1bf", "#b2c5ce", "#f7bd83"


def label(x, y, s, size=25, color=white, bold=False, anchor="lm"):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    draw.text((x,y),s,font=font,fill=color,anchor=anchor)


label(42,57,"Жизнь на камне",53,white,True)
label(42,120,"ГОРНЫЙ ХРУСТАЛЬ     /     ПРАВКА  02",23,mint,True)
label(2502,52,"За краем породы на 48 находках",30,white,True,"rm")
for i,(k,title,col) in enumerate(zip(data,["Было","Цветы ×2","Цветы ×3"],[amber,mint,mint])):
    bad, n, _ = map(sum,zip(*data[k].values()))
    label(1810+i*346,110,f"{title}     {bad} из {n}",27,col,True,"rm")
    print(k, "sheet", sum(data[k][s][0] for s,_ in seeds), sum(data[k][s][1] for s,_ in seeds))
draw.line((42,156,2502,156),fill="#36515b",width=2)

for i,(sd,title) in enumerate(seeds):
    x = 42 + (i%2)*1250
    y = 164 + (i//2)*478
    label(x,y+36,f"№ {sd:02d}",27,mint,True)
    label(x+102,y+36,title,27,white,True)
    hh = "  /  ".join(f"{data[k][sd][2]:.0f}" for k in data)
    label(x+1210,y+36,f"Высота цветка    {hh} пикс.",23,grey,False,"rm")
    for j,(k,txt,col) in enumerate(zip(data,["Было","Цветы ×2","Цветы ×3"],[amber,mint,mint])):
        tile = Image.open(src/f"{k}_{sd}.png")
        assert tile.size == (512,512)
        pos = x+j*406
        paper.paste(tile.resize((398,398),Image.Resampling.LANCZOS),(pos,y+70))
        label(pos+16,y+94,txt,21,col,True)
        bad,n,_ = data[k][sd]
        label(pos+381,y+94,f"{bad} / {n}",20,col,False,"rm")

label(42,2114,"Подушки мха с травой",33,white,True)
label(2502,2114,"Фрагменты карточек с цветами ×2",24,mint,True,"rm")
for i,(sd,cx,cy) in enumerate([(10,223,494),(3,230,486),(31,526,561),(38,280,490)]):
    frame=Image.open(src/f"macro_{sd}.png")
    assert frame.size==(800,800)
    tile=frame.crop((cx-150,cy-61,cx+150,cy+61))
    x=42+i*620
    paper.paste(tile.resize((600,244),Image.Resampling.LANCZOS),(x,2154))
    draw.rectangle((x,2154,x+84,2192),fill="#0e1920")
    label(x+5,2170,f"№ {sd:02d}",22,mint,True)
label(42,2426,"В правом углу кадра указано число экземпляров за краем и общее число папоротников, цветов и грибов. Высота измерена в исходном кадре 512 × 512.",23,grey)
paper.save(out/"life_fix2_quartz.png")
