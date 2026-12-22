"""Assemble original 390x844 Reveal captures at native resolution.

Run emerald_census.gd to create census.csv in the capture directory.
Pass the two lines from --jobs to emerald_cards.gd in separate test saves.
Put the PNGs there too (or in numbered g1, g2, ... subdirectories).
    python emerald_sheet.py captures [destination]
"""
from collections import Counter
import csv
from pathlib import Path
import re
import sys

from PIL import Image, ImageDraw, ImageFont

FINAL = (110, 7, 16, 41, 258, 106)
PAIRS = [
    ("emerald_taiga", "Taiga green", 23, 108),
    ("emerald_fir", "Blue fir", 5, 119),
    ("emerald_meadow", "Chrome meadow", 18, 43),
    ("emerald_velvet", "Velvet chrome", 109, 168),
    ("emerald_trapiche", "Trapiche wheel", 4, 57),
    ("emerald_braid", "Copper braid", 16, 142),
    ("emerald_tide", "Stone tide", 51, 258),
    ("emerald_dawn", "Captive dawn", 41, 44),
    ("emerald_scroll", "Beryl scroll", 7, 63),
    ("atypical", "Atypical habit", 1, 87),
    ("twin", "Twin", 9, 60),
    ("scepter", "Scepter", 13, 600),
    ("floater", "Floater", 17, 79),
    ("phantom", "Phantom", 26, 111),
    ("inkspots", "Dendrite", 28, 69),
    ("rutile", "Rutile", 95, 98),
    ("iris_veil", "Iris veil", 25, 53),
    ("enhydro", "Enhydro", 106, 227),
    ("anomaly", "Anomaly", 8, 155),
    ("zoned", "Zoned", 32, 42),
    ("irid", "Rainbow film", 58, 77),
    ("druzy", "Druzy coat", 165, 97),
    ("limonite", "Limonite stains", 92, 233),
    ("silver", "Silver", 31, 73),
    ("sprout", "Living druse", "grow22", 274),
    ("coral", "Coral", 24, 40),
    ("bubbles", "Bubbles", 56, 210),
    ("tufts", "Tufts", 48, 250),
    ("emerald_mica", "Mica books", 10, 205),
    ("calcite", "Calcite", 101, 70),
    ("pyrite", "Pyrite", 21, 62),
    ("life", "Жизнь на породе", "life30", "life110"),
    ("mix4", "Четыре гена", 2, 46),
    ("mix5", "Пять генов", 34, 50),
    ("grades1", "Pristine  /  Fine", 110, "110_80"),
    ("grades2", "Chipped  /  Damaged", "110_60", "110_30"),
]
ROWS = [
    "Оттенки берилла",
    "В глубине изумруда",
    "Формы роста",
    "Свободный кристалл и включения",
    "Свет, жидкость и цветовые зоны",
    "Плёнки, налёты и жилы",
    "Рост на поверхности",
    "Спутники и жизнь",
    "Сочетания и сохранность",
]
NOTES = {
    "life": ("Все шесть видов включены", "Полёт и посадка"),
    "mix4": ("Окраска и три свойства", ""),
    "mix5": ("Окраска и четыре свойства", ""),
    "grades1": ("Целостность 100 и 80", "№ 110"),
    "grades2": ("Целостность 60 и 30", "№ 110"),
}
W, H = 354, 620
GUTTER, GAP, SIDE = 14, 38, 52
BLOCK = 2 * W + GUTTER
WIDTH = 2 * SIDE + 4 * BLOCK + 3 * GAP
TOP, STRIDE = 174, H + 165
HEIGHT = TOP + STRIDE * len(ROWS) + 32
INK = "#091a1d"
PAPER = "#f4e9d3"
COPPER = "#edb780"
GREEN = "#9cdec0"
MUTED = "#b5c9c4"
RULE = "#39605c"


def seed(job):
    return int(re.search(r"\d+", str(job))[0])


def census(path):
    with path.open(encoding="utf-8-sig", newline="") as src:
        genes = {int(r["seed"]): r["genes"].split() for r in csv.DictReader(src)}
    assert set(genes) == set(range(1, 2001))
    counts = Counter(k for keys in genes.values() for k in keys)
    assert set(counts) == {pair[0] for pair in PAIRS if pair[0] not in NOTES}
    for key, name, a, b in PAIRS:
        for i in [seed(a), seed(b)]:
            if key not in NOTES:
                assert a != b and key in genes[i], (key, name, i)
            elif key.startswith("mix"):
                assert len(genes[i]) == int(key[-1])
    return counts, Counter(len(keys) for keys in genes.values())


