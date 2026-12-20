"""Assemble SpecView images without retouching. Capture with wave3_view.gd
--resolution 390x844 -- folder px mode seeds, using these px / mode / seeds:
2048 detail 14,56,114,13,43,1,61,153,15,78,72
2048 straw 8
2048 needles 16
2048 pompom 8
1440 mix 800,1518,1931
"""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).parent
src = out / "w3_tmp"
with (out / "wave3_quartz.csv").open() as f:
    data = {int(row["seed"]): row for row in csv.DictReader(f)}

paper = Image.new("RGB", (1920, 4342), "#101922")
ink = ImageDraw.Draw(paper)
ice, white, muted, gold = "#86d9de", "#f0f3f6", "#b4c6d6", "#efbd75"


def label(x, y, string, size, color=white, bold=False, align="lm"):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    ink.text((x, y), string, font=font, fill=color, anchor=align)


def section(y, number, title, note):
    ink.line((48, y, 1872, y), "#465562", 2)
    label(48, y+47, number, 27, gold, True)
    label(122, y+45, title, 38, white, True)
    label(1872, y+48, note, 24, muted, align="rm")


def render(mode, seed):
    img = Image.open(src / f"{mode}_{seed}.png").convert("RGB")
    assert img.width == img.height == (1440 if mode == "mix" else 2048)
    return img


def panel(img, x, y, width, height, cx=.5, cy=.5, fraction=1.):
    w = img.width*fraction
    h = w*height/width
    a = min(img.width-w, max(0, img.width*cx-w/2))
    b = min(img.height-h, max(0, img.height*cy-h/2))
    assert w >= width
    tile = img.resize((width, height), Image.Resampling.LANCZOS, box=(a, b, a+w, b+h))
    paper.paste(tile, (x, y))


label(48, 69, "Горный хрусталь", 63, white, True)
label(1872, 73, "ASTRA    /    ТРЕТЬЯ ВОЛНА ГЕНОВ", 28, ice, True, "rm")
section(136, "01", "Дендрит", "Четыре цвета включения     /     Под каждой находкой — крупный план")
trees = [(14, "Серебро", .525, .26, .27), (56, "Марганец", .554, .383, .408),
         (114, "Чёрный", .514, .341, .411), (13, "Золото", .50, .47, .582)]
for j, (sd, color, x0, y0, span) in enumerate(trees):
    x = 48+460*j
    img = render("detail", sd)
    assert "inkspots" in data[sd]["genes"]
    label(x, 253, color, 29, ice, True)
    label(x+444, 253, f"№ {sd}", 24, muted, align="rm")
    panel(img, x, 286, 444, 444, fraction=.923)
    panel(img, x, 736, 444, 444, x0, y0, span)

section(1230, "02", "Пучки на породе", "Слева и в центре — Astra     /     Справа — игровой кварц для сравнения")
tufts = [
    [(43, "Золотистый веер", .543, .722, .49), (1, "Ржавый веер", .533, .704, .606),
     (8, "straw", .359, .633, .565)],
    [(61, "Зелёные иглы", .627, .656, .387), (153, "Белые иглы", .742, .705, .451),
     (16, "needles", .467, .72, .446)],
    [(15, "Ржавые пуховки", .609, .773, .492), (78, "Тёмные пуховки", .618, .605, .39),
     (8, "pompom", .372, .662, .406)]]
for i, row in enumerate(tufts):
    y = 1342+748*i
    for j, (sd, title, u, v, span) in enumerate(row):
        x = 48+612*j+(12 if j==2 else 0)
        if j==2:
            img = render(title, sd)
            label(x, y+14, "Игра   /   "+title, 28, gold, True)
        else:
            assert "tufts" in data[sd]["genes"]
            img = render("detail", sd)
            label(x, y+14, title, 28, ice, True)
        label(x+588, y+14, f"№ {sd}", 24, muted, align="rm")
        panel(img, x, y+39, 588, 480, cy=.492)
        panel(img, x, y+525, 588, 187, u, v, span)

section(3600, "03", "Сочетания", "Четыре и пять генов на одной находке")
names = {"atypical":"Atypical habit", "inkspots":"Dendrite", "zoned":"Zoned", "tufts":"Tufts",
         "iris_veil":"Iris veil", "irid":"Rainbow film", "silver":"Silver", "twin":"Twin",
         "limonite":"Limonite stains", "bubbles":"Bubbles", "scepter":"Scepter"}
for j, sd in enumerate([72, 800, 1518, 1931]):
    x = 48+460*j
    img = render("detail" if sd==72 else "mix", sd)
    genes = [names[key] for key in data[sd]["genes"].split()]
    assert len(genes) in (4, 5)
    panel(img, x, 3696, 444, 444, fraction=.944)
    label(x, 4176, f"№ {sd}", 27, ice, True)
    label(x, 4221, "  ·  ".join(genes[:2]), 23)
    label(x, 4257, "  ·  ".join(genes[2:]), 23)
paper.save(out/"wave3_quartz.png")
