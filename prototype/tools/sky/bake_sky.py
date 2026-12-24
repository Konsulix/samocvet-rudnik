"""The Mines tab's night sky (screens/mines_sky.gd).   py bake_sky.py <godot folder> [pano] [etch] [star]
pano: the whole sky round the player, 4096 across, lon/lat, from the zenith to 30 degrees under the horizon: the glow only (no stars - the game draws those as points), kept as a
      square root so the dark holds its steps; etch: each boss's emblem as an engraving, its lines and in full; star: a star's light"""
import sys,numpy as np
from PIL import Image
G=sys.argv[1]; O=G+'/assets/ui/sky/'; what=sys.argv[2:] or ['pano','etch','star']
R=np.random.RandomState(11); LAT=R.rand(64,64,64).astype('f4')
def n3(p):
    i=np.floor(p).astype(int); f=(p-i).astype('f4'); f=f*f*f*(f*(f*6-15)+10); o=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1):
                w=(f[...,0] if a else 1-f[...,0])*(f[...,1] if b else 1-f[...,1])*(f[...,2] if c else 1-f[...,2]); o=o+w*LAT[(i[...,0]+a)&63,(i[...,1]+b)&63,(i[...,2]+c)&63]
    return o
def fbm(p,k,o=6,g=.52):
    s=0;a=1;t=0
    for j in range(o): s=s+a*n3(p*k*2.03**j+j*17.3); t+=a; a*=g
    return s/t
S=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
if 'pano' in what:
    W,H=4096,1365; lo=(np.arange(W)+.5)/W*2*np.pi-np.pi; la=np.pi/2-(np.arange(H)+.5)/H*np.pi*2/3; lo,la=np.meshgrid(lo,la)
    d=np.stack([np.cos(la)*np.sin(lo),np.sin(la),np.cos(la)*np.cos(lo)],-1).astype('f4')
    wp=np.stack([fbm(d+k*9.1,1.7,4) for k in range(3)],-1)-.5; q=d+wp*.20; q2=d+wp*.10
    # the band: a great circle leaning across the sky, its heart over the first mines
    ax=np.array([-.60,.50,-.62]); w=np.radians(72); ax=np.array([ax[0]*np.cos(w)+ax[2]*np.sin(w),ax[1],-ax[0]*np.sin(w)+ax[2]*np.cos(w)]); ax/=np.linalg.norm(ax); e1=np.cross(ax,[0,1,0]); e1/=np.linalg.norm(e1); e2=np.cross(ax,e1)
    b=d@ax+(fbm(d,2.3,4)-.5)*.17; l=np.arctan2(d@e2,d@e1); core=d@np.array([np.cos(.5)*np.sin(.93),np.sin(.5),np.cos(.5)*np.cos(.93)]); core=S(.45,1.,core)
    f1=fbm(q2,3.2,8,.56); f2=fbm(q+3,7.5,7,.6); f3=fbm(q2+7,15,6,.6)
    wid=.15+.10*core; band=np.exp(-(b/wid)**2); wide=np.exp(-(b/(wid*2.5))**2)
    cloud=band*(.35+1.25*S(.36,.66,f1))*(.30+1.35*S(.28,.72,f2))*(.55+.95*core)
    dust=S(.44,.66,fbm(q2+13,4.6,9,.62)+.13*np.exp(-(b/.055)**2)-.02)*np.exp(-((b+.012)/(.10+.05*core))**2)
    dust=np.clip(dust*1.25,0,1)*(.55+.45*S(.35,.6,f3))
    glow=cloud*(1-.94*dust)*(.35+.65*S(-8,24,np.degrees(la)))*.72
    warm=np.array([1.,.83,.64]); cool=np.array([.40,.62,1.]); t=np.clip(core*1.15*np.exp(-(b/.13)**2)+.15*(f2-.5),0,1)[...,None]
    c=glow[...,None]*(cool*(1-t)+warm*t)*.44+wide[...,None]*np.array([.07,.13,.30])*.34*(.5+f1)[...,None]
    c+=(band*dust*.055)[...,None]*np.array([1.,.52,.30])
    pink=S(.60,.80,fbm(d+31,5.5,5))*band*(1-dust*.6); c+=pink[...,None]*np.array([.70,.14,.30])*.34
    teal=S(.55,.80,fbm(d+57,2.4,5))*(1-band); c+=teal[...,None]*np.array([.05,.14,.20])*.32
    # the night itself: deep blue overhead, paler and greener down to the mountains, a last warm trace of the day on one side
    up=np.clip(np.sin(la),0,1)[...,None]; base=np.array([.040,.095,.150])*(1-up)**2.6+np.array([.012,.024,.066])*(1-(1-up)**2.6)
    side=S(-.2,1.,np.cos(lo-1.0))[...,None]; low=np.exp(-np.clip(np.degrees(la)+9,0,90)/8.5)[...,None]
    c+=base*(.86+.3*f1[...,None])+low*(np.array([.22,.11,.075])*side*.42+np.array([.03,.085,.085])*(1-side)*.8)
    c=1-np.exp(-c*1.25); Image.fromarray((np.sqrt(np.clip(c,0,1))*255+R.rand(H,W,1)).clip(0,255).astype('uint8')).save(O+'night.png'); print('pano',c.mean(),c.max())
