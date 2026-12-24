import sys; exec(open(sys.argv[1]+'/hub.py',encoding='utf8').read().split("nd=[2,0,5")[0])
FE=lambda s:ImageFont.truetype(A+'fonts/IMFellEnglish.ttf',s)
def crack(im,y0,y1,col,k,seed):   # the unknown: a split in the screen's own stone, the next mine's light in it
    rng=np.random.RandomState(seed); ym=(y0+y1)/2; s=2; core=Image.new('L',(W,H)); d=ImageDraw.Draw(core)
    def walk(x,y,ang,L,wd,dep):
        n=int(L/16); pts=[(x,y,wd)]
        for i in range(n):
            ang+=rng.normal(0,.55); ang*=.86 if dep==0 else 1; x+=16*math.cos(ang); y+=16*math.sin(ang); y=min(max(y,y0+14),y1-14); w=max(1.5,wd*(math.sin(math.pi*min(1,(i+1)/n))**.6 if dep==0 else (1-i/n)**.7)*(.35+rng.rand()*1.1)); pts.append((x,y,w))
            if dep<2 and rng.rand()<(.16 if dep==0 else .1): walk(x,y,ang+rng.choice([-1,1])*(.6+rng.rand()*.6),L*.3,wd*.5,dep+1)
        up=[(a,b-c/2) for a,b,c in pts]; dn=[(a,b+c/2) for a,b,c in pts][::-1]; d.polygon(up+dn,fill=255)
    walk(150,ym+rng.randint(-20,20),0,900,13,0)
    halo=lambda r:np.asarray(core.resize((W//4,H//4)).filter(ImageFilter.GaussianBlur(r/4)).resize((W,H))).astype(float)/255
    a=np.asarray(im).astype(float); c=np.array(col,float); C=np.asarray(core.filter(ImageFilter.GaussianBlur(1.2))).astype(float)/255
    edge=np.asarray(ImageChops.offset(core,0,5).filter(ImageFilter.GaussianBlur(2))).astype(float)/255
    a*=(1-.55*np.clip(halo(26)*1.6,0,1))[:,:,None]; a+=(edge*(1-C)*26)[:,:,None]
    n1=np.asarray(Image.fromarray((rng.rand(4,22)*255).astype('uint8')).resize((W,H),Image.BICUBIC)).astype(float)/255; v=(.25+.75*n1)*k; a=a*(1-C[:,:,None])+(C*v)[:,:,None]*c*.8; a+=((halo(50)*1.6+halo(14)*.5)*v)[:,:,None]*c*.55
    return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def P(cur,opened,need,rub,col,k,line,seed,depth):
    im=base(); y=290; bot=2290; im=crack(im,y,y+170,col,k,seed)
    f=FE(44); d=ImageDraw.Draw(im); d.text((W/2,y+212),line,font=f,fill=(214,200,170),anchor='mm',stroke_width=2,stroke_fill=(10,8,6)); y+=262
    n=len(opened); rows=(n+1)//2; av=bot-y
    if n: h=700 if rows==1 else 380; ch=av-rows*h-18*(rows-1)-26
    else: ch=av
    for j,i in enumerate(opened):
        full=n%2 and j==0; r=(j+1)//2 if n%2 else j//2; w=1090 if full else 536; x=40 if full or ((j-1)%2==0 if n%2 else j%2==0) else 594; ty=y+r*(h+18)
        im=tile(im,i,x,ty,w,h,'open'); text(im,(x+28,ty+h-84),N[i],46); q=need[i]
        text(im,(x+28,ty+h-36),f'{q} stones to find' if q>1 else '1 stone to find' if q else 'All stones found',33,AMBER if q else DIM,800); boss(im,i,x+w-88,ty+92,136,'won',rub[i])
    y=bot-ch; im=tile(im,cur,40,y,1090,ch,'cur'); text(im,(84,y+ch-240),N[cur],82,AMBER); text(im,(84,y+ch-122),f'{depth} m deep',38,CREAM,800); text(im,(84,y+ch-70),f'{need[cur]} stones to find',38,AMBER,800)
    b=nine('btn_green',400,150,50); im.paste(b,(690,y+ch-184),b); text(im,(890,y+ch-113),'Dig on',58,CREAM,900,'mm'); return ui(im)
nd=[2,0,5,1,4]; rb=[1,2,0,1,0]
{'e':lambda:P(0,[],[6],rb,(40,190,120),.9,'Something green shows through the rock',5,100),
 'f':lambda:P(2,[0,1],nd,rb,(255,190,40),1.,'The air down here smells of sulphur',11,250),
 'g':lambda:P(4,[0,1,2,3],[1,0,2,1,4],[2,3,1,1,0],(170,180,215),.32,'It is quiet beyond. For now',23,300)}[sys.argv[2]]().save(f'{S}/hub_{sys.argv[2]}.png')
