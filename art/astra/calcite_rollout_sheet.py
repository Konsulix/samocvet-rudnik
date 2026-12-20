"""Assemble the original 390 x 844 game captures, keeping the whole reward panel."""
from pathlib import Path
import csv
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
shots = here / "_calcite/rollout"
samples = [
    ("Живая аномалия", "anomaly", [75, 1030, 351]),
    ("Энгидро", "enhydro", [43, 171, 1537]),
    ("Радужная плёнка", "irid", [12, 133, 1551]),
    ("Фантом", "phantom", [18, 65, 207]),
    ("Молочные зоны", "zoned", [94, 1059]),
    ("Полый каркас", "atypical", [4, 28]),
    ("Свободный рост", "floater", [6, 409]),
    ("Живая друза", "sprout", [11, 22]),
    ("Коралл", "coral", [1451, 787]),
    ("Пузырьки", "bubbles", [38, 243]),
    ("Сочетания", "", [34, 60, 801, 265]),
    ("Жизнь на породе", "life", [3, 25]),
]
with (here / "rollout_calcite.csv").open(encoding="utf-8") as file:
    rows = {int(row[0]): row for row in list(csv.reader(file))[1:]}

def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)

cream, gold, blue = "#fbecd5", "#ffcb81", "#abd5db"
sheet = Image.new("RGB", (2352, 3480), "#101922")
draw = ImageDraw.Draw(sheet)
draw.text((32, 12), "Кальцит", fill=cream, font=font(56, True))
draw.text((2318, 55), "Общие модули    /    30 игровых карточек", fill=blue, font=font(30), anchor="rm")
index = 0
for title, gene, ids in samples:
    x, y = 32 + index % 6 * 384, 102 + index // 6 * 670
    draw.line((x, y, x + 384 * len(ids) - 16, y), fill="#486271", width=2)
    draw.text((x+4, y+7), title, fill=gold, font=font(25, True))
    for sd in ids:
        traits = rows[sd][2].split()
        if not gene:
            assert len(traits) in (4, 5)
        elif gene != "life":
            assert gene in traits
        name = ("life" if gene=="life" else "") + str(sd)
        draw.text((x+360, y+24), "№ "+str(sd), fill=blue, font=font(25), anchor="rm")
        with Image.open(shots / (name+".png")) as card:
            assert card.size == (390,844)
            sheet.paste(card.crop((11,114,379,730)), (x,y+44))
        x += 384
        index += 1
assert index == 30
sheet.save(here / "rollout_calcite.png")
