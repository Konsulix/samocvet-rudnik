import sys; src=open(sys.argv[1]+'/mock.py',encoding='utf8').read().split('import concurrent.futures')[0]; exec(src)
SGN=['poloz','mistress','kraken','brontes','apprentice','empty','empty','shubin']
# crop centres (x,y) of each painting's telling part
C=[(560,760),(620,900),(560,1000),(560,560),(585,900),(560,900),(620,560),(420,800)]
def crop(i,w,h,z=1.0):
    cw=min(1170,1170*z); ch=cw*h/w
    if ch>2300: ch=2300; cw=ch*w/h
    x=min(max(0,C[i][0]-cw/2),1170-cw); y=min(max(130,C[i][1]-ch/2),2430-ch)
    return T[i].crop((int(x),int(y),int(x+cw),int(y+ch))).resize((w,h),Image.LANCZOS)
def cham(w,h,c,ins=0):
    a=ins; return [(c+a,a),(w-c-a,a),(w-a,c+a),(w-a,h-c-a),(w-c-a,h-a),(c+a,h-a),(a,h-c-a),(a,c+a)]
def tile(im,i,x,y,w,h,state,z=1.0,c=26):
    p=crop(i,w,h,z); 
    if state=='lock': p=fog(p,.35,(22,26,32),.4)
    g=np.asarray(p).astype(float); k=1-np.clip((np.arange(h)-h*.42)/(h*.58),0,1)*.82
    p=Image.fromarray((g*k[:,None,None]).astype('uint8'))
    m=Image.new('L',(w*2,h*2)); ImageDraw.Draw(m).polygon([(a*2,b*2) for a,b in cham(w,h,c)],fill=255); m=m.resize((w,h),Image.LANCZOS)
    if state=='cur':
        o=Image.new('RGB',im.size); ImageDraw.Draw(o).polygon([(a+x,b+y) for a,b in cham(w,h,c)],fill=(210,130,50)); o=o.resize((W//6,H//6)).filter(ImageFilter.GaussianBlur(7)).resize((W,H)); im=ImageChops.screen(im,o)
    im.paste(p,(x,y),m); ov=Image.new('RGBA',(w*2,h*2)); d=ImageDraw.Draw(ov); br={'cur':(236,196,120),'open':(176,140,86),'lock':(92,80,62)}[state]
    for ins,wd,cl in ((3,14,(24,18,12)),(3,8,br),(1.5,2,tuple(min(255,v+50) for v in br))):
        q=[(a*2,b*2) for a,b in cham(w,h,c,ins)]; d.line(q+q[:2],fill=cl+(255,),width=wd,joint='curve')
    ov=ov.resize((w,h),Image.LANCZOS); im.paste(ov,(x,y),ov); return im
def boss(im,i,x,y,s,st,rub=0):
    put(im,emb(SGN[i] if st=='won' else 'empty',s),x,y)
    if st=='won':
        r=Image.open(A+'atlas/board/ruby_1.png').convert('RGBA'); r=r.resize((int(s*.25),)*2,Image.LANCZOS); so=Image.open(A+'atlas/board/socket.png').convert('RGBA').resize((int(s*.25),)*2,Image.LANCZOS)
        for k in range(3):
            a=math.radians(-90+(k-1)*38+180); put(im,r if k<rub else so,x+math.cos(a)*s*.5,y+math.sin(a)*s*.5)
def base():
    bg=Image.open(A+'ui/kit/stone_big.png').convert('RGB'); bg=bg.resize((W,int(bg.height*W/bg.width))); im=Image.new('RGB',(W,H))
    for y in range(0,H,bg.height): im.paste(bg,(0,y))
    return dark(im,.75)
GOOD=(150,205,120)
def P1(cur,opened,need,rub):   # opened: others open; groups: locked - open - current at the thumb
    im=base(); lock=[i for i in range(8) if i>max(opened+[cur])]; y=290
    if lock:
        n=len(lock); nx=lock[0]; g=16
        if n>1:
            nw=430; h=210; im=tile(im,nx,40,y,nw,h,'lock'); text(im,(66,y+h-78),N[nx],40,CREAM,900); text(im,(66,y+h-36),'Beat the Kraken' if nx==3 else 'Beat its keeper',32,DIM,800)
            rest=lock[1:]; rw=(W-80-nw-g*len(rest))//len(rest); 
            for k,i in enumerate(rest): 
                x=40+nw+g+k*(rw+g); im=tile(im,i,x,y,rw,h,'lock'); put(im,emb('lock',84),x+rw/2,y+h/2)
            y+=h+26
    n=len(opened); rows=(n+1)//2; bot=2290; ch=max(560,min(1060,bot-26-y-rows*(700 if rows==1 else 330)-18*(rows-1))); av=bot-ch-26-y; h=min(700,int((av-18*(rows-1))/max(rows,1)))
    
    for k,i in enumerate(opened):
        full=(n%2 and k==0); r=(k+1)//2 if n%2 else k//2; w=1090 if full else 536; x=40 if full or ((k-1)%2==0 if n%2 else k%2==0) else 594; ty=y+r*(h+18)
        im=tile(im,i,x,ty,w,h,'open',1.0 if h>330 else 1.0); text(im,(x+28,ty+h-84),N[i],46 if len(N[i])<16 else 42)
        nd=need[i]; text(im,(x+28,ty+h-36),f'{nd} stones to find' if nd>1 else '1 stone to find' if nd else 'All stones found',33,AMBER if nd else DIM,800); boss(im,i,x+w-88,ty+92,136,'won',rub[i])
    y=bot-ch; im=tile(im,cur,40,y,1090,ch,'cur'); text(im,(84,y+ch-240),N[cur],82,AMBER); text(im,(84,y+ch-122),'250 m deep',38,CREAM,800); text(im,(84,y+ch-70),f'{need[cur]} stones to find',38,AMBER,800)
    b=nine('btn_green',400,150,50); im.paste(b,(690,y+ch-184),b); text(im,(890,y+ch-113),'Dig on',58,CREAM,900,'mm'); return ui(im)
def P2(cur,need,rub):   # the order kept, the current one opened in its place
    im=base(); y=290; g=12; ch=590; h=(2290-y-ch-7*g)//7
    for i in range(8):
        if i==cur:
            im=tile(im,i,40,y,1090,ch,'cur'); text(im,(84,y+ch-226),N[i],78,AMBER); text(im,(84,y+ch-108),'250 m deep',36,CREAM,800); text(im,(84,y+ch-60),f'{need[i]} stones to find',36,AMBER,800)
            b=nine('btn_green',390,140,48); im.paste(b,(700,y+ch-168),b); text(im,(895,y+ch-102),'Dig on',54,CREAM,900,'mm'); y+=ch+g; continue
        op=i<cur; im=tile(im,i,40,y,1090,h,'open' if op else 'lock',c=22); text(im,(72,y+h-82 if op or i==cur+1 else y+h/2),N[i],46 if op else 42,CREAM if op else DIM)
        if op: nd=need[i]; text(im,(72,y+h-36),f'{nd} stones to find' if nd>1 else '1 stone to find' if nd else 'All stones found',32,AMBER if nd else DIM,800); boss(im,i,1030,y+h/2,128,'won',rub[i])
        else:
            if i==cur+1: text(im,(72,y+h-36),'Beat the Kraken' if i==3 else 'Beat its keeper',32,DIM,800)
            put(im,emb('lock',92),1030,y+h/2)
        y+=h+g
    return ui(im)
nd=[2,0,5,1,3,0,4,6]; rb=[1,2,0,1,3,1,1,0]
{'a':lambda:P1(2,[0,1],nd,rb),'b':lambda:P1(7,[0,1,2,3,4,5,6],nd,rb),'c':lambda:P2(2,nd,rb),'d':lambda:P2(6,nd,rb)}[sys.argv[2]]().save(f'{S}/hub_{sys.argv[2]}.png')
