import numpy as np
from PIL import Image
rng=np.random.default_rng(42)
N=1024
def noise(w,h=None):
    return np.asarray(Image.fromarray(rng.standard_normal((h or w,w)).astype('f')).resize((N,N),Image.Resampling.BICUBIC))
def save(name,v):
    im=Image.fromarray(np.clip(v,0,255).astype('uint8'))
    if name.startswith('foundry'):
        im=im.resize((512,512),Image.Resampling.LANCZOS)
    im.save(name+'.png')
    if im.mode=='RGB':
        im.save(name+'.jpg',quality=88,subsampling=0,optimize=True)
def maps(name,c,r,m,dx,dy):
    save(name+'_color',c)
    save(name+'_roughness',r)
    save(name+'_metallic',m)
    save(name+'_MR',np.stack([m*0+255,r,m],2))
    n=np.stack([-dx,-dy,dx*0+1],2)
    save(name+'_normal',127.5+127.5*n/np.linalg.norm(n,axis=2,keepdims=True))
y,x=np.mgrid[0:N,0:N]
x=(x-511.5)/502
y=(511.5-y)/502
grain=noise(N)
a=noise(12)*.5+noise(37)*.4+noise(105)*.33+noise(260)*.24+grain*.14
b=noise(73)*.42+noise(320)*.37+grain*.28
R=np.hypot(x,y)
phase=R*502
lines=np.sin(phase*1.52)+.62*np.sin(phase*.47)+.4*np.sin(phase*2.35)
s=np.clip((np.cos(phase*.255)-.96)*25,0,1)
v=lines*6+grain*5+a*7-s*20
d=lines*.079+np.sin(phase*1.1)*.025+s*.11
grit=np.exp(-((R-.49+.006*a)/.048)**2)*np.clip(.77+.21*a+.28*b,0,1.4)
maps('lap',np.array([164,187,211])+(v*.66-25*grit)[:,:,None],
     56+lines*12+6*b+16*s+grit*(9+14*grain),np.full_like(R,255),
     d*x/(R+.001)+grain*.019,d*y/(R+.001)+b*.026)
c=np.zeros((N,N,3))
r,m,h=np.zeros((3,N,N))
wood=noise(7,93)+np.sin(y*230+noise(9)*2)*.5
for i,(color,rough,metal,depth) in enumerate([
((43,54,47),144,174,.15),((187,116,43),97,235,.065),((246,176,74),81,245,.04),((96,52,24),126,220,.1),((110,51,26),163,2,.19),((99,43,17),95,3,.06),((25,22,18),166,155,.12),((164,187,211),56,255,.045)]):
    k=slice(128*i,128*i+128)
    patina=np.clip((a[k]+b[k]*.56-1.0)*2,0,1)
    pits=np.clip((b[k]-1.04)*3,0,1)
    val=a[k]*13+b[k]*9+grain[k]*3-pits*30
    if i==5: val+=wood[k]*16
    if i==4: val+=noise(32,510)[k]*6
    c[k]=np.array(color)+val[:,:,None]
    if i in (0,1,3):
        c[k]+=patina[:,:,None]*np.array([64,21,-4] if i==0 else [-75,-33,0])
    r[k]=rough+b[k]*17+a[k]*13+patina*30
    m[k]=metal-patina*46-pits*26
    if i==7: m[k]=255
    h[k]=depth*(a[k]+b[k]-pits*1.4)
gy,gx=np.gradient(h)
maps('foundry',c,r,m,gx,-gy)

# Periodic leather grain, recessed stitch channels and waxed linen thread.
N=512
y,x=np.mgrid[:N,:N]
def periodic(w,h):
    a=noise(w,h)
    t=(1-np.cos(2*pi*x/N))/2
    return a*t+np.roll(a,N//2,axis=1)*(1-t)
pi=np.pi
grain=periodic(170,410)+.7*periodic(36,120)+.5*periodic(9,24)
edge=np.minimum(y,511-y)
dy=edge-73
dx=(x+32)%64-32
dist=np.hypot(np.maximum(abs(dx)-16,0),dy*.46)
thread=np.clip((6-dist)/2,0,1)
holes=np.exp(-((abs(dx)-21)/8)**2-(dy/19)**2)
channel=np.exp(-(dy/25)**2)
wear=np.exp(-((edge-24)/11)**2)
tone=grain*10-32*channel-43*holes+32*wear
c=np.array([109,52,27])+tone[:,:,None]
c+=(np.array([236,184,103])-c)*thread[:,:,None]
h=grain*.13+np.maximum(6-dist,0)*.39-1.6*holes-channel
maps('belt',c,155+grain*13-32*wear-24*thread,np.zeros_like(x),
     (np.roll(h,-1,1)-np.roll(h,1,1))/2,-np.gradient(h,axis=0))
