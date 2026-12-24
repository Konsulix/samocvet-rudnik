import sys, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops, ImageEnhance
import numpy as np
S=sys.argv[1]; A='godot/assets/'; W,H=1170,2532
CREAM=(243,231,205); AMBER=(230,196,126); DIM=(170,160,142)
N=['Old Adit','Copper Mountain','Whalebone Cove','Fire Horizon','Proval','Spider Hollow','Deathless Barrow','Whispering Seam']
SUB=['Berezovsky, Urals','Nizhny Tagil, Urals','Andøya, Norway','Sicily, Italy','Svalbard','Japan','The steppe','The Don']
T=[Image.open(f'{S}/ma_t{i}.png').convert('RGB') for i in range(8)]
def F(sz,w=900):
    f=ImageFont.truetype(A+'fonts/NunitoSans.ttf',sz)
    ax=f.get_variation_axes(); v=[a['default'] for a in ax]
    for i,a in enumerate(ax):
        nm=a['name']; nm=nm.decode() if isinstance(nm,bytes) else nm
        if 'eight' in nm and 'Y' not in nm: v[i]=min(w,a['maximum'])
    f.set_variation_by_axes(v); return f
def text(im,xy,s,sz,c=CREAM,w=900,anchor='lm'):
    sh=Image.new('RGBA',im.size,(0,0,0,0)); ImageDraw.Draw(sh).text((xy[0],xy[1]+4),s,font=F(sz,w),fill=(0,0,0,255),anchor=anchor,stroke_width=5,stroke_fill=(0,0,0,255))
    bb=sh.getbbox(); m=20
    bb=(max(0,bb[0]-m),max(0,bb[1]-m),min(im.width,bb[2]+m),min(im.height,bb[3]+m))
    c2=sh.crop(bb).filter(ImageFilter.GaussianBlur(6)); im.paste(c2,bb[:2],c2)
    ImageDraw.Draw(im).text(xy,s,font=F(sz,w),fill=c,anchor=anchor)
def nine(f,w,h,e):
    s=Image.open(A+'ui/kit/'+f+'.png').convert('RGBA'); o=Image.new('RGBA',(w,h)); a,b=s.size
    X=[(0,e,0,e),(e,a-e,e,w-e),(a-e,a,w-e,w)]; Y=[(0,e,0,e),(e,b-e,e,h-e),(b-e,b,h-e,h)]
    for x in X:
        for y in Y: o.paste(s.crop((x[0],y[0],x[1],y[1])).resize((max(1,x[3]-x[2]),max(1,y[3]-y[2]))),(x[2],y[2]))
    return o
def dark(im,k): return ImageEnhance.Brightness(im).enhance(k)
def fog(im,k=.42,col=(30,38,50),a=.35):
    g=ImageEnhance.Color(im).enhance(.45); g=dark(g,k+.15); return Image.blend(g,Image.new('RGB',im.size,col),a)
def shade(im,y0,y1,k0,k1):
    a=np.asarray(im).astype(float); g=np.ones(im.height); ys=np.arange(im.height); t=np.clip((ys-y0)/(y1-y0),0,1); g=k0+(k1-k0)*t*t*(3-2*t)
    return Image.fromarray((a*g[:,None,None]).astype('uint8'))
R=Image.open(S+'/ma_n_mid.png').convert('RGB')
def ui(im):
    im=shade(im,0,330,.35,1.)
    m=Image.new('L',(W,H)); d=ImageDraw.Draw(m)
    b=Image.open(S+'/bar.png').split()[3]
    keep=Image.new('L',b.size); k=ImageDraw.Draw(keep)
    k.rectangle((40,34,248,240),fill=255); k.ellipse((192,184,290,268),fill=255); k.rounded_rectangle((276,36,512,130),45,fill=255); k.rounded_rectangle((520,36,764,130),45,fill=255); k.rounded_rectangle((774,36,1016,130),45,fill=255); k.polygon([(1055,32),(1106,32),(1134,60),(1134,108),(1106,136),(1055,136),(1027,108),(1027,60)],fill=255)
    m.paste(ImageChops.darker(b,keep),(0,0))
    ny=2300; g=np.zeros((H,W),'uint8'); g[ny:]=np.clip((np.arange(H-ny)*255/28),0,255)[:,None].astype('uint8')
    im.paste(R,(0,0),m); im.paste(R,(0,0),Image.fromarray(g)); return im
