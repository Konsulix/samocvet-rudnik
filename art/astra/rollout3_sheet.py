"""Use the two census CSVs and 1024 px SpecView renders from rollout3_view.gd."""
import csv
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
shots = here / "work" / "rollout3"
species = ("fluorite", "garnet")
seeds = ((110, 289, 102, 64), (6, 8, 23, 45), (12, 100, 32, 100),
         (2, 26, 69, 19), (620, 304, 1088, 105), (44, 68, 1413, 1090))
names = {"hopper":"Matryoshka", "bands":"Lagoon bands", "inkspots":"Dendrite",
         "atypical":"Atypical habit", "irid":"Rainbow film", "iris_veil":"Iris veil",
         "moon_gate":"Moon gate"}
features = (["inkspots"]*4, ["iris_veil"]*4, ["tufts"]*4,
            ["hopper","moon_gate","horsetail","atypical"])
counts = {}
for sp in species:
    with (here / f"rollout3_{sp}.csv").open(encoding="utf-8") as f:
        counts[sp] = {int(row["seed"]): row["genes"].split() for row in csv.DictReader(f)}
    assert len(counts[sp]) == 2000

side, gap, margin = 536, 16, 62
width = 2*margin+4*side+5*gap
paper, muted, line = "#f3eee6", "#b2becd", "#394656"
accents = ("#7ce4d9","#ffad86")
img = Image.new("RGB",(width,4800),"#0d141e")
draw = ImageDraw.Draw(img)

def label(x, y, text, size, fill=paper, face="segoeui", anchor="lt", limit=None):
    font = ImageFont.truetype(f"C:/Windows/Fonts/{face}.ttf",size)
    if limit:
        assert draw.textlength(text,font=font) <= limit, text
    draw.text((x,y),text,fill=fill,font=font,anchor=anchor)

def column(i):
    return margin+i*(side+gap)+(2*gap if i>=2 else 0)

label(margin,48,"Третья волна и правило форм",74,face="georgia")
label(width-margin,82,"GEMCORE    /    ASTRA     03",31,muted,"consola","rt")
for group, title in enumerate(("ФЛЮОРИТ","ГРАНАТ")):
    x = column(group*2)
    label(x,167,title,36,accents[group],"segoeuib")
    draw.line((x,223,x+2*side+gap,223),accents[group],3)

def detail(src, i, x, y):
    # Zoom the same exposure, including the contact with the shelf.
    u,v = [(500,592),(690,699),(774,494),(539,591)][i]
    crop = src.crop((u-69,v-69,u+69,v+69)).resize((156,156),Image.Resampling.LANCZOS)
    mask = Image.new("L",crop.size)
    ImageDraw.Draw(mask).ellipse((0,0,155,155),255)
    px,py = x+side-171,y+12
    draw.ellipse((px-2,py-2,px+157,py+157),fill=accents[i//2])
    img.paste(crop,(px,py),mask)

y = 244
for row, ids in enumerate(seeds):
    for i, sd in enumerate(ids):
        x, col = column(i), accents[i//2]
        sp = species[i//2]
        genes = counts[sp][sd]
        src = Image.open(shots/f"{sp}_{sd}.png").convert("RGB")
        # A little spare room above the tufts for their magnified details.
        if row==2:
            tile = Image.new("RGB",(side,side))
            tile.paste(src.resize((460,460),Image.Resampling.LANCZOS),(38,76))
            img.paste(tile,(x,y))
            detail(src,i,x,y)
        else:
            img.paste(src.resize((side,side),Image.Resampling.LANCZOS),(x,y))
        label(x+17,y+15,f"№ {sd}",26,muted,"consola")
        if row<4:
            k = features[row][i]
            assert k in genes
            title = names.get(k,k.capitalize())
            n = sum(k in keys for keys in counts[sp].values())
            percent = f"{n/20:.2f} %".replace(".",",")
            label(x,y+side+12,title,31,paper,"segoeuib")
            label(x+side,y+side+16,percent,26,col,"consola","rt")
        else:
            assert len(genes)==row
            for j, keys in enumerate((genes[:2],genes[2:])):
                text = "  ·  ".join(names.get(k,k.capitalize()) for k in keys)
                label(x,y+side+11+33*j,text,25,col if not j else paper,limit=side)
    y+=side+(80 if row<4 else 104)
    if row==3:
        label(margin,y+18,"Сочетания генов",45,face="georgia")
        label(width-margin,y+32,"Четыре значка в первом ряду, пять во втором",27,muted,anchor="rt")
        y+=94

draw.line((margin,y,width-margin,y),line,3)
label(margin,y+34,"Как изменились значки",47,face="georgia")
label(width-margin,y+47,"Доли рассчитаны по 2 000 находок каждого вида",27,muted,anchor="rt")
y+=115
changes = (
    (("Twins, Octahedra, Cascade","только композиция"),
     ("Honey, Wild rose","только лента"),
     ("Tidal core, Afterglow","Phantom"),
     ("Hopper","Matryoshka"),
     ("Moon gate в atypical","отдельный Moon gate"),
     ("Новые пучки на породе","Tufts"),
     ("Разветвлённый изгиб кубов","Atypical habit"),
     ("Сохранены","Lagoon bands, Dendrite, Iris veil")),
    (("24 faces, Crown","только форма"),
     ("Hessonite, Spessartine, Demantoid","только лента"),
     ("Высокая Crown в atypical","без значка"),
     ("Новые значки","Iris veil, Tufts"),
     ("Лучи вокруг пояска граната","Atypical habit"),
     ("Сохранены","Horsetail, Dendrite"),
     ("Внутренние включения","пропускание от 18 %"),
     ("Предельный износ","43 %")))
for i, rows in enumerate(changes):
    x = column(2*i)
    label(x,y,("ФЛЮОРИТ","ГРАНАТ")[i]+"    /    ДО",26,accents[i],"segoeuib")
    label(x+side,y,"ПОСЛЕ",26,accents[i],"segoeuib")
    for j,(left,right) in enumerate(rows):
        top = y+51+j*55
        draw.line((x,top-12,x+2*side+gap,top-12),line)
        label(x,top,left,27,muted,limit=side-18)
        label(x+side,top,right,27,limit=side)
img.crop((0,0,width,y+510)).save(here/"rollout3_fluorite_garnet.png")
