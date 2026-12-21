"""Pair the two 800px studio passes. The large details are separate camera renders."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ART = Path(__file__).parent
FRAMES = ART / ".skull_tmp"
PAIRS = [
    ("skull_28", "Аллигатор с александритом", "Как на скриншоте"),
    ("skull_95", "Ворон с александритом", "На породе"),
    ("skull_130", "Лиса с флюоритом", "На породе"),
    ("skull_199", "Волк с флюоритом", "На породе"),
    ("skull_6", "Лиса с аметистом", "На кости"),
    ("skull_22", "Тираннозавр с гранатом", "На кости"),
    ("quartz_122", "Кварц", "На породе"),
    ("garnet_199", "Гранат", "На породе"),
    ("pyrite_28", "Пирит", "На породе"),
]
PAPER, DIM, GOLD, LINE = "#f4eddc", "#b2bfc2", "#e7bb76", "#42494c"
W = 2592
sheet = Image.new("RGB", (W, 2788), "#0e1419")
draw = ImageDraw.Draw(sheet)


def text(x, y, msg, size, colour=PAPER, face="segoeui", anchor="lm"):
    font = ImageFont.truetype(f"C:/Windows/Fonts/{face}.ttf", size)
    draw.text((x, y), msg, fill=colour, font=font, anchor=anchor)


def frame(folder, name, x, y, size):
    im = Image.open(FRAMES / folder / (name+".png")).convert("RGB")
    assert im.size == (800, 800)
    sheet.paste(im.resize((size, size), Image.Resampling.LANCZOS), (x, y))


text(52, 48, "СТАРАЯ ШТОЛЬНЯ     /     ЧЕРЕПА И МИНЕРАЛЫ     /     08", 22, GOLD, "seguisb")
text(50, 121, "Лишайник на камне и кости", 62, PAPER, "georgia")
text(W-52, 129, "В каждой паре сохранены сид, свет и ракурс", 29, DIM, anchor="rm")
draw.line((52, 183, W-52, 183), LINE, 2)
for i, (name, title, caption) in enumerate(PAIRS):
    x, y = 52+848*(i%3), 234+545*(i//3)
    text(x, y, title, 33, PAPER, "georgia")
    text(x+792, y, f"Сид {name.split('_')[1]}", 24, GOLD, "seguisb", "rm")
    frame("before8", name, x, y+41, 392)
    frame("finish8", name, x+400, y+41, 392)
    text(x, y+465, "ДО", 21, DIM, "seguisb")
    text(x+400, y+465, "ПОСЛЕ", 21, GOLD, "seguisb")
    text(x+792, y+465, caption, 23, DIM, anchor="rm")

draw.line((52, 1844, W-52, 1844), LINE, 2)
for j, (name, title) in enumerate([("skull_28", "Аллигатор   /   28"), ("quartz_122", "Кварц   /   122")]):
    x = 52+848*j
    text(x, 1900, title, 31, PAPER, "georgia")
    text(x+792, 1900, "КРУПНЫЙ ПЛАН     ×6", 22, GOLD, "seguisb", "rm")
    frame("finish8", name+"_detail", x, 1940, 792)

text(1750, 1900, "Четыре вида лишайника", 35, PAPER, "georgia")
for i, (kind, colour, desc, samples) in enumerate([
    ("Xanthoria", "#f0ac48", "Золотистые лопасти и оранжевые чашечки", "Аллигатор 28, пирит 28"),
    ("Rhizocarpon", "#b8c557", "Жёлто-зелёные островки с чёрной каймой", "Лиса 130"),
    ("Parmelia", "#9eb498", "Серо-зелёные складки со светлым краем", "Лиса 6, кварц 122"),
    ("Lecanora", "#d4cfc5", "Светлая корка с тёмными дисками", "Ворон 95, волк 199, тираннозавр 22, гранат 199"),
]):
    y = 1995+201*i
    draw.ellipse((1752, y-12, 1776, y+12), fill=colour)
    text(1800, y, kind, 39, colour, "georgiai")
    text(1750, y+57, desc, 28)
    text(1750, y+102, samples, 24, DIM)
    if i<3: draw.line((1750, y+151, W-52, y+151), LINE, 2)

sheet.save(ART / "lichen_fix.png")
