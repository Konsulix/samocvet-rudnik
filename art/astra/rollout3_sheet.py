"""Compose the 1440 px rollout3_view.gd frames and cropped rollout_card.gd captures."""
from pathlib import Path
import csv
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
source = here / "_rollout3"
data = {int(row["seed"]): row for row in csv.DictReader((here / "rollout3_smoky.csv").open())}
groups = [
    ("Дендрит", "Dendrite", "211   /   10,55 %",
     [(262, "Серебряное кружево"), (13, "Золотые веточки"), (45, "Золотое кружево")],
     (45, 730, 575, 570)),
    ("Радужная вуаль", "Iris veil", "243   /   12,15 %",
     [(273, "По наклонной трещине"), (31, "В левом плече двойника"), (63, "В свободном кристалле")],
     (63, 763, 676, 546)),
    ("Пучки на породе", "Tufts", "277   /   13,85 %",
     [(307, "Белые иглы"), ("life15", "Белый веер среди цветов"), (768, "Золотые веера")],
     (768, 889, 960, 500)),
    ("Правило форм", "Gwindel", "177   /   8,85 %",
     [(405, "Веер без значка"), (1, "Мост · Atypical habit"), (41, "Гвиндель · Gwindel"),
      (10, "Гвиндель с фантомом")], None),
]
mixed = [8, 279, 256, 800]
paper, ink, muted, gold, line = "#101319", "#f6ead7", "#bcc7d6", "#f3bd79", "#49423a"
margin, size, gap = 64, 456, 16
width = 2 * margin + 4 * size + 3 * gap
edge = width - margin
page = Image.new("RGB", (width, 4300), paper)
draw = ImageDraw.Draw(page)


def label(x, y, msg, pts=28, fill=ink, face="segoeui", anchor="lm"):
    font = ImageFont.truetype(f"C:/Windows/Fonts/{face}.ttf", pts)
    draw.text((x, y), msg, fill=fill, font=font, anchor=anchor)


def heading(y, title, name, rate):
    draw.line((margin, y, edge, y), fill=line, width=2)
    label(margin, y+45, title, 39, ink, "segoeuib")
    label(margin+size+gap, y+46, name, 32, gold, "segoeui")
    label(edge, y+46, rate, 30, muted, "consola", "rm")


def caption(x, y, key, text):
    label(x+3, y, "№ " + str(key).removeprefix("life"), 26, gold, "segoeuib")
    label(x+size-4, y, text, 25, muted, anchor="rm")


label(margin, 70, "Дымчатый кварц", 74, ink, "georgia")
label(margin+3, 153, "Третья волна и правило форм", 36, gold)
label(edge, 64, "ASTRA    /    SMOKY QUARTZ", 31, muted, "consolab", "rm")
label(edge, 148, "Семена 1–2000    ·    Целостность 100 %", 28, muted, anchor="rm")
y = 210
for title, name, rate, examples, detail in groups:
    heading(y, title, name, rate)
    y += 88
    for i, (key, text) in enumerate(examples):
        x = margin + i*(size+gap)
        frame = Image.open(source/f"{key}.png").convert("RGB")
        assert frame.size == (1440, 1440)
        page.paste(frame.crop((62, 62, 1378, 1378)).resize((size, size), Image.Resampling.LANCZOS), (x, y))
        caption(x, y+size+35, key, text)
    if detail:
        key, u, v, d = detail
        x = edge-size
        frame = Image.open(source/f"{key}.png").convert("RGB")
        crop = frame.crop((u-d//2, v-d//2, u+d//2, v+d//2))
        page.paste(crop.resize((size, size), Image.Resampling.LANCZOS), (x, y))
        caption(x, y+size+35, key, "Крупный план")
    y += size+81

heading(y, "Сочетания", "4–5 генов", "Карточки в игре")
y += 86
for i, key in enumerate(mixed):
    count = len(data[key]["genes"].split())
    assert count in (4, 5)
    x = margin + i*(size+gap)
    card = Image.open(source/"cards"/f"{key}.png").convert("RGB")
    rim = max(range(108,158), key=lambda j: sum(card.getpixel((u,j))[0] for u in range(52,338,4)))
    assert rim in (118,134)
    crop = card.crop((16,rim-4,374,844-rim+4))
    crop = crop.resize((size,round(crop.height*size/crop.width)), Image.Resampling.LANCZOS)
    page.paste(crop, (x,y+(786-crop.height)//2))
    caption(x, y+819, key, "4 гена" if count == 4 else "5 генов")
y += 870
heading(y, "Значки", "До", "После")
y += 86
for item, before, after in [
    ("Обелиск и веер", "Без значка", "Без значка и надбавки"),
    ("Сквозной мост", "Atypical habit", "Atypical habit   ·   6,45 %"),
    ("Гвиндель", "Без значка", "Gwindel   ·   отдельный ген"),
    ("Морион", "Morion", "Morion   ·   цветовой ген"),
    ("Амазонит", "Amazonite   /   amazonite", "Amazonite   /   assoc   ·   спутник"),
    ("Третья волна", "Iris veil", "Iris veil, Dendrite и Tufts"),
]:
    label(margin, y+22, item, 28, ink, "segoeuib")
    label(margin+size+gap, y+22, before, 28, muted)
    label(edge, y+22, after, 28, gold, anchor="rm")
    y += 50
page = page.crop((0,0,width,y+48))
page.save(here/"rollout3_smoky.png")
page.thumbnail((1024,2150))
page.save(source/"sheet.png")
