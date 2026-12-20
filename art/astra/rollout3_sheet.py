"""Use rollout3_view.gd with .rollout3 as destination.
1600 px: 49,1046,25,1,12,18,1032,1548,1015,L12,19,13
1080 px: 1124,1567
"""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
src = here / ".rollout3"
with (here / "rollout3_amethyst2.csv").open(encoding="utf-8") as data:
    rows = {int(r["seed"]): r for r in csv.DictReader(data)}

labels = dict(inkspots="Dendrite", iris_veil="Iris veil", tufts="Tufts", crescent="Crescent",
              ametrine="Ametrine", phantom="Phantom", scepter="Scepter", zoned="Zoned",
              sprout="Living druse", bubbles="Bubbles", coral="Coral", anomaly="Anomaly",
              limonite="Limonite stains", druzy="Druzy coat", silver="Silver", irid="Rainbow film",
              moon_tide="Moon tide", rose_suns="Rose suns", gilt_mica="Gilt mica", rutile="Rutile",
              atypical="Atypical habit", fire_plume="Fire plume", enhydro="Enhydro", floater="Floater")
with (here / "rollout_amethyst2.csv").open(encoding="utf-8") as data:
    old = {key for row in csv.DictReader(data) for key in row["genes"].split()}
new = {key for row in rows.values() for key in row["genes"].split()}
assert new == labels.keys() and old-new == {"cathedral"}
assert new-old == {"inkspots", "iris_veil", "tufts", "crescent"}

page = Image.new("RGB", (1920, 3720), "#110f1b")
pen = ImageDraw.Draw(page)
white, mauve, gold, dim = "#f5f0ff", "#ceb6fd", "#f0c687", "#bcb2d1"
xs = [48, 508, 968, 1428]
size = 444


def text(x, y, string, px=26, color=white, bold=False, align="lm", limit=1824):
    font = ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", px)
    assert pen.textlength(string, font=font) < limit, string
    pen.text((x, y), string, font=font, anchor=align, fill=color)


def section(y, number, title, note):
    pen.line((48, y, 1872, y), "#56476b", 2)
    text(48, y+45, f"0{number}", 26, gold, True)
    text(126, y+43, title, 39, white, True)
    text(1872, y+46, note, 25, dim, align="rm")


def panel(i, y, sd, cx=.5, cy=.5, fraction=1.):
    with Image.open(src / f"{sd}.png") as img:
        width = img.width
        left, top = (cx-fraction/2)*width, (cy-fraction/2)*width
        span = width*fraction
        assert width == img.height and left>=0 and top>=0 and max(left, top)+span<=width
        view = img.convert("RGB").resize((size, size), Image.Resampling.LANCZOS,
                                         box=(left, top, left+span, top+span))
        page.paste(view, (xs[i], y))


text(48, 69, "Аметист", 68, white, True)
text(1872, 73, "ASTRA    /    ТРЕТЬЯ ВОЛНА И ПРАВИЛО ФОРМ", 28, mauve, True, "rm")
details = [
    ("inkspots", "Серебряные и золотые ветви внутри призмы",
     [(49,"Серебро",.54,.395,.33), (1046,"Золото",.526,.397,.304)]),
    ("iris_veil", "Радужное облако на внутренней трещине",
     [(25,"Раздвоенная призма",.43,.41,.30), (1,"Жеода",.429,.543,.205)]),
    ("tufts", "Основание каждого волокна заглублено в породу",
     [(12,"Белые пуховки",.662,.664,.36), (18,"Золотистые веера",.46,.65,.31)]),
]
for j, (key, note, examples) in enumerate(details):
    y = 138+610*j
    section(y, j+1, labels[key], note)
    for k, (sd, title, x, z, span) in enumerate(examples):
        i = k*2
        assert key in rows[sd]["genes"].split()
        panel(i, y+88, sd)
        panel(i+1, y+88, sd, x, z, span)
        text(xs[i], y+564, f"№ {sd}    {title}", 26, mauve, True)
        text(xs[i+1], y+564, "Фрагмент", 23, dim)

y = 1968
section(y, 4, "Форма и значок", "Серп получает свой значок. Ступенчатый рост остаётся обычной формой.")
for i, sd in enumerate([1032, 1548, 1015, "L12"]):
    row = rows[int(str(sd).lstrip("L"))]
    assert "crescent" in row["genes"] if i<2 else row["cathedral"]=="true"
    panel(i, y+88, sd)
    title = "Crescent" if i<2 else "Cathedral"
    text(xs[i], y+567, f'№ {row["seed"]}    {title}', 28, mauve, True)
    text(xs[i], y+608, ["Серп с аметрином","Серп с радужной вуалью",
                        "Ступени на призме","Ступени на мосту, с растениями"][i],24,dim,limit=size)

y = 2623
section(y, 5, "Сочетания", "Под каждой находкой перечислены все её значки")
for i, sd in enumerate([13, 19, 1124, 1567]):
    row = rows[sd]
    genes = row["genes"].split()
    assert 4 <= len(genes) <= 5
    panel(i, y+88, sd)
    text(xs[i], y+565, f"№ {sd}", 28, mauve, True)
    text(xs[i]+160, y+565, "5 генов" if len(genes)==5 else "4 гена", 23, gold)
    names = [labels[g] if g!="irid" else f'Rainbow film {float(row["irid_area"]):.0%}' for g in genes]
    for n in range(0,len(names),2):
        text(xs[i], y+608+18*n, "  ·  ".join(names[n:n+2]), 23, white, limit=size)

y = 3348
section(y, 6, "Список значков", f"До изменения   {len(old)}       /       После   {len(new)}")
for i, (head, line) in enumerate([
    ("Убрали", "Cathedral"),
    ("Добавили", "Crescent   ·   Dendrite   ·   Iris veil   ·   Tufts"),
    ("Сохранили", "Ametrine   ·   Anomaly   ·   Atypical habit   ·   Bubbles   ·   Coral   ·   Druzy coat   ·   Enhydro   ·   Fire plume"),
    ("", "Floater   ·   Gilt mica   ·   Limonite stains   ·   Living druse   ·   Moon tide   ·   Phantom   ·   Rainbow film"),
    ("", "Rose suns   ·   Rutile   ·   Scepter   ·   Silver   ·   Zoned"),
]):
    text(48, y+116+48*i, head, 26, gold, True)
    text(312, y+116+48*i, line, 26, white, limit=1560)
page.save(here / "rollout3_amethyst2.png")
