# py art/gem_genes/sheet.py <folder> <out.png> name:label ... — the gem on its phone card: rough / now / with its genes
import sys
from PIL import Image,ImageDraw,ImageFont
f,out,*js=sys.argv[1:]; F=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',26)
W,H=400,400; C=2 if len(js)>5 else 1; R=-(-len(js)//C)
o=Image.new('RGB',((W*3+20)*C,(H+36)*R),(6,8,12)); d=ImageDraw.Draw(o)
for i,j in enumerate(js):
    n,l=j.split(':',1); x0=(i%C)*(W*3+20); y=(i//C)*(H+36)
    d.text((x0+10,y+4),l,font=F,fill=(255,215,130))
    for c in range(3):
        im=Image.open(f'{f}/{n}_card_{c}.png').convert('RGB'); o.paste(im.crop((93,330,493,770)).resize((W,440)).crop((0,20,W,20+H)),(x0+W*c,y+36))
o.save(out)
