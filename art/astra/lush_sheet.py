"""Assemble the paired Godot captures in lush_tmp/{before,release} with Pillow.
Pass --keys for the last argument list of lush_view.gd on either revision.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
# Identical 390-pixel crop origin within both 1024-pixel renders.
SHOTS = [
    ("amethyst2-19-roll", "Аметист", "Мох и папоротники", 563, 510),
    ("quartz-4-roll", "Горный хрусталь", "Мох и грибы", 100, 494),
    ("amethyst2-11-roll", "Аметист", "Мох на стенке жеоды", 505, 249),
    ("alexandrite-4-roll", "Александрит", "Мох и грибы", 336, 513),
    ("quartz-3-roll", "Горный хрусталь", "Папоротники на кромке", 42, 496),
    ("calcite-3-roll", "Кальцит", "Папоротники под навесом", 621, 512),
    ("pyrite-45-roll", "Пирит", "Мох и папоротники", 505, 583),
    ("garnet-41-roll", "Гранат", "Мох и папоротники на крутом склоне", 44, 44),
    ("smoky-36-roll", "Дымчатый кварц", "Мох, папоротники и цветы", 60, 377),
    ("fluorite-623-roll", "Флюорит", "Папоротники, цветы и грибы", 21, 361),
    ("gold-46-roll", "Золото", "Мох, папоротники, грибы и бабочка", 589, 429),
    ("quartz-8-all", "Горный хрусталь", "Все шесть видов", 617, 362),
    ("smoky-3-all", "Дымчатый кварц", "Все шесть видов", 247, 461),
]

if "--keys" in sys.argv:
    print(" ".join(row[0] for row in SHOTS))
    sys.exit()

W, SIDE, TOP, ROW = 1680, 390, 162, 468
COL = [36, 438, 852, 1254]
paper = Image.new("RGB", (W, TOP + ROW * len(SHOTS) + 35), "#101618")
draw = ImageDraw.Draw(paper)
white, green, grey, gold = "#f4f3ea", "#a7e7b0", "#b6c4c6", "#f7cd8b"


def label(x, y, txt, size, colour, bold=False, right=False):
    face = "segoeuib.ttf" if bold else "segoeui.ttf"
    font = ImageFont.truetype(face, size)
    draw.text((x, y), txt, font=font, fill=colour, anchor="rm" if right else "lm")


label(36, 51, "Жизнь на камне", 48, white, True)
label(W-36, 52, "9 минералов   /   11 игровых розыгрышей   /   2 проверки со всеми видами", 23, grey, right=True)
for j, x in enumerate(COL):
    title = ("До" if j % 2 == 0 else "После") + ("   ·   Карточка 390 × 390" if j < 2 else "   ·   Фрагмент ×2,63")
    label(x, 123, title, 23, grey if j % 2 == 0 else green, True)

for i, (key, name, note, left, top) in enumerate(SHOTS):
    y = TOP + i * ROW
    _, seed, mode = key.split("-")
    draw.line((36, y, W-36, y), "#394647")
    label(36, y+31, f"{i+1:02}", 19, green if mode == "roll" else gold, True)
    label(94, y+30, f"{name}   ·   № {seed}", 25, white, True)
    label(COL[2], y+31, note, 21, grey)
    label(W-36, y+31, "Игра" if mode == "roll" else "Принудительно", 20,
          green if mode == "roll" else gold, True, True)
    for j, state in enumerate(["before", "release"]):
        with Image.open(HERE / "lush_tmp" / state / (key+".png")) as im:
            assert im.size == (1024, 1024)
            src = im.convert("RGB")
            paper.paste(src.resize((SIDE, SIDE), Image.Resampling.LANCZOS), (COL[j], y+58))
            paper.paste(src.crop((left, top, left+SIDE, top+SIDE)), (COL[j+2], y+58))

label(36, paper.height-22, "Одинаковые зерно и ракурс внутри пары. Справа показан один и тот же участок кадра 1024 × 1024.", 19, grey)
paper.save(HERE / "lush_check.png")
