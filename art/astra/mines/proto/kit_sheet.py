# the constellation kit: one mine's five parts and its four states  (py kit_sheet.py <out.png>)
import sys,re,json,math
sys.path.insert(0,'art/astra/mines/proto')
from etch import etch
from PIL import Image,ImageDraw,ImageFont,ImageFilter
t=open('art/astra/mines/proto/page.html',encoding='utf8').read(); W=440
def data(n): m=re.search(r"\{n:'"+n+r"'.*?st:(\[\[.*?\]\]),ln:(\[\[.*?\]\])\}",t); return json.loads(m[1]),json.loads(m[2])
F=lambda s,b=1:ImageFont.truetype('C:/Windows/Fonts/segoeui'+('b' if b else '')+'.ttf',s)
rows=[('Old Adit','poloz'),('Copper Mountain','mistress'),('Whalebone Cove','kraken'),('Whispering Seam','shubin')]; heads=['Медальон из игры','Не побеждён','1 победа','2 победы','3 победы']
im=Image.new('RGB',(5*W+20,90+len(rows)*(W+60)),(9,24,66)); d=ImageDraw.Draw(im)
rb,so=[Image.open(f'godot/assets/atlas/board/{n}.png').convert('RGBA').resize((38,38),Image.LANCZOS) for n in ('ruby_1','socket')]
for c,h in enumerate(heads): d.text((c*W+W/2+10,44),h,font=F(32),fill=(240,214,160),anchor='mm')
for r,(n,e) in enumerate(rows):
    st,ln=data(n); y=80+r*(W+60); em=Image.open(f'godot/assets/atlas/emblem_{e}.png').convert('RGBA').resize((300,300),Image.LANCZOS); im.paste(em,(80,y+60),em)
    for s in range(4):
        x=10+(s+1)*W
        if s:
            g=etch(e,W-20,3 if s==3 else 2)
            if s==1: g.putalpha(g.split()[3].point(lambda v:int(v*.3)))
            im.paste(g,(x+10,y+10),g)
        P=[(x+10+a/429*(W-20),y+10+b/429*(W-20)) for a,b in st]; d=ImageDraw.Draw(im)
        for l in ln:
            L=(len(l)-1)*(1 if s else .55)
            for a,b in zip(l,l[1:]):
                if L<=0: break
                q=min(1,L); L-=1; A,B=P[a],P[b]; d.line((*A,A[0]+(B[0]-A[0])*q,A[1]+(B[1]-A[1])*q),fill=(236,196,120) if s<2 else (190,165,115),width=3 if s<2 else 2)
        for k,(a,b) in enumerate(P):
            z=11+((k*37)%10)*.7; d.polygon([(a+math.sin(q*math.pi/4)*(z*.2 if q%2 else z),b-math.cos(q*math.pi/4)*(z*.2 if q%2 else z)) for q in range(8)],fill=(255,243,210))
        for k in range(3): o=rb if k<s else so; im.paste(o,(int(x+W/2+(k-1)*42-19),y+W+4),o)
im.save(sys.argv[1]); print(im.size)