if 'etch' in what:
    sys.path.insert(0,__file__.replace('\\','/').rsplit('/',1)[0]); import etch; etch.A=G+'/assets/atlas/emblem_'
    for n in 'poloz mistress kraken brontes apprentice shubin'.split():
        for st,k in ((2,'line'),(3,'full')): etch.etch(n,640,st).save(O+f'{n}_{k}.png')
if 'star' in what:
    N=128; y,x=np.mgrid[0:N,0:N]; x=(x-N/2+.5)/(N/2); y=(y-N/2+.5)/(N/2); r=np.hypot(x,y); fade=np.clip(1-r,0,1)
    a=np.exp(-(r/.055)**2)+.42*np.exp(-(r/.15)**2)+.11*np.exp(-r/.22)*fade
    ray=lambda u,v:np.exp(-(np.abs(u)/.012)**1.2)*np.exp(-np.abs(v)/.20)*fade**1.5
    a=np.clip(a+.60*(ray(x,y)+ray(y,x))+.16*(ray((x+y)*.7071,(x-y)*.7071)+ray((x-y)*.7071,(x+y)*.7071)),0,1)*np.clip(fade*6,0,1)
    o=np.full((N,N,4),255,'uint8'); o[...,3]=(a*255).astype('uint8'); Image.fromarray(o,'RGBA').save(O+'star.png')
if 'noise' in what:   # two clouds that repeat without a seam, for the haze's whirls and the mist
    def cloud(p):
        f=np.fft.fftfreq(256); r=np.hypot(*np.meshgrid(f,f)); r[0,0]=1; a=np.fft.ifft2(np.fft.fft2(R.randn(256,256))/r**p*(r>.0035)).real; o=a.argsort(None).argsort().reshape(a.shape)/a.size
        return .5+(o-.5)*.96
    Image.fromarray((np.stack([cloud(1.7),cloud(1.5),np.zeros((256,256))],-1)*255).astype('uint8')).save(O+'noise.png')
