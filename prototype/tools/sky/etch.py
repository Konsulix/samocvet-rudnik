import sys,numpy as np
from PIL import Image,ImageFilter
A='godot/assets/atlas/emblem_'
def etch(n,size=440,stage=3):
    """a boss's emblem as an engraving: only its middle (no ring), drawn with hatching whose lines grow thick where it is light"""
    e=Image.open(A+n+'.png').convert('RGB'); w=e.width; k=size*2/(w*.74); e=e.crop((int(w*.13),int(w*.12),int(w*.87),int(w*.86))).resize((size*2,size*2),Image.LANCZOS)
    g=np.asarray(e.convert('L')).astype(float)/255; b=np.asarray(e.convert('L').filter(ImageFilter.GaussianBlur(size/9))).astype(float)/255
    s=np.clip(.5+(g-b)*2.0,0,1)*.6+np.clip((g-.12)*1.8,0,1)*.4
    yy,xx=np.mgrid[0:size*2,0:size*2].astype(float); r=np.hypot(xx-size,yy-size)/size
    keep=np.clip((1.0-r)/.34,0,1)**1.1*np.clip((np.asarray(e.convert('L').filter(ImageFilter.GaussianBlur(size/30))).astype(float)/255-.17)*6,0,1)
    p=9.0; w1=(np.sin((xx*.42+yy)*2*np.pi/p/1.08+s*3.0)+1)/2; h=np.clip((s-w1*.92)*4+.35,0,1)
    f=e.convert('L').filter(ImageFilter.GaussianBlur(3)); fx=np.asarray(f).astype(float); gx=np.hypot(*np.gradient(fx)); edge=np.clip(gx/9-.25,0,1)
    a=(np.clip(edge,0,1)*.75 if stage==2 else np.clip(h*.85+edge*.5,0,1))*keep
    o=np.zeros((size*2,size*2,4)); t=np.clip(s*1.25,0,1)[:,:,None]; o[:,:,:3]=np.array([196,142,66])*(1-t)+np.array([255,232,176])*t; o[:,:,3]=a*255
    return Image.fromarray(o.astype('uint8'),'RGBA').resize((size,size),Image.LANCZOS)
if __name__=='__main__':
    L=['poloz','mistress','kraken','brontes','apprentice','shubin']; s=Image.new('RGB',(6*440,880),(12,28,78))
    for i,n in enumerate(L):
        for j,st in enumerate((2,3)): q=etch(n,440,st); s.paste(q,(i*440,j*440),q)
    print(Image.open(A+'poloz.png').size); s.save(sys.argv[1]+'/etch.png')
