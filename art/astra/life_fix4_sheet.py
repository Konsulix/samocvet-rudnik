"""Assemble unmodified card renders and four detail crops.
life_rim.gd arguments after -- (directory = art/astra/life_tmp):
  directory final 8,4,10,33,22,29,31,35 turn
  directory ref 4,10,33,22,31,35 turn game
  directory form40 8,29 turn game form 40
  directory detail 4,8,33,10 turn px 1280
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).parent
src = out / "life_tmp"
rows = [
    (8, "Горные фиалки и мухоморы"),
    (4, "Ромашки и опята"),
    (10, "Тигровые лилии и болеты"),
    (33, "Горечавки и лисички"),
    (22, "Азалии и вёшенки"),
    (29, "Золотистые хризантемы и сморчки"),
    (31, "Ирисы и пантерные мухоморы"),
    (35, "Дикие розы и светящиеся мицены"),
]
paper = Image.new("RGB", (2192, 5192), "#101922")
ink = ImageDraw.Draw(paper)
white, mint, sand, slate = "#eff6fc", "#8ce8ce", "#ffcb91", "#b4c6d5"
xs = [36, 564, 1116, 1644]


def text(x, y, s, size, color=white, bold=False, anchor="lm"):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)
    ink.text((x, y), s, font=font, fill=color, anchor=anchor)


text(36, 60, "Жизнь на камне", 58, bold=True)
text(2156, 60, "ГОРНЫЙ ХРУСТАЛЬ     /     ПРАВКА  04", 28, mint, True, "rm")
text(36, 129, "Astra крупным планом", 30, mint, True)
text(2156, 129, "Корни на породе, листья свободно свешиваются за край", 26, slate, False, "rm")
for x, (key, cx, cy, width, title) in zip(xs, [
    ("4", 136, 337, 252, "04     Папоротник у кромки"),
    ("8_back", 306, 260, 337, "08     Поляна фиалок"),
    ("10_back", 186, 339, 288, "10     Болеты над папоротником"),
    ("33", 166, 269, 238, "33     Горечавки на уступе"),
]):
    card = Image.open(src / f"detail_{key}.png")
    factor = card.width / 512
    crop = card.crop(tuple(round(a * factor) for a in
                           (cx-width/2, cy-width/4, cx+width/2, cy+width/4)))
    paper.paste(crop.resize((512, 256), Image.Resampling.LANCZOS), (x, 165))
    text(x, 451, title, 26, white, True)

for i, (seed, name) in enumerate(rows):
    y = 486 + 584*i
    ink.line((36, y, 2156, y), fill="#314453", width=2)
    text(36, y+34, f"№ {seed:02}", 28, mint, True)
    text(141, y+34, name, 27, white, True)
    for x, label, col in [(1076, "Astra", mint), (2156, "Игровой кварц", sand)]:
        text(x, y+34, label, 26, col, True, "rm")
    ref = "form40" if seed in (8, 29) else "ref"
    for j, x in enumerate(xs):
        side = "_back" if j%2 else ""
        tile = Image.open(src / f"{'final' if j<2 else ref}_{seed}{side}.png")
        assert tile.size == (512, 512)
        paper.paste(tile, (x, y+64))
        text(x+17, y+92, "180°" if side else "0°", 23, mint if j<2 else sand, True)
paper.save(out / "life_fix4_quartz.png")
