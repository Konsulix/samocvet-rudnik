"""Contact sheet of original 390 x 844 game captures. L selects the life pass."""
import csv
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw

here = Path(__file__).resolve().parent
cache = here / ".rollout"
with (here / "rollout_amethyst2.csv").open(encoding="utf-8") as data:
    rows = {r["seed"]:r for r in csv.DictReader(data)}

# Each section has two or three examples. Keep a separate row for mixes and life.
sections = [
    [("Аномалия", "anomaly", [842,1190,320]), ("Фантом", "phantom", [727,55,423])],
    [("Радужная плёнка", "irid", [20,851,512]), ("Свободный рост", "floater", [90,40,260])],
    [("Зональность", "zoned", [173,48]), ("Раздвоение", "atypical", [25,105]), ("Живая друза", "sprout", [8,60])],
    [("Коралл", "coral", [45,623,54]), ("Пузырьки", "bubbles", [81,1246,69])],
    [("Сочетания", "mix", [3,47,61,64]), ("Жизнь на камне", "life", ["L12","L25"])],
]
variants = {"snow":"Снежный", "chevron":"Шеврон", "green":"Зелёный"}
gold, lilac, pale = "#ebc989", "#c5b0ea", "#eeeaf7"
gap, margin = 14, 32
w, h = 354, 616
dx, dy = w+gap, h+74
width = 2*margin+6*dx-gap
sheet = Image.new("RGB",(width,108+len(sections)*dy+margin),"#110f1c")
pen = ImageDraw.Draw(sheet)
def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf",size)

pen.text((margin,52),"Аметист",font=font(48,True),anchor="lm",fill=pale)
pen.text((margin+254,55),"Общие модули",font=font(32),anchor="lm",fill=lilac)
pen.text((width-margin,55),"30 игровых карточек",font=font(23),anchor="rm",fill=lilac)
pen.line((margin,97,width-margin,97),fill="#635379",width=2)
for i,groups in enumerate(sections):
    x, y = margin, 108+i*dy
    for title,key,seeds in groups:
        for j,label in enumerate(seeds):
            sd = str(label).lstrip("L")
            row = rows[sd]
            genes = row["genes"].split()
            if key=="mix":
                assert 4<=len(genes)<=5
                extra=f"{len(genes)} гена" if len(genes)==4 else "5 генов"
            elif key=="life":
                assert f"OURLIFE seed {sd} " in (cache / f"shot{label}.log").read_text(encoding="utf-8")
                extra = ""
            else:
                assert key in genes
                extra = variants[row["phantom"]] if key=="phantom" else ""
                if key=="irid": extra = f"{float(row['irid_area']):.0%}"
                if key=="anomaly" and "scepter" in genes: extra="Скипетр"
            text=title if not j else ""
            if extra: text+=("  ·  " if text else "")+extra
            pen.text((x+3,y+32),text,font=font(21,True),anchor="lm",fill=gold if not j else lilac)
            pen.text((x+w-4,y+32),"№ "+sd,font=font(20,True),anchor="rm",fill=pale)
            # For 320 the award toast has cleared in the second exposure.
            image = Image.open(cache / ("320_later.png" if sd=="320" else f"{label}.png"))
            assert image.size==(390,844) and max(image.getpixel((300,t))[1] for t in (642,675))>53, label
            # A second badge line makes the actual game panel 33 px taller.
            top = next(t for t in range(90,145) if image.getpixel((194,t))[0]>60)
            sheet.paste(image.crop((18,top,18+w,841-top)),(x,y+59+top-113))
            x+=dx
        if x<width-margin:
            pen.line((x-gap//2,y+20,x-gap//2,y+45),fill="#786189",width=2)
    assert x==width-margin+gap
sheet.save(here / "rollout_amethyst2.png")
sheet.thumbnail((1380,2400))
sheet.save(cache / "review.png")
