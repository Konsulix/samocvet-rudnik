"""Assemble the original 390 x 844 game captures, keeping the whole reward panel."""
from pathlib import Path
import csv
import sys
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent

species = sys.argv[1]
shots = here / "work" / species
title, samples = {
    "fluorite": ("Флюорит", [
        ("Живая аномалия", "anomaly", [1457, 23, 50]),
        ("Энгидро", "enhydro", [263, 258, 302]),
        ("Радужная плёнка", "irid", [4, 1563, 660]),
        ("Фантом", "phantom", [5, 14, 13]),
        ("Зоны", "zoned", [69, 420]),
        ("Дендрит", "inkspots", [157, 699]),
        ("Ирисовая вуаль", "iris_veil", [7, 61]),
        ("Лунные врата", "atypical", [17, 26]),
        ("Свободный рост", "floater", [6, 22]),
        ("Серебро", "silver", [15, 25]),
        ("Живая друза", "sprout", [11, 52]),
        ("Коралл", "coral", [35, 40]),
        ("Пузырьки", "bubbles", [38, 49]),
        ("Сочетания", "", [34, 44, 106, 60]),
        ("Жизнь на породе", "life", [5, 8]),
    ]),
    "garnet": ("Гранат", [
        ("Живая аномалия", "anomaly", [135, 31, 94]),
        ("Энгидро", "enhydro", [30, 540, 88]),
        ("Радужная плёнка", "irid", [44, 58, 1551]),
        ("Фантом", "phantom", [89, 522, 1027]),
        ("Зоны", "zoned", [1, 222, 581]),
        ("Дендрит", "inkspots", [102, 504, 605]),
        ("Высокая корона", "atypical", [7, 42]),
        ("Свободный рост", "floater", [6, 13]),
        ("Срастание и жила", "layout", [17, 4]),
        ("Живая друза", "sprout", [52, 1029]),
        ("Коралл", "coral", [35, 40]),
        ("Пузырьки", "bubbles", [49, 56]),
        ("Сочетания", "", [64, 523, 635, 28]),
        ("Жизнь на породе", "life", [8, 24]),
    ]),
}[species]
count = sum(len(ids) for _, _, ids in samples)
with (here / f"catchup_{species}.csv").open(encoding="utf-8") as file:
    rows = {int(row[0]): row for row in list(csv.reader(file))[1:]}

def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)

cream, gold, blue = "#fbecd5", "#ffcb81", "#abd5db"
sheet = Image.new("RGB", (2352, 130 + 670*(count//6)), "#101922")
draw = ImageDraw.Draw(sheet)
draw.text((32, 12), title, fill=cream, font=font(56, True))
draw.text((2318, 55), f"Общие модули    /    {count} игровых карточек", fill=blue, font=font(30), anchor="rm")
index = 0
for title, gene, ids in samples:
    x, y = 32 + index % 6 * 384, 102 + index // 6 * 670
    draw.line((x, y, x + 384 * len(ids) - 16, y), fill="#486271", width=2)
    draw.text((x+4, y+7), title, fill=gold, font=font(25, True))
    for sd in ids:
        traits = rows[sd][2].split()
        if not gene:
            assert len(traits) in (4, 5)
        elif gene == "layout":
            assert rows[sd][3] in ("Intergrowth", "Garnet seam") and not {"pair","seam"} & set(traits)
        elif gene != "life":
            assert gene in traits
        name = ("life" if gene=="life" else "") + str(sd)
        draw.text((x+360, y+24), "№ "+str(sd), fill=blue, font=font(25), anchor="rm")
        with Image.open(shots / (name+".png")) as card:
            assert card.size == (390,844)
            sheet.paste(card.crop((11,114,379,730)), (x,y+44))
        x += 384
        index += 1
assert index == count
sheet.save(here / f"catchup_{species}.png")
