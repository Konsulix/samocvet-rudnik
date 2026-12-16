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
# Sample the supplied wordmark into the inset, preserving its faceted ruby.
from PIL import ImageFilter
S=1024
y,x=np.mgrid[:512,:1024]
X=abs(x-511.5);Y=abs(y-255.5)
edge=np.minimum(np.minimum(479-X,220-Y),(621-X-Y)*.707)
grain=rng.normal(size=x.shape)
c=np.array([207,139,65])*(1+grain[:,:,None]*.045)
h=grain*3
r=102+grain*6
def inlay(mask,color,height,rough):
 c[mask]=color;h[mask]=height;r[mask]=rough
inlay(abs(edge)<5,[60,32,14],-160,140)
inlay((edge>5)&(edge<9),[250,192,99],90,68)
rad=np.hypot(X-406,Y-171)
inlay(rad<24,[46,25,11],-100,121)
inlay(rad<19,[248,181,86],0,58)
h[rad<19]=1580*np.sqrt(1-(rad[rad<19]/20)**2)
logo=Image.open('logo_ref.png').convert('RGB').crop((93,48,1375,306)).resize((880,269),Image.Resampling.LANCZOS)
a=np.asarray(logo).astype(float)
mask=(a[:,:,0]>115)&(a[:,:,0]>a[:,:,2]*1.3)
# Fill the central stone including its deepest shadows.
poly=Image.new('L',logo.size);ImageDraw.Draw(poly).polygon([(505,135),(550,12),(617,12),(664,135),(617,257),(550,257)],255)
mask |= np.asarray(poly)>0
mask[:50,:23]=False
mask[-55:,:18]=False
mask[:,:4]=False
mask[:,-5:]=False
mask=np.asarray(Image.fromarray(mask.astype('uint8')*255).filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9)))>127
def filt(f):
 return np.asarray(Image.fromarray(mask.astype('uint8')*255).filter(f))>127
sl=np.s_[122:391,72:952]
outline=filt(ImageFilter.MaxFilter(21))
c[sl][outline]=[36,22,12];h[sl][outline]=-250;r[sl][outline]=151
c[sl][mask]=np.maximum(a[mask],[142,76,28])*.55+[114,87,46]
ruby=mask&(a[:,:,0]>a[:,:,1]*2.15)&(np.asarray(poly)>0)
c[sl][ruby]=a[ruby]*.94+[28,3,3]
r[sl][mask]=71
h[sl][mask]=120
h[sl][filt(ImageFilter.MinFilter(9))]=475
h=np.asarray(Image.fromarray(((h+300)/8).astype('uint8')).filter(ImageFilter.GaussianBlur(2)),float)*8
maps('plate',c,r,222,h+grain*3)
