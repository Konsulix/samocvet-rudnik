"""Lay out unretouched Godot renders. Pass the folder holding original/, clear/,
after/ (the 0.2 s solar series) and the 390 x 844 clear_card.png as argv[1].
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

root = Path(sys.argv[1])
rows = [
    ("Солнце", "quartz_136", "Хрусталь", "25,1", "Пик вспышки", "и затухание ореола"),
    ("Меркурий", "smoky_52", "Дымчатый кварц", "29,9", "Светлые края", "ударных кратеров"),
    ("Венера", "calcite_802", "Кальцит", "41,9", "Облачные вихри", "идут справа налево"),
    ("Земля", "fluorite_63", "Флюорит", "19,6", "Облака обгоняют", "материки на 15 %"),
    ("Земля и Луна", "amethyst2_1136", "Аметист", "19,6", "На том же сиде", "раньше была Земля"),
    ("Марс", "garnet_1635", "Гранат", "21,7", "Тёмные равнины", "и полярная шапка"),
    ("Юпитер", "amethyst2_131", "Аметист", "12,6", "Большое красное", "пятно и пояса"),
    ("Сатурн", "quartz_605", "Хрусталь", "14,0", "Светлый шторм", "над кольцами"),
    ("Уран", "alexandrite_19", "Александрит", "17,0", "Облака движутся", "почти вертикально"),
    ("Нептун", "amethyst2_10", "Аметист", "15,3", "Тёмный вихрь", "в южном полушарии"),
]
bg, ink, muted, gold, sky = "#0A101C", "#FFF4DC", "#ABC1D4", "#FFC063", "#91DEF0"
width = 2298
top, pitch = 318, 452
end = top + pitch*len(rows)
sheet = Image.new("RGB", (width, end+1028), bg)
pen = ImageDraw.Draw(sheet)


def label(x, y, text, size=32, color=ink, face="segoeui", anchor="lt"):
    font = ImageFont.truetype(face+".ttf", size)
    pen.text((x, y), text, fill=color, font=font, anchor=anchor)


def put(folder, stone, index, left, y, size):
    with Image.open(root/folder/f"{stone}_{index}.png") as raw:
        assert raw.size == (640, 640)
        sheet.paste(raw.resize((size, size), Image.Resampling.LANCZOS), (left, y))


label(64, 54, "GEMCORE    /    OLD ADIT    /    ASTRA", 27, gold, "consolab")
label(64, 111, "Планеты внутри кристаллов", 74, ink, "segoeuib")
label(width-64, 114, "По два кадра с интервалом 2 с", 37, sky, "segoeuib", "rt")
label(width-64, 171, "Одинаковые сиды и ракурсы  ·  Камень неподвижен", 30, muted, anchor="rt")
columns = (478, 910, 1382, 1814)
for x, header, tint in [(478, "ДО", muted), (1382, "ПОСЛЕ", gold)]:
    pen.line((x, 240, x+852, 240), tint, 3)
    label(x, 258, header, 32, tint, "segoeuib")
    label(x+432, 258, "+ 2 с", 32, tint, "segoeuib")
label(64, 258, "ТЕЛО  /  МИНЕРАЛ", 28, muted, "segoeuib")
for i, (name, stone, mineral, period, first, second) in enumerate(rows):
    y = top + pitch*i
    pen.line((64, y-1, 430, y-1), "#33485D", 2)
    label(64, y+43, f"{i+1:02d}", 29, gold, "consolab")
    label(64, y+100, name, 47, ink, "segoeuib")
    label(64, y+174, mineral+"  ·  "+stone.split("_")[1], 29, muted)
    label(64, y+229, "Оборот за "+period+" с", 29, sky)
    label(64, y+316, first, 31)
    label(64, y+360, second, 31)
    for col, left in enumerate(columns):
        put("original" if col < 2 else "clear", stone, col % 2, left, y, 420)

pen.line((64, end+14, width-64, end+14), gold, 3)
with Image.open(root/"clear_card.png") as card:
    assert card.size == (390, 844)
    sheet.paste(card, (64, end+97))
for j, (title, folder, stone, frames, captions) in enumerate([
    ("Луна на орбите  /  Аметист № 1136", "clear", "amethyst2_1136",
     [0, 2, 5, 8, 11], ["0 с", "4 с  ·  перед Землёй", "10 с", "16 с  ·  за Землёй", "22 с"]),
    ("Вспышка  /  Хрусталь № 136", "after", "quartz_136",
     [7, 10, 11, 13, 17], ["1,4 с", "2,0 с  ·  вспышка", "2,2 с  ·  подъём", "2,6 с  ·  петля", "3,4 с  ·  спад"]),
]):
    y = end+57+j*472
    label(512, y, title, 36, ink, "segoeuib")
    for k, frame in enumerate(frames):
        x = 512+347*k
        put(folder, stone, frame, x, y+64, 334)
        label(x, y+410, captions[k], 26, sky)
sheet.save(Path(__file__).with_name("planets_check.png"))
