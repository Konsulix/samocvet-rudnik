import numpy as np
from PIL import Image,ImageDraw
rng=np.random.default_rng(814)
def noise(n,m=None):
 return np.asarray(Image.fromarray(rng.standard_normal((m or n,n)).astype('f')).resize((S,S),Image.Resampling.BICUBIC))
def save(name,a):
 Image.fromarray(np.clip(a,0,255).astype('uint8')).save(name+'.jpg',quality=85,subsampling=2)
def maps(name,c,r,m,h):
 save(name,c)
 save(name+'_mr',np.stack([0*r+255,r,0*r+m],-1))
 y,x=np.gradient(h)
 save(name+'_n',np.stack([-x,-y,0*x+127],-1)+128)
for name,col,rough,metal in [('lap',[172,185,206],57,255),('iron',[53,62,54],104,184),('gold',[218,153,75],85,250),('wood',[117,49,21],85,0),('belt',[137,65,32],132,0)]:
 S=1024 if name=='lap' else 512
 y,x=np.mgrid[:S,:S]/S
 g=noise(S); b=noise(8)*.6+noise(37)*.35+noise(112)*.25
 f=b*.09+g*.037; h=g*4+b*9
 r=rough+b*10+g*5
 if name=='lap':
  d=np.hypot(x-.5,y-.5)*S
  def rings(k):
   return np.interp(d*k,np.arange(3000),rng.normal(size=3000))
  fine=rings(1.3); broad=rings(.15)
  f=.047*fine+.024*broad+.018*g+.014*b
  r=57+fine*9+broad*4+g*3
  h=fine*13+rings(.44)*6+g*2
 if name in ['iron','gold']:
  scratches=Image.new('L',(S,S)); draw=ImageDraw.Draw(scratches)
  for i in range(520):
   u,v=rng.integers(0,S,2);draw.line((u,v,u+rng.normal()*18,v+rng.normal()*5),int(rng.integers(10,100)))
  a=np.asarray(scratches)/255
  f+=a*.78;h-=a*44;r+=a*55
  # Fine oxide pits and broken burnished patches on the exposed metal.
  oxide=np.clip((b*.66+noise(90)*.46+g*.21-.56)*2.5,0,1)
  f-=oxide*(.27 if name=='gold' else .23)
  h-=oxide*21
  r+=oxide*39
  if name=='iron':
   wear=np.clip((a+np.maximum(-b-1,0)*.35-.31)*2.1,0,1)
   f+=wear*.75
 if name=='wood':
  grain=noise(11,184)
  f+=.14*grain; h+=grain*9
 c=(1+f[:,:,None])*col
 if name=='gold':
  strip=y>.966
  c[strip]=(1+f[strip,None]*.52)*[250,192,103]
  r[strip]=54+b[strip]*7+g[strip]*4
  h[strip]*=.46
 if name=='belt':
  edge=np.minimum(y,1-y)
  c*=np.clip(.62+edge*4,0,1)[:,:,None]
  s=np.hypot(np.maximum(abs((x*8)%1-.5)-.27,0)/4,edge-.092)
  c[s<.028]*=.38;c[s<.016]=[245,182,105];h+=np.clip(1-s/.021,0,1)*90
  h-=35*np.exp(-((edge-.043)/.009)**2)
 maps(name,c,np.clip(r,25,200),metal,h)

from PIL import ImageFilter
exec(open('lettering.py').read())
# The same brass stock on all surfaces. Occlusion gathers in the field
# around the letter roots, while their exposed edges are more polished.
S=1024
mask=Image.new('L',(1024,512))
draw=ImageDraw.Draw(mask)
def mark(x,poly,val):
 draw.polygon([(512+(x+a-44.2)*10.24,256-(b-8)*18) for a,b in poly],val)
for x,poly in letters:mark(x,poly,255)
mark(65,counter,0)
draw.ellipse((577,108,725,404),255)
def blur(r):return np.asarray(mask.filter(ImageFilter.GaussianBlur(r)))/255
y,x=np.mgrid[:512,:1024]
grain=noise(S)[:512];b=noise(19)[:512]*.6+noise(90)[:512]*.4
patina=np.clip(.14+.24*b+.12*grain,0,1)
dirt=np.clip((1-blur(3))*(blur(22)*1.9+blur(55)*.63),0,1)
dirt=np.maximum(dirt,np.clip((abs(y-256)-181)/58,0,1)*.84)
f=(1-.84*dirt)*(1+.065*b+.044*grain-.19*patina)
maps('plate',f[:,:,None]*[226,162,82],83+grain*6+patina*23+65*dirt,248-82*dirt,grain*4+10*b-24*patina)
