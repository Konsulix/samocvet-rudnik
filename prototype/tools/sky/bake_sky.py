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
