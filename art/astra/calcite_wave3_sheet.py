"""Use calcite_wave3_view.gd with _calcite/wave3, 1536 and the printed seed list."""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
src = here / "_calcite/wave3"
with (here / "rollout3_calcite.csv").open(encoding="utf-8") as file:
    rows = {int(r["seed"]): r for r in csv.DictReader(file)}
assert len(rows) == 2000
paper = Image.new("RGB", (1920, 4280), "#0e1721")
draw = ImageDraw.Draw(paper)
white, sea, amber, grey = "#f2f4f3", "#88dfcd", "#ffc589", "#b2c4d2"
rule = "#3e5464"
used = []


def text(x, y, string, size, color=white, bold=False, align="lm", limit=1824):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    assert draw.textlength(string, font) <= limit, string
    draw.text((x, y), string, font=font, fill=color, anchor=align)


def heading(y, number, name, note):
    draw.line((48, y, 1872, y), fill=rule, width=2)
    text(48, y+43, number, 28, amber, True)
    text(116, y+42, name, 39, white, True)
    text(1872, y+45, note, 27, grey, align="rm")


def panel(sd, x, y, width, height, cx, cy, fraction):
    with Image.open(src / f"{sd}.png") as image:
        assert image.size == (1536, 1536)
        w = image.width*fraction
        h = w*height/width
        left = min(image.width-w, max(0, cx*image.width-w/2))
        top = min(image.height-h, max(0, cy*image.height-h/2))
        tile = image.convert("RGB").resize((width, height), Image.Resampling.LANCZOS,
                                           box=(left, top, left+w, top+h))
        paper.paste(tile, (x, y))


def caption(x, y, width, sd, name):
    used.append(sd)
    text(x, y, name, 27, sea, True, limit=width-113)
    text(x+width, y, f"№ {sd}", 25, grey, align="rm")


text(48, 69, "Кальцит", 66, white, True)
text(1872, 54, "ASTRA    /    ТРЕТЬЯ ВОЛНА", 27, sea, True, "rm")
text(1872, 97, "16 находок    ·    частоты по семенам 1–2 000", 26, grey, align="rm")
heading(146, "01", "Правило форм", "Слева направо    /    собственный ген, обычная форма и общий ген")
assert rows[323]["genes"] == "iceland_spar"
assert rows[110]["layout"] == "Nailheads" and not rows[110]["genes"]
assert "atypical" in rows[28]["genes"]
for i, (sd, title) in enumerate([(323, "Iceland spar   ·   10,00 %"), (110, "Nailheads   ·   без значка"),
                                 (28, "Atypical habit   ·   6,35 %")]):
    x = 48+616*i
    caption(x, 256, 592, sd, title)
    panel(sd, x, 287, 592, 432, .5, .50, .96 if sd!=110 else .87)

sections = [
    ("Dendrite", "inkspots", "Ветви марганца в толще кристалла",
     [(9, "Куст в исландском шпате", .88, .503, .433, .31),
      (10, "Дерево в розовом зубце", 1., .50, .385, .27),
      (516, "Голубой ромбоэдр", 1., .575, .39, .32)]),
    ("Iris veil", "iris_veil", "Цветная трещина под поверхностью",
     [(17, "Свободный кристалл", 1., .54, .563, .47),
      (208, "На стыке граней", .83, .465, .425, .35),
      (132, "На охристой породе", .98, .55, .38, .43)]),
    ("Tufts", "tufts", "Основание каждого волокна заглублено в породу",
     [(255, "Тёмные пучки", 1., .53, .673, .29),
      (27, "Зелёные иглы", .94, .568, .618, .32),
      (251, "Пучки рядом с медью", .89, .525, .625, .34)]),
]
for j, (name, key, note, samples) in enumerate(sections):
    y = 754+780*j
    freq = sum(key in r["genes"].split() for r in rows.values())/20
    heading(y, f"0{j+2}", name, note+"    /    "+f"{freq:.2f} %".replace(".", ","))
    for i, (sd, title, size, cx, cy, detail) in enumerate(samples):
        assert key in rows[sd]["genes"].split()
        x = 48+616*i
        caption(x, y+109, 592, sd, title)
        panel(sd, x, y+140, 592, 445, .50, .54 if sd==255 else .50, size)
        panel(sd, x, y+591, 592, 158, cx, cy, detail)

heading(3094, "05", "Сочетания", "Две находки с четырьмя генами и две с пятью")
names = dict(inkspots="Dendrite", iris_veil="Iris veil", iceland_spar="Iceland spar", tufts="Tufts",
             druzy="Druzy coat", twin="Twin", atypical="Atypical habit", copper_lace="Copper lace",
             phantom="Phantom", irid="Rainbow film", bubbles="Bubbles")
for i, sd in enumerate((523, 1017, 131, 1065)):
    x = 48+462*i
    genes = rows[sd]["genes"].split()
    assert len(genes) == 4+i//2
    caption(x, 3203, 438, sd, "4 гена" if len(genes)==4 else "5 генов")
    panel(sd, x, 3235, 438, 438, .50, .50, 1. if sd==523 else .87)
    labels = [names[key] for key in genes]
    for line in range(0, len(labels), 2):
        text(x, 3702+line*16, "   ·   ".join(labels[line:line+2]), 23, white, limit=438)

heading(3811, "06", "Значки до и после", "Цвета идут только в зелёную ленту последних находок")
for x, name in [(48, "До"), (597, "После"), (1150, "Что изменилось")]:
    text(x, 3926, name, 26, sea, True)
changes = [("Nailheads", "—", "Обычная форма без надбавки"),
           ("Iceland spar", "Iceland spar", "Сохранил отдельный значок и цену"),
           ("Dark inclusions", "Dendrite", "Новое имя и рисунок, ключ inkspots"),
           ("—", "Iris veil   ·   Tufts", "Два новых значка")]
for j, row in enumerate(changes):
    y = 3978+48*j
    draw.line((48, y-24, 1872, y-24), fill=rule)
    for x, val in zip((48, 597, 1150), row):
        text(x, y, val, 26, white if x!=1150 else grey, limit=710 if x==1150 else 520)
text(48, 4181, "Без изменений", 25, amber, True)
text(290, 4181, "Anomaly   ·   Atypical habit   ·   Bubbles   ·   Copper lace   ·   Coral   ·   Druzy coat   ·   Enhydro", 25, white)
text(290, 4224, "Floater   ·   Limonite stains   ·   Living druse   ·   Phantom   ·   Rainbow film   ·   Silver   ·   Twin   ·   Zoned", 25, white)
assert len(set(used)) == 16
print(",".join(map(str, used)))
paper.save(here / "rollout3_calcite.png")
