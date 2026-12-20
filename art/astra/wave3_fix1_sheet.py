"""Paired SpecView captures, without retouching. Use wave3_view.gd twice,
before (61af0c6b) and after, with -- <folder> 2048 <mode> <seeds>:
w3_tmp/old and w3_tmp/new, mode view, seeds 56,60,114,97,13,14
w3_tmp/prior and w3_tmp/new, mode life, seed 14.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).parent
src = out / "w3_tmp"
sheet = Image.new("RGB", (2000, 3860), "#101922")
ink = ImageDraw.Draw(sheet)
ice, white, muted, gold = "#86d9de", "#f0f3f6", "#b4c6d6", "#efbd75"


def text(x, y, string, size, color=white, bold=False, align="lm"):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    ink.text((x, y), string, font=font, fill=color, anchor=align)


def panel(img, x, y, width, cx, cy, span):
    w = 2048*span
    h = w*426/width
    a, b = 2048*cx-w/2, 2048*cy-h/2
    assert w >= width and min(a, b) >= 0 and max(a+w, b+h) <= 2048
    tile = img.resize((width, 426), Image.Resampling.LANCZOS, box=(a, b, a+w, b+h))
    sheet.paste(tile, (x, y))


text(50, 67, "Горный хрусталь", 59, white, True)
text(1950, 69, "ASTRA     /     ТРЕТЬЯ ВОЛНА     /     ПРАВКА 1", 25, ice, True, "rm")
text(50, 139, "Шесть форм дендрита", 36, gold, True)
text(1950, 142, "Для каждой пары сохранены семя, ракурс и масштаб", 26, muted, align="rm")

pairs = [
    (56, "Густой куст", "Марганец", .552, .393, .485),
    (60, "Перистая ветвь", "Марганец", .477, .409, .505),
    (114, "Одиночное дерево", "Чёрный", .518, .343, .425),
    (97, "Редкие веточки", "Серебро", .501, .512, .716),
    (13, "Вдоль трещины", "Золото", .498, .469, .779),
    (14, "Моховые подушки", "Серебро", .508, .266, .395),
    (14, "Азалия", "Шесть стеблей", .565, .679, .366),
]
for i, (seed, form, color, cx, cy, span) in enumerate(pairs):
    life = i == 6
    y = 185 + 505*i
    if life:
        text(50, y+33, "Цветы на породе", 36, gold, True)
        text(1950, y+34, "Минимальная высота азалии на № 14 выросла с 2,88 до 11,60 % габарита находки",
             25, muted, align="rm")
        y += 84
    ink.line((50, y, 1950, y), "#465562", 2)
    for after, x in enumerate([50, 1018]):
        text(x, y+36, "ПОСЛЕ" if after else "ДО", 24, ice if after else muted, True)
        text(x+132, y+34, form if after else f"№ {seed}", 30, white, True)
        text(x+932, y+36, color, 24, muted, align="rm")
        folder = "new" if after else ("prior" if life else "old")
        mode = "life" if life else "view"
        img = Image.open(src / folder / f"{mode}_{seed}.png").convert("RGB")
        assert img.size == (2048, 2048)
        panel(img, x, y+68, 412, .5, .5, .924)
        panel(img, x+418, y+68, 514, cx, cy, span)
sheet.save(out / "wave3_fix1_quartz.png")
