"""Arrange unmodified 390 x 844 Reveal captures, with a coverage check.

Run from the worktree root with the capture directories as arguments.
A later directory takes precedence when comparing two rounds of renders.
"""
import argparse
import csv
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
HERO = ("18", "7", "223", "1947", "92", "38")
# If a sequence was recorded, choose the moment where the moving
# oxidation line or warm front passes the callout on the actual card.
PHASES = {"92": 1, "+1": 4, "+62": 7, "+27": 4, "+1033": 4, "+1858": 8, "+92": 2}
ROWS = [
    ("Дендриты, проволока и листы", [
        ("+18", "Дендрит с купритом"), ("+45", "Дендрит с кварцем"),
        ("21", "Проволочная медь"), ("+67", "Медные нити"),
        ("+16", "Ажурный лист"), ("+20", "Складчатый лист"),
    ]),
    ("Октаэдры, двойники и каркасы", [
        ("23", "Грани с уступами"), ("41", "Сросток кристаллов"),
        ("+37", "Шпинелевый двойник"), ("+56", "Сплошная плёнка"),
        ("+1", "Полый кристалл"), ("+92", "Сквозной каркас"),
    ]),
    ("Ледниковая медь и парные спилы", [
        ("+6", "Бирюзовая патина"), ("+30", "Винно-красная корка"),
        ("+38", "Малахитовый зал"), ("+79", "Шлифованное окно"),
        ("+49", "Спил с кальцитом"), ("+91", "Спил с купритом"),
    ]),
    ("Петля Хозяйки и медь в движении", [
        ("89", "Петля с купритом"), ("+46", "Кромка ленты"),
        ("+62", "Прилив на ленте"), ("+57", "Прилив на гранях"),
        ("+27", "Жар в ветвях"), ("+1248", "Мираж на спиле"),
    ]),
    ("Находки с пятью признаками", [
        ("+1033", "Дендрит"), ("+1276", "Мираж и куприт"),
        ("+1708", "Спил и серебро"), ("+1858", "Проволока"),
        ("+1947", "Лента Мёбиуса"), ("+1995", "Двойник"),
    ]),
    ("Сохранность одного камня и две находки с жизнью", [
        ("58_100", "Pristine  ·  100"), ("58_78", "Fine  ·  78"),
        ("58_59", "Chipped  ·  59"), ("58_25", "Damaged  ·  25"),
        ("life21", "Жизнь на породе"), ("life89", "Жизнь на породе"),
    ]),
]

INK = "#0e151d"
GOLD = "#e9c388"
CREAM = "#f4e3c3"
SILVER = "#bac6d3"
RULE = "#534535"
CW, CH = 390, 844
PAD, GAP = 36, 16
WIDTH = PAD * 2 + CW * 6 + GAP * 5


def font(name, size):
    return ImageFont.truetype(name + ".ttf", size)


def seed(key):
    return int(key.lstrip("+").removeprefix("life").split("_")[0])


def audit():
    with (HERE / "nativecu_seeds.csv").open(encoding="utf-8-sig", newline="") as stream:
        data = {int(row["seed"]): row for row in csv.DictReader(stream)}
    assert len(data) == 2000
    genes = {g for row in data.values() for g in row["genes"].split()}
    forms = {row["form"] for row in data.values()}
    hero = [data[seed(key)] for key in HERO]
    assert len({row["form"] for row in hero}) == len(HERO) == 6
    assert genes == {g for row in hero for g in row["genes"].split()}
    assert len(ROWS) == 6 and all(len(row) == 6 for _, row in ROWS)
    keys = [key for _, row in ROWS for key, _ in row]
    sample = {seed(key) for key in keys if "life" not in key}
    assert len({seed(key) for key in keys if "life" in key}) == 2
    assert len({seed(key) for key, _ in ROWS[-1][1][:4]}) == 1
    assert all(len(data[seed(key)]["genes"].split()) == 5 for key, _ in ROWS[4][1])
    for label in sorted(genes | forms):
        ids = sorted(i for i in sample if label == data[i]["form"] or label in data[i]["genes"].split())
        print(label, *ids)
        assert len(ids) >= 2, label
    return len(genes), len(forms)


def card(paths, key):
    source = paths.get(f"{key}@{PHASES.get(key, 0)}", paths[key])
    with Image.open(source) as raw:
        assert raw.size == (CW, CH), key
        return raw.convert("RGB")


def assemble(paths, out):
    genes, forms = audit()
    gallery = Image.new("RGB", (6 * CW, CH))
    for ix, key in enumerate(HERO):
        gallery.paste(card(paths, key), (ix * CW, 0))

    row_h = 111 + CH
    top = 132
    album = Image.new("RGB", (WIDTH, top + row_h * len(ROWS) + 32), INK)
    draw = ImageDraw.Draw(album)
    main = font("georgiab", 48)
    count_f = font("seguisb", 25)
    title_f = font("georgiab", 30)
    text_f = font("seguisb", 21)
    draw.text((PAD, 51), "Самородная медь", font=main, fill=CREAM, anchor="lm")
    draw.text((PAD, 102), "МЕДНАЯ ГОРА    /    NATIVE COPPER", font=count_f, fill=GOLD, anchor="lm")
    draw.text((WIDTH - PAD, 48), "36 карточек", font=title_f, fill=CREAM, anchor="rm")
    draw.text((WIDTH - PAD, 100), f"{forms} форм   ·   {genes} признаков со спутниками",
              font=count_f, fill=SILVER, anchor="rm")
    for j, (title, items) in enumerate(ROWS):
        y = top + row_h * j
        draw.line((PAD, y + 9, WIDTH - PAD, y + 9), fill=RULE, width=2)
        draw.text((PAD, y + 45), f"{j+1:02d}", font=count_f, fill=GOLD, anchor="lm")
        draw.text((PAD + 61, y + 44), title, font=title_f, fill=CREAM, anchor="lm")
        for i, (key, caption) in enumerate(items):
            x = PAD + i * (CW + GAP)
            number = f"№ {seed(key)}"
            draw.text((x, y + 85), number, font=text_f, fill=GOLD, anchor="lm")
            offset = 19 + int(draw.textlength(number, font=text_f))
            assert offset + draw.textlength(caption, font=text_f) < CW
            draw.text((x + offset, y + 85), caption, font=text_f, fill=SILVER, anchor="lm")
            album.paste(card(paths, key), (x, y + 108))
    out.mkdir(exist_ok=True, parents=True)
    gallery.save(out / "final_nativecu.png")
    album.save(out / "genes_nativecu.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folders", type=Path, nargs="+")
    parser.add_argument("--out", type=Path, default=HERE)
    args = parser.parse_args()
    assemble({p.stem: p for folder in args.folders for p in folder.glob("*.png")}, args.out)
