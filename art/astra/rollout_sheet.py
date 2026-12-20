"""Run rollout_shots.py with the keys in ROWS, then compose this contact sheet."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROWS = [
    [("Энгидро", [106, 1325]), ("Аномалия", [883, 34]), ("Сквозной мост", [499, 731])],
    [("Фантом", [94, 83, 71]), ("Радужная плёнка", [98, 133, 660])],
    [("Зональность", [365, 214]), ("Свободный рост", [13, 39]), ("Живая друза", [118, 633])],
    [("Коралл", [241, 391]), ("Пузырьки", [38, 668]), ("Без метки", [5, 27])],
    [("4–5 генов", [281, 50, 35, 309]), ("Жизнь на камне", ["life8", "life10"])],
]
def font(name, size):
    return ImageFont.truetype("C:/Windows/Fonts/"+name+".ttf", size)

def sheet():
    w, h, gap, inset = 360, 626, 16, 42
    stride = w+gap
    step = h+96
    width = 2*inset+6*stride-gap
    page = Image.new("RGB",(width,168+step*len(ROWS)+inset),"#0d1016")
    draw = ImageDraw.Draw(page)
    cream, gold, ash = "#f7e9cf", "#e7b572", "#b2bece"
    draw.text((inset,22),"Дымчатый кварц",font=font("segoeuib",64),fill=cream)
    draw.text((inset,112),"Общие модули   /   Игровые карточки",font=font("segoeui",27),fill=ash)
    draw.text((width-inset,59),"ASTRA    /    SMOKY QUARTZ",anchor="ra",font=font("consolab",28),fill=gold)
    draw.text((width-inset,110),"20 декабря 2026",anchor="ra",font=font("segoeui",25),fill=ash)
    for index,row in enumerate(ROWS):
        x, y = inset,168+index*step
        for label, keys in row:
            end = x+len(keys)*stride-gap
            draw.line((x+3,y+10,end-3,y+10),fill="#81603b",width=2)
            draw.text((x+4,y+19),label,font=font("segoeuib",24),fill=gold)
            for i, key in enumerate(keys):
                if i:
                    draw.line((x+3,y+35,x+211,y+35),fill="#292f3a",width=1)
                sd = str(key).removeprefix("life")
                draw.text((x+w-6,y+23),"№ "+sd,anchor="ra",font=font("consola",23),fill=ash)
                with Image.open(HERE/"_rollout"/f"{key}.png") as shot:
                    assert shot.size==(390,844)
                    # The card grows vertically when its badges wrap.
                    rim = max(range(108,158),key=lambda j: sum(shot.getpixel((u,j))[0] for u in range(52,338,4)))
                    assert rim in (118,134,153), (key,rim)
                    top = rim-4
                    page.paste(shot.crop((16,top,374,844-top)),(x+1,y+65+top-109))
                x+=stride
        assert x==width-inset+gap
    page.save(HERE/"rollout_smoky.png")
    page.thumbnail((1080,1800))
    page.save(HERE/"_rollout/preview.png")

if __name__=="__main__":
    sheet()