if 'land' in what:    # the drawn land, settlement and icons (art/mines_sky/gen.sh) off their magenta
    import json; A=G+'/../art/mines_sky/'
    def key(n):
        c=np.asarray(Image.open(A+n+'_1.png').convert('RGB')).astype(float); mg=np.minimum(c[...,0],c[...,2])-c[...,1]
        a=1-np.clip((mg-30)/170,0,1); a[a<.06]=0
        c=c-np.clip(mg-14,0,None)[...,None]*np.array([1,0,1])*(a<.995)[...,None]; return np.clip(c,0,255),a
    for n in ('far','mid','near'):
        c,a=key(n)
        if n=='near': l=c.min(-1,keepdims=True)*.7+c[...,1:2]*.3; c=l*np.array([.62,.95,1.35])+np.array([1.5,3,6])
        y0=max(0,np.where(a.max(1)>.5)[0][0]-6); im=Image.fromarray(np.dstack([c,a*255])[y0:].astype('uint8'),'RGBA'); print(n,im.size,'degrees tall at 90 across: %.1f'%(im.height*90/im.width)); im.save(O+n+'.png')
    c,a=key('hamlet'); ys=np.where(a.max(1)>.5)[0]; xs=np.where(a.max(0)>.5)[0]; c=c[ys[0]-4:ys[-1]+1,xs[0]:xs[-1]+1]; a=a[ys[0]-4:ys[-1]+1,xs[0]:xs[-1]+1]; H,W=a.shape
    lit=(c[...,0]>120)&(c[...,0]>c[...,2]*1.5)&(a>.9); k=9; g=lit.copy()
    for d in range(k): g[1:]|=g[:-1].copy(); g[:-1]|=g[1:].copy(); g[:,1:]|=g[:,:-1].copy(); g[:,:-1]|=g[:,1:].copy()
    win=[]; seen=np.zeros_like(g)
    for y,x in zip(*np.where(g)):
        if seen[y,x]: continue
        st=[(y,x)]; seen[y,x]=1; pt=[]
        while st:
            q=st.pop(); pt.append(q)
            for dy,dx in ((1,0),(-1,0),(0,1),(0,-1)):
                r=(q[0]+dy,q[1]+dx)
                if 0<=r[0]<H and 0<=r[1]<W and g[r] and not seen[r]: seen[r]=1; st.append(r)
        p=np.array([q for q in pt if lit[q]]); 
        if len(p)<25: continue
        lo,hi=p.min(0),p.max(0)+1; win.append([round(float(v),4) for v in (lo[1]/W,lo[0]/H,(hi[1]-lo[1])/W,(hi[0]-lo[0])/H)])
    c[lit]*=np.array([.16,.17,.24]); l=c.min(-1,keepdims=True)*.6+c[...,1:2]*.4; c=l*np.array([.92,1.0,1.12]); a=a*np.clip((H-np.arange(H))/14,0,1)[:,None]
    Image.fromarray(np.dstack([(c*np.array([1.0,1.12,1.32])).clip(0,255),a*255]).astype('uint8'),'RGBA').resize((W//2,H//2),Image.LANCZOS).save(O+'hamlet.png'); print('hamlet',W,H,win); json.dump(win,open(O+'hamlet.json','w'))
    for n,f in (('view_sky','star'),('view_list','icons')):
        cc,aa=key(f); s=slice(aa.shape[1]//2 if f=='icons' else 0,None); cc,aa=cc[:,s],aa[:,s]; ys=np.where(aa.max(1)>.5)[0]; xs=np.where(aa.max(0)>.5)[0]; im=Image.fromarray(np.dstack([cc,aa*255])[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1].astype('uint8'),'RGBA')
        g=np.asarray(im).astype(float); l=g[...,:3].mean(-1,keepdims=True); g[...,:3]=l+(g[...,:3]-l)*.62+8; im=Image.fromarray(g.clip(0,255).astype('uint8'),'RGBA')
        e=max(im.size); f=Image.new('RGBA',(e,e)); f.paste(im,((e-im.width)//2,(e-im.height)//2)); f.resize((112,112),Image.LANCZOS).save(G+f'/assets/ui/kit/icons/{n}.png')
if 'fig' in what:   # the keepers' own figures (art/mines_sky/gen_fig.sh): the engraving, and a soft glowing body without its detail
    from PIL import ImageFilter as F
    for n,src in (('mistress','lizard_a'),('brontes','cyclops_b')):
        im=Image.open(G+f'/../art/mines_sky/figures/{src}.png').convert('RGB'); c=np.asarray(im).astype(float)/255; l=c.max(-1); P=lambda a:Image.fromarray((np.clip(a,0,1)*255).astype('uint8')); N=lambda i:np.asarray(i).astype(float)/255
        m=P(l>.16).filter(F.MaxFilter(13)).filter(F.MinFilter(13)); m=np.asarray(m)>127; out=np.zeros_like(m); out[0]=out[-1]=1; out[:,0]=out[:,-1]=1; out&=~m   # the body: what the black round it does not reach
        while 1:
            o=out.copy(); o[1:]|=out[:-1]; o[:-1]|=out[1:]; o[:,1:]|=out[:,:-1]; o[:,:-1]|=out[:,1:]; o&=~m
            if (o==out).all(): break
            out=o
        out|=(N(P(l).filter(F.GaussianBlur(9)))<.035)
        body=N(P(~out).filter(F.MinFilter(3)).filter(F.GaussianBlur(2.2))); vol=N(P(l).filter(F.GaussianBlur(15))); vol=np.clip(vol/np.percentile(vol[body>.5],96),0,1)
        inner=N(P(body).filter(F.GaussianBlur(11))); rim=np.clip(body*(1-inner)*2.2,0,1); halo=N(P(body).filter(F.GaussianBlur(26)))
        soft=np.clip(body*(.07+.34*vol**1.6)+rim*.62+halo*.16,0,1)
        full=np.clip(np.clip((l-.10)/.72,0,1)**.85*1.0+body*(.05+.09*vol)+halo*.12,0,1)
        for tag,a in (('soft',soft),('full',full)):
            t=np.clip(a*1.15,0,1)[...,None]; col=np.array([1.,.56,.17])*(1-t)+np.array([1.,.84,.50])*t
            Image.fromarray((np.dstack([col,a])*255).astype('uint8'),'RGBA').resize((768,768),Image.LANCZOS).save(O+f'fig_{n}_{tag}.png')
        print(n,body.mean())
