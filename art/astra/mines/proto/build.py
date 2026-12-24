# builds mines_sphere.html (one file, nothing from the net):  py build.py <folder with ma_t0..7.png, bar.png, ma_n_mid.png>
import sys,io,base64,json,re
from PIL import Image,ImageDraw,ImageFilter
S=sys.argv[1]; P='art/astra/mines/proto/'; A='godot/assets/'
def uri(i,f='JPEG',**k):
    b=io.BytesIO(); i.save(b,f,**k); return f'data:image/{f.lower()};base64,'+base64.b64encode(b.getvalue()).decode()
pics=[uri(Image.open(f'{S}/ma_t{i}.png').convert('RGB').crop((0,0,1170,2340)).resize((520,1040),Image.LANCZOS),quality=80) for i in range(8)]
em=[uri(Image.open(A+f'atlas/emblem_{n}.png').convert('RGBA').resize((150,150),Image.LANCZOS),'PNG') for n in 'poloz mistress empty brontes empty empty empty empty'.split()]
def fig(n,c):   # the beast alone, as light: the emblem's middle, its edge melting away, in the constellation's colour
    if not n: return None
    import numpy as np
    e=Image.open(A+f'atlas/emblem_{n}.png').convert('RGB'); w=e.width; e=e.crop((int(w*.14),int(w*.13),int(w*.86),int(w*.85))).resize((300,300),Image.LANCZOS)
    g=np.asarray(e.convert('L')).astype(float)/255; yy,xx=np.mgrid[0:300,0:300]; r=np.hypot(xx-150,yy-150)/150
    a=np.clip((g-.16)*1.9,0,1)*np.clip((1-r)/.42,0,1)**1.2; o=np.dstack([np.full((300,300),v) for v in c]+[a*255]).astype('uint8'); return uri(Image.fromarray(o,'RGBA'),'PNG')
figs=[fig('poloz',(255,205,130)),fig('mistress',(120,240,180)),None,fig('brontes',(255,150,90)),None,None,None,None]
sm=lambda n:uri(Image.open(A+f'atlas/board/{n}.png').convert('RGBA').resize((56,56),Image.LANCZOS),'PNG')
bar=Image.open(S+'/bar.png'); m=Image.new('L',bar.size); k=ImageDraw.Draw(m)
k.rectangle((40,34,248,240),fill=255);k.ellipse((192,184,290,268),fill=255)
for a in ((276,36,512,130),(520,36,764,130),(774,36,1016,130)): k.rounded_rectangle(a,45,fill=255)
k.polygon([(1055,32),(1106,32),(1134,60),(1134,108),(1106,136),(1055,136),(1027,108),(1027,60)],fill=255)
from PIL import ImageChops
bar.putalpha(ImageChops.darker(bar.split()[3],m)); bar=bar.resize((780,180),Image.LANCZOS)
nav=Image.open(S+'/ma_n_mid.png').convert('RGB').crop((0,2338,1170,2532)).resize((780,129),Image.LANCZOS)
src=open(S+'/mock.py',encoding='utf8').read(); i=src.index('land=[['); land=eval(src[i+5:src.index('cx,cy,r=W/2,1190',i)].strip().rstrip(';'))
land+=[[(-165,65),(-155,71),(-125,70),(-95,72),(-80,68),(-65,60),(-56,52),(-66,45),(-75,38),(-81,26),(-90,30),(-97,26),(-97,18),(-88,20),(-84,10),(-95,15),(-106,22),(-114,31),(-124,41),(-125,49),(-138,59),(-155,58)],[(-78,8),(-60,9),(-50,0),(-35,-7),(-40,-22),(-58,-38),(-68,-54),(-74,-45),(-70,-18),(-81,-5)],[(115,-22),(130,-12),(142,-11),(153,-27),(147,-38),(131,-32),(116,-34)],[(-55,60),(-22,70),(-20,82),(-60,82),(-72,77)],[(68,24),(73,8),(77,8),(80,15),(89,22),(80,28)]]
W,H=1024,512; mk=Image.new('L',(W,H)); d=ImageDraw.Draw(mk)
for p in land: d.polygon([((a+180)/360*W,(90-b)/180*H) for a,b in p],fill=255)
d.rectangle((0,H*.9,W,H),fill=255); mk=mk.filter(ImageFilter.GaussianBlur(5)).convert('RGB')
st=Image.open(A+'ui/kit/stone_big.png').convert('RGB').resize((256,256),Image.LANCZOS)
fp=A+'fonts/NunitoSans.ttf'
try:
    from fontTools import subset
    o=subset.Options(); o.flavor=None; f=subset.load_font(fp,o); s=subset.Subsetter(o); s.populate(unicodes=list(range(32,127))+[0xF8,0xB7]+list(range(0x410,0x450))+[0x401,0x451]); s.subset(f); b=io.BytesIO(); f.save(b); fb=b.getvalue()
except ImportError: fb=open(fp,'rb').read()
R=dict(FONT='data:font/ttf;base64,'+base64.b64encode(fb).decode(),BAR=uri(bar,'PNG'),NAV=uri(nav,quality=88),PICS=json.dumps(pics),EMS=json.dumps(em),FIGS=json.dumps(figs),RUBY=sm('ruby_1'),SOCK=sm('socket'),MASK=uri(mk,quality=85),STONE=uri(st,quality=80))
t=re.sub(r'%([A-Z]+)%',lambda q:R[q[1]] if q[1] in R else q[0],open(P+'page.html',encoding='utf8').read())
open(P+'mines_sphere.html','w',encoding='utf8').write(t); print(len(t)//1024,'KB')