def shots(source):
    paths = {}
    groups = sorted((p for p in source.glob("g*") if p.name[1:].isdigit() and p.is_dir()),
                    key=lambda p: int(p.name[1:]))
    for folder in groups + [source]:
        paths.update((p.stem, p) for p in folder.glob("*.png"))
    return paths


def capture(paths, job):
    with Image.open(paths[str(job)]) as im:
        assert im.size == (390, 844)
        return im.convert("RGB")


def ribbon(paths, output):
    result = Image.new("RGB", (390 * len(FINAL), 844))
    for ix, job in enumerate(FINAL):
        result.paste(capture(paths, job), (390 * ix, 0))
    result.save(output / "final_emerald.png", compress_level=8)


def panel(im):
    # Reveal moves the frame up when the chips wrap. Keep the entire
    # brass lip, excluding the previous screen below a shorter card.
    line = next(y for y in range(96, 141) if im.getpixel((176, y))[0] > 155)
    top = line - 2
    return im.crop((18, top, 372, im.height - top))


def atlas(paths, counts, sizes, output):
    result = Image.new("RGB", (WIDTH, HEIGHT), INK)
    draw = ImageDraw.Draw(result)

    def label(x, y, value, font, size, color, side="l"):
        face = ImageFont.truetype(font + ".ttf", size)
        return draw.text((x, y), value, font=face, anchor=side + "m", fill=color)

    total = len({seed(job) for pair in PAIRS for job in pair[2:]})
    right = WIDTH - SIDE
    label(SIDE, 68, "Изумруд Медной горы", "georgia", 66, PAPER)
    label(SIDE + 3, 135, "Доля каждого гена в находках № 1–2000", "segoeui", 28, MUTED)
    label(right, 68, "EMERALD     /     COPPER MOUNTAIN", "segoeuib", 33, COPPER, "r")
    info = f"{len(counts)} ген     ·     {total} образцов     ·     {len(PAIRS) * 2} карточки"
    label(right, 135, info, "segoeui", 28, MUTED, "r")
    for row, title in enumerate(ROWS):
        y = TOP + row * STRIDE
        section = f"{row + 1:02}     {title.upper()}"
        label(SIDE, y + 24, section, "segoeuib", 24, GREEN)
        end = draw.textlength(section, font=ImageFont.truetype("segoeuib.ttf", 24))
        draw.line((int(SIDE + end) + 32, y + 26, right, y + 26), fill=RULE, width=2)
        for col in range(4):
            key, name, a, b = PAIRS[row * 4 + col]
            x = SIDE + col * (BLOCK + GAP)
            seeds = f"№ {seed(a)}     /     № {seed(b)}"
            if key in counts:
                note = key
                share = f"{counts[key] / 20:.2f} %".replace(".", ",")
            else:
                note, share = NOTES[key]
                if key.startswith("grades"):
                    seeds = note
                    note = "integ"
                elif key.startswith("mix"):
                    share = f"{sizes[int(key[-1])] / 20:.2f} %".replace(".", ",")
            edge = x + BLOCK - 5
            label(x + 4, y + 72, name, "georgia", 34, PAPER)
            label(edge, y + 72, share, "segoeuib", 25, COPPER, "r")
            label(x + 5, y + 113, note, "consola" if key in counts else "segoeui", 23, MUTED)
            label(edge, y + 111, seeds, "segoeui", 22, MUTED, "r")
            for k, job in enumerate([a, b]):
                frame = panel(capture(paths, job))
                assert frame.size[0] == W and frame.height <= H
                result.paste(frame, (x + k * (W + GUTTER), y + 142 + (H - frame.height) // 2))
    result.save(output / "genes_emerald.png", compress_level=8)


def main():
    if "--jobs" in sys.argv:
        for batch in [PAIRS[-2:] + PAIRS[:16], PAIRS[16:-2]]:
            print(",".join(str(tag) for pair in batch for tag in pair[2:]))
        return
    source = Path(sys.argv[1])
    output = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).parent
    output.mkdir(parents=True, exist_ok=True)
    counts, sizes = census(source / "census.csv")
    paths = shots(source)
    ribbon(paths, output)
    atlas(paths, counts, sizes, output)


if __name__ == "__main__":
    main()
