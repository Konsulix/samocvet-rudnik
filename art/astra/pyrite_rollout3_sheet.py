"""Rebuild from the studio and reward card captures in pyrite_work.

studio.gd -- pyrite 12,43,78,73,94,406,174 <work>/r3_sheet@_%.png 1600 7 12 1 portrait
python pyrite_rollout_shots.py 100 861 1395 1722
"""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
WORK = HERE / "pyrite_work"
DATA = {int(row["seed"]): row for row in csv.DictReader(
    (HERE / "rollout3_pyrite.csv").read_text(encoding="utf-8").splitlines())}
PAGE = Image.new("RGB", (1600, 2890), "#0e111a")
PEN = ImageDraw.Draw(PAGE)
CREAM, GOLD, COOL, DIM = "#fff2d6", "#f0c16f", "#becbdc", "#394151"


def write(x, y, text, size, face="segoeui", fill=CREAM, align="lt"):
    font = ImageFont.truetype(f"C:/Windows/Fonts/{face}.ttf", size)
    PEN.text((x, y), text, font=font, anchor=align, fill=fill)


def heading(y, text, right, x=56, end=1544):
    PEN.line((x, y, end, y), fill=DIM, width=2)
    write(x, y+18, text, 32, "segoeuib", GOLD)
    write(end, y+24, right, 23, "segoeui", COOL, "rt")


def study(sd, x, y, w, crop, label):
    # Crop the detail from the same frame as the specimen above it.
    with Image.open(WORK / f"r3_sheet{sd}_7.png") as shot:
        assert shot.size == (1600, 1600)
        PAGE.paste(shot.resize((w, w), Image.Resampling.LANCZOS), (x, y))
        height = 328 if sd in (12, 78) else 256
        width = round(w*height/200)
        left, top = crop[0]-width//2, crop[1]-height//2
        assert 0 <= left <= 1600-width and 0 <= top <= 1600-height
        detail = shot.crop((left, top, left+width, top+height))
        PAGE.paste(detail.resize((w, 200), Image.Resampling.LANCZOS), (x, y+w+5))
    write(x+8, y+w+224, f"№ {sd}", 24, "consolab", GOLD)
    write(x+w-8, y+w+222, label, 23, "segoeui", CREAM, "rt")


write(56, 38, "Пирит", 76, "georgia")
write(344, 65, "Третья волна и правило форм", 37, "segoeui", COOL)
write(1544, 51, "ASTRA   /   FeS₂", 27, "segoeuib", GOLD, "rt")
write(1544, 95, "Семена 1–2000", 22, "segoeui", COOL, "rt")
heading(150, "Tufts", "268 находок   ·   13,40 %")
study(12, 56, 221, 484, (1126, 835), "Ржавый веер")
study(43, 558, 221, 484, (1144, 921), "Ржавые иглы")
study(78, 1060, 221, 484, (790, 1172), "Тёмный веер")

heading(992, "Crystal crust", "95 находок   ·   4,75 %", end=792)
heading(992, "Pyrite sun", "199 находок   ·   9,95 %", x=808)
study(73, 56, 1063, 360, (587, 1000), "Россыпь кубиков")
study(94, 432, 1063, 360, (264, 989), "Друза на гранях")
study(406, 808, 1063, 360, (813, 695), "Солнце")
study(174, 1184, 1063, 360, (310, 654), "С кораллом")

heading(1706, "Сочетания на карточке", "35 находок с четырьмя генами   ·   2 с пятью")
for i, sd in enumerate((100, 861, 1395, 1722)):
    x = 56+376*i
    n = len(DATA[sd]["genes"].split())
    assert n in (4, 5)
    with Image.open(WORK / f"{sd}.png") as shot:
        assert shot.size == (390, 844)
        PAGE.paste(shot.crop((15, 107, 375, 737)), (x, 1780))
    write(x, 2428, f"№ {sd}", 24, "consolab", GOLD)
    write(x+360, 2426, "4 гена" if n == 4 else "5 генов", 23, "segoeui", CREAM, "rt")

heading(2490, "Значки до и после", "15 прежде   ·   14 теперь")
for j, (name, line) in enumerate((
    ("Сняты", "Pyritohedron   ·   Octahedra   ·   Hopper"),
    ("Добавлены", "Tufts   ·   Crystal crust"),
    ("Сохранены", "Pyrite sun   ·   Atypical habit   ·   Floater   ·   Rainbow film   ·   Zoned   ·   Anomaly   ·   Druzy coat"),
    ("", "Limonite stains   ·   Silver   ·   Living druse   ·   Coral   ·   Bubbles"),
)):
    y = 2575+j*48
    write(56, y, name, 25, "segoeuib", COOL)
    write(312, y, line, 25)
PEN.line((56, 2785, 1544, 2785), fill=DIM, width=2)
write(56, 2818, "Пирит непрозрачен. Dendrite и Iris veil отключены.", 24, "segoeui", COOL)
write(1544, 2818, "Сквозной каркас   ·   141 из 2000   ·   7,05 %", 24, "segoeui", GOLD, "rt")
PAGE.save(HERE / "rollout3_pyrite.png")
PAGE.thumbnail((1040, 1900), Image.Resampling.LANCZOS)
PAGE.save(WORK / "r3_preview.png")