def emb(n,s): return Image.open(A+f'atlas/emblem_{n}.png').convert('RGBA').resize((s,s),Image.LANCZOS)
SG=['poloz','mistress','empty','lock','lock','lock','lock','lock']
def put(im,o,x,y): im.paste(o,(int(x-o.width/2),int(y-o.height/2)),o)
def glow(im,x,y,r,c=(255,170,70),k=.6):
    o=Image.new('RGB',im.size); ImageDraw.Draw(o).ellipse((x-r,y-r,x+r,y+r),fill=tuple(int(v*k) for v in c)); o=o.resize((W//6,H//6)).filter(ImageFilter.GaussianBlur(r/12)).resize((W,H)); return ImageChops.screen(im,o)
def plate(im,x,y,w,h):
    p=nine('title',w,h,min(h//2-1,30)); im.paste(p,(int(x-w/2),int(y-h/2)),p)
# ---- A: full-screen mine
def mA(cur=2,locked=False):
    im=T[cur].copy()
    if locked: im=fog(im,.5,(26,34,46),.3)
    im=shade(im,1500,2150,1.,.16)
    text(im,(W/2,1770),N[cur],104,AMBER if not locked else CREAM,900,'mm')
    text(im,(W/2,1856),'Andøya, Norwegian coast' if cur==2 else 'Sulphur mines, Sicily',42,DIM,800,'mm')
    text(im,(W/2,1934),'Something vast sleeps under the whalers\' bones' if cur==2 else 'Under Etna a giant still keeps his forge',42,CREAM,600,'mm')
    for i in range(8):
        r=104 if i==cur else 76; e=emb(SG[i],r)
        if i!=cur: e=Image.composite(e,Image.new('RGBA',e.size),e.split()[3].point(lambda v:int(v*(.8 if i<3 else .5))))
        put(im,e,W/2+(i-3.5)*122,2040)
    if not locked:
        b=nine('btn_green',620,170,60); im.paste(b,(int(W/2-310),2118),b); text(im,(W/2,2200),'Go down · 250 m',56,CREAM,900,'mm')
    else:
        b=nine('btn_dark',860,150,50); im.paste(b,(int(W/2-430),2125),b); text(im,(W/2,2198),'Beat the Kraken to get here',50,DIM,900,'mm')
    im=ui(im)
    return im
# ---- B: one road through all mines
def mB():
    im=Image.new('RGB',(W,H)); hs=[(0,0,560,430),(1,470,620,430),(2,1010,640,360),(3,1570,620,470),(4,2110,560,380)]
    for i,y,h,sy in hs:
        c=T[i].crop((0,sy,W,sy+h+150))
        if i>2: c=fog(c,.55,(34,40,50),.28)
        m=np.full((c.height,W),255.); 
        if y: 
            rng=np.random.RandomState(i); n=np.interp(np.arange(W),np.linspace(0,W,14),rng.rand(14)*110)
            m=np.clip((np.arange(c.height)[:,None]-n[None,:])/70,0,1)*255
        im.paste(c,(0,y),Image.fromarray(m.astype('uint8')))
    d=ImageDraw.Draw(im); pts=[(330,560),(520,700),(760,930),(700,1110),(430,1290),(420,1480),(640,1660),(760,1800),(560,2010),(420,2200)]
    P=[]
    for i in range(len(pts)-1):
        p0=pts[max(0,i-1)];p1=pts[i];p2=pts[i+1];p3=pts[min(len(pts)-1,i+2)]
        for t in np.linspace(0,1,40): P.append(tuple(.5*(2*p1[k]+(p2[k]-p0[k])*t+(2*p0[k]-5*p1[k]+4*p2[k]-p3[k])*t*t+(-p0[k]+3*p1[k]-3*p2[k]+p3[k])*t**3) for k in (0,1)))
    acc=0
    for a,b in zip(P,P[1:]):
        acc+=math.dist(a,b)
        if acc>34:
            acc=0; on=b[1]<1330; d.ellipse((b[0]-9,b[1]-9,b[0]+9,b[1]+9),fill=(20,14,8)); d.ellipse((b[0]-6,b[1]-6,b[0]+6,b[1]+6),fill=(255,205,120) if on else (120,116,110))
    st=[(330,520),(760,930),(420,1400),(760,1800),(420,2200)]
    im=glow(im,420,1400,170)
    for i,(x,y) in enumerate(st):
        put(im,emb(SG[i],150 if i==2 else 120),x,y); 
        w=int(F(46).getlength(N[i]))+70; side=1 if x<W/2 else -1; px=x+side*(w/2+90)
        plate(im,px,y,w,84); text(im,(px,y-4),N[i],46,AMBER if i==2 else CREAM if i<3 else DIM,900,'mm')
    return ui(im)
# ---- C: globe
def mC():
    bg=Image.open(A+'ui/kit/stone_big.png').convert('RGB'); bg=bg.resize((W,int(bg.height*W/bg.width))); im=Image.new('RGB',(W,H))
    for y in range(0,H,bg.height): im.paste(bg,(0,y))
    im=dark(im,.6)
    land=[[(-9,37),(-9,43),(-2,44),(-1,47),(-5,48),(2,51),(5,53),(8,54),(8,57),(11,57),(11,54),(20,55),(24,59),(30,60),(23,60),(21,62),(25,65),(22,66),(17,62),(17,58),(13,55),(11,59),(5,59),(5,62),(12,66),(19,70),(28,71),(41,67),(35,64),(44,66),(46,68),(54,69),(60,69),(68,69),(69,73),(74,72),(80,73),(88,75),(104,78),(113,74),(127,73),(140,72),(160,70),(178,69),(178,63),(163,60),(156,51),(155,59),(142,59),(135,55),(140,48),(131,43),(129,36),(126,35),(125,40),(121,39),(119,37),(122,31),(116,23),(108,21),(109,12),(105,9),(100,13),(103,2),(98,9),(97,17),(90,22),(80,15),(77,8),(73,18),(67,25),(57,26),(51,28),(48,30),(56,25),(59,22),(52,16),(44,13),(35,28),(35,36),(28,37),(26,40),(41,41),(37,47),(31,46),(28,42),(23,40),(22,37),(19,42),(13,46),(18,40),(15,38),(12,42),(8,44),(3,43),(0,39),(-5,36)],
     [(-10,30),(0,36),(10,37),(20,31),(32,31),(37,21),(43,11),(51,11),(40,-3),(39,-15),(30,-30),(18,-34),(12,-15),(9,1),(8,4),(-8,4),(-17,14),(-16,22)],
     [(130,31),(131,34),(136,36),(140,40),(141,45),(145,43),(141,38),(140,35),(135,34)],[(-5,50),(1,51),(1,53),(-2,56),(-3,58),(-6,57),(-3,54),(-5,52)],
     [(12,38),(15,38),(15,37),(13,37)],[(11,79),(20,80),(26,80),(18,77),(14,77)],[(52,71),(56,71),(68,77),(60,76)]]
    cx,cy,r=W/2,1190,500; lo0,la0=math.radians(62),math.radians(46)
    def pr(lo,la):
        lo,la=math.radians(lo),math.radians(la); c=math.sin(la0)*math.sin(la)+math.cos(la0)*math.cos(la)*math.cos(lo-lo0)
        x=math.cos(la)*math.sin(lo-lo0); y=math.cos(la0)*math.sin(la)-math.sin(la0)*math.cos(la)*math.cos(lo-lo0)
        if c<0: q=math.hypot(x,y) or 1; x/=q;y/=q
        return cx+x*r,cy-y*r,c
    im=glow(im,cx,cy,560,(120,160,200),.25)
    yy,xx=np.mgrid[0:H,0:W]; nx=(xx-cx)/r; nyy=(yy-cy)/r; q=nx**2+nyy**2; z=np.sqrt(np.clip(1-q,0,1)); lit=np.clip(-.5*nx-.55*nyy+.68*z,0.05,1)
    st=np.asarray(Image.open(A+'ui/kit/stone_big.png').convert('L').resize((W,H))).astype(float)/90
    sea=np.stack([22*st+8,34*st+14,46*st+20],2); lm=Image.new('L',(W,H)); ld=ImageDraw.Draw(lm)
    for p in land:
        o=[]
        for (a,b),(c,d2) in zip(p,p[1:]+p[:1]):
            for t in np.linspace(0,1,8,endpoint=False): o.append(pr(a+(c-a)*t,b+(d2-b)*t)[:2])
        ld.polygon(o,fill=255)
    lm=lm.filter(ImageFilter.GaussianBlur(2)); e=np.asarray(ImageChops.subtract(lm,ImageChops.offset(lm,5,6))).astype(float)/255; e2=np.asarray(lm.filter(ImageFilter.FIND_EDGES)).astype(float)/255
    L=np.asarray(lm).astype(float)[:,:,None]/255; brass=np.stack([150*st+40,116*st+28,66*st+14],2)
    g=sea*(1-L)+brass*.8*L; g=g*lit[:,:,None]*1.35+np.array([255,214,140])*(e*.55+e2*.15)[:,:,None]*lit[:,:,None]
    ia=np.asarray(im).astype(float); mk=np.clip((1-np.sqrt(q))*r/2,0,1)[:,:,None]; im=Image.fromarray(np.clip(ia*(1-mk)+g*mk,0,255).astype('uint8'))
    d=ImageDraw.Draw(im)
    for w,c in ((22,(60,42,22)),(12,(176,136,78)),(3,(250,222,160))): d.ellipse((cx-r-8-w/2,cy-r-8-w/2,cx+r+8+w/2,cy+r+8+w/2),outline=c,width=w)
    loc=[(60.8,56.9),(60,58),(15.5,69),(14,37.5),(16,78.6),(132.4,35),(47,47),(38.5,48)]; at={0:(845,1075),1:(655,905),2:(330,850),3:(240,1420),4:(600,690),5:(960,1450),6:(640,1500),7:(420,1610)}
    for i,(lo,la) in enumerate(loc):
        x,y,c=pr(lo,la); ex,ey=at[i]; on=i<3
        d.line((x,y,ex,ey),fill=(255,205,120) if on else (120,112,100),width=4)
        im2=glow(im,x,y,26,(255,170,70),.9) if on else im; im=im2; d=ImageDraw.Draw(im); d.ellipse((x-9,y-9,x+9,y+9),fill=(255,225,150) if on else (130,122,110))
    for i,(ex,ey) in at.items():
        s=190 if i==2 else 150; c=T[i].crop((120,560,1050,1490)).resize((s,s),Image.LANCZOS)
        if i>2: c=fog(c)
        m=Image.new('L',(s*2,s*2)); ImageDraw.Draw(m).ellipse((8,8,s*2-8,s*2-8),fill=255); m=m.resize((s,s))
        if i==2: im=glow(im,ex,ey,130,(255,170,70),.7)
        im.paste(c,(int(ex-s/2),int(ey-s/2)),m); rg=Image.open(A+'ui/kit/ring_hollow.png').convert('RGBA').resize((s+22,s+22),Image.LANCZOS); put(im,rg,ex,ey)
    text(im,(W/2,390),'Mines',64,AMBER,900,'mm')
    p=nine('window',1090,400,90); im.paste(p,(40,1830),p)
    c=T[2].crop((60,560,1110,1380)).resize((410,320),Image.LANCZOS); im.paste(c,(84,1870)); 
    text(im,(530,1910),N[2],62,AMBER); text(im,(530,1976),'Andøya, Norwegian coast',36,DIM,700); text(im,(530,2030),'250 m deep  ·  2 of 7 stones',38,CREAM,800)
    b=nine('btn_green',540,130,50); im.paste(b,(530,2066),b); text(im,(800,2128),'Go down',52,CREAM,900,'mm')
    return ui(im)
# ---- D: one shaft
def mD():
    st=Image.open('godot/assets/mine/bedrock.png').convert('RGB'); st=st.resize((W,int(st.height*W/st.width))); im=Image.new('RGB',(W,H))
    for y in range(0,H,st.height): im.paste(st if (y//st.height)%2==0 else st.transpose(Image.FLIP_TOP_BOTTOM),(0,y))
    im=shade(dark(im,.75),300,2300,1.,.45)
    sh=T[0].crop((960,1880,1078,2120)); sx=W//2-59
    for y in range(300,2330,240): im.paste(dark(sh,.95 if y<1400 else .4),(sx,y))
    ys=[330,700,1070,1480,1850,2140]
    for i,y in enumerate(ys):
        left=i%2==0; w,h=(560,400) if i!=2 else (560,430); x=20 if left else W-20-w
        sy=[620,560,560,560,560,700][i]; c=T[i].crop((40,sy,1130,sy+int(1090*h/w))).resize((w,h),Image.LANCZOS)
        if i>2: c=fog(c,.4,(20,26,34),.35)
        rng=np.random.RandomState(i+3); th=np.linspace(0,2*np.pi,46,endpoint=False); pts=[]
        for t in th:
            k=.93+rng.rand()*.1; ct,s_=math.cos(t),math.sin(t); pts.append((w/2+math.copysign(abs(ct)**.45,ct)*w/2*k*.97,h/2+math.copysign(abs(s_)**.5,s_)*h/2*k*.95))
        m=Image.new('L',(w,h)); ImageDraw.Draw(m).polygon(pts,fill=255)
        rim=Image.new('L',(W,H)); rim.paste(m,(x,y)); big=rim.filter(ImageFilter.MaxFilter(21)); im=Image.composite(Image.new('RGB',(W,H),(12,9,7)),im,big.filter(ImageFilter.GaussianBlur(5)))
        if i==2: im=glow(im,x+w/2,y+h/2,300,(255,160,60),.55)
        im.paste(c,(x,y),m.filter(ImageFilter.GaussianBlur(1.5)))
        nw=int(F(44).getlength(N[i]))+66; px=x+w/2; py=y+h-34; plate(im,px,py,nw,80); text(im,(px,py-4),N[i],44,AMBER if i==2 else CREAM if i<3 else DIM,900,'mm')
        put(im,emb(SG[i],130 if i==2 else 112),W/2+(1 if left else -1)*0,y+h/2)
    return ui(im)
import concurrent.futures as cf
J={'A':lambda:mA(),'A2':lambda:mA(3,True),'B':mB,'C':mC,'D':mD}
for k in sys.argv[2:]: J[k]().save(f'{S}/mk_{k}.png'); print(k)
