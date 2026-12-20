"""Assemble the stills from rollout3_gold_view.gd and the measured chip lists."""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
shots = here / "_gold" / "rollout3"
with (here / "rollout3_gold.csv").open(encoding="utf-8") as f:
    census = {int(row["seed"]): row for row in csv.DictReader(f)}

labels = {
    "anomaly": "Anomaly", "atypical": "Atypical habit", "bubbles": "Bubbles",
    "celestine": "Celestine", "coral": "Coral", "druzy": "Druzy coat",
    "electrum": "Electrum", "floater": "Floater", "garnet": "Garnet",
    "limonite": "Limonite stains", "sprout": "Living druse", "milk_quartz": "Milk quartz",
    "irid": "Rainbow film", "silver": "Silver", "zoned": "Zoned",
    "tufts": "Tufts", "crust": "Crystal crust",
}
assert set(labels) == {key for row in census.values() for key in row["genes"].split("|") if key}
sheet = Image.new("RGB", (2112, 2930), "#101319")
draw = ImageDraw.Draw(sheet)
gold, cream, soft, mint = "#f4c274", "#fff1d7", "#bdc6cf", "#91ddc1"


def text(x, y, value, size=28, colour=cream, font="segoeui", right=False):
    face = ImageFont.truetype(f"C:/Windows/Fonts/{font}.ttf", size)
    draw.text((x, y), value, font=face, anchor="rm" if right else "lm", fill=colour)


def heading(y, number, title, note):
    draw.line((48, y, 2064, y), "#69563d", 2)
    text(50, y+43, number, 28, gold, "seguisb")
    text(125, y+41, title, 39, cream, "georgia")
    text(2060, y+44, note, 27, soft, right=True)


def photo(sd, x, y, width, height):
    im = Image.open(shots / f"{sd}.png").convert("RGB")
    assert im.size == (1280, 1280)
    h = round(1200*height/width)
    box = (40, 640-h//2, 1240, 640+h//2)
    sheet.paste(im.crop(box).resize((width, height), Image.Resampling.LANCZOS), (x, y))
    text(x+20, y+33, f"№ {sd}", 24, gold, "seguisb")
    return im


def genes(sd):
    return [labels[key] for key in census[sd]["genes"].split("|") if key]


text(48, 80, "Самородное золото", 78, cream, "georgia")
text(2060, 60, "ASTRA     /     ТРЕТЬЯ ВОЛНА", 32, gold, "seguisb", True)
text(2060, 108, "11 находок   ·   2 000 проверенных семян", 28, soft, right=True)
heading(164, "01", "Пучки и кварцевая корка", "Под каждым образцом — фрагмент того же кадра")
for i, (sd, title, cx, cy) in enumerate([
    (1, "Tufts   /   зелёные иглы", 510, 801),
    (32, "Tufts   /   тёмные пуховки", 609, 976),
    (94, "Crystal crust   /   кварц вдоль жилы", 770, 868),
]):
    x = 48+678*i
    im = photo(sd, x, 248, 660, 580)
    sheet.paste(im.crop((cx-330, cy-125, cx+330, cy+125)), (x, 834))
    text(x+4, 1126, title, 31, mint, "seguisb")

heading(1188, "02", "Обычные формы", "Форма не даёт плашки и не повышает цену")
for i, (sd, title) in enumerate([(6, "Ступенчатые октаэдры"), (73, "Проволока"), (28, "Перо"), (588, "Октаэдры")]):
    x = 48+508*i
    photo(sd, x, 1272, 492, 458)
    text(x+4, 1770, title, 32, gold, "seguisb")
    text(x+4, 1813, "  ·  ".join(genes(sd)) or "Без генов", 27, soft)

heading(1872, "03", "Четыре гена вместе", "Под каждым камнем перечислены все его плашки")
for i, sd in enumerate([795, 813, 894, 1864]):
    x = 48+508*i
    photo(sd, x, 1956, 492, 458)
    names = genes(sd)
    assert len(names) == 4
    text(x+4, 2453, "  ·  ".join(names[:2]), 27, cream, "seguisb")
    text(x+4, 2494, "  ·  ".join(names[2:]), 27, soft)

heading(2554, "04", "Плашки до и после", "Electrum остаётся собственным геном золота")
for x, header, line in [(50, "БЫЛО   /   16", "Убрали Hoppers"),
                        (1052, "СТАЛО   /   17", "Добавили Tufts и Crystal crust")]:
    text(x, 2660, header, 25, gold, "seguisb")
    text(x, 2707, line, 33, cream, "seguisb")
same = list(labels.values())[:15]
text(50, 2770, "Сохранили 15 плашек     /     " + "   ·   ".join(same[:8]), 29, soft)
text(50, 2814, "   ·   ".join(same[8:]), 29, soft)
text(50, 2883, "В непрозрачном золоте Dendrite и Iris veil отключены. Цвета остаются в данных для зелёной ленты.", 28, mint)
sheet.save(here / "rollout3_gold.png")
