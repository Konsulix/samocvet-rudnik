"""Assemble the unscaled SpecView captures from life_sizes.gd at 844x844."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).parent
src = out / "life_tmp"
paper = Image.new("RGB", (2192, 1820), "#0d151e")
pen = ImageDraw.Draw(paper)
white, mint, grey = "#eef5f9", "#84e3c9", "#bdccd9"


def label(x, y, text, size, colour=white, bold=False, anchor="lm"):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    pen.text((x, y), text, font=font, fill=colour, anchor=anchor)


def card(col, y, path, title, note):
    x = 32 + col * 528 + (32 if col > 1 else 0)
    image = Image.open(src / (path+".png"))
    assert image.size == (512, 512)
    paper.paste(image, (x, y))
    label(x+18, y+28, title, 22, white, True)
    label(x+494, y+28, note, 22, mint, True, "rm")


label(32, 54, "Жизнь на камне", 48, bold=True)
label(2160, 58, "ГОРНЫЙ ХРУСТАЛЬ     /     01", 22, mint, True, "rm")
label(32, 122, "Игра и Astra", 29, mint, True)
label(32, 164, "Высота крупнейшего экземпляра в процентах от высоты камня", 24, grey)
label(1120, 122, "Где садятся бабочки", 29, mint, True)
label(1120, 164, "На каждом камне растут мох с травой, папоротники, цветы и грибы", 24, grey)
columns = [
    ("mushrooms", "Лисички", 9, "8,1 %", "8,0 %"),
    ("flowers", "Горечавки", 9, "12,9 %", "14,3 %"),
    ("fronds", "Папоротники", 33, "37,3 %", "35,1 %"),
]
for row, (key, name, seed, ref, test) in enumerate(columns):
    y = 216 + row * 528
    card(0, y, f"reference_{key}_508", f"Игра   № 508    /    {name}", ref)
    card(1, y, f"astra_{key}_{seed}", f"Astra   № {seed}    /    {name}", test)
sites = [(8, "Порода"), (30, "Цветок"), (16, "Цветок"),
         (25, "Цветок"), (2, "Мох"), (35, "Гриб")]
for i, (seed, perch) in enumerate(sites):
    card(2 + i % 2, 216 + i // 2 * 528, f"mixed_mixed_{seed}", f"Astra   № {seed}", perch)
paper.save(out / "life_fix1_quartz.png")
