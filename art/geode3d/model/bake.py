def cavities(P,f):
    a=P*f;i=np.floor(a).astype('i');h=i[:,0]+317*i[:,1]+7919*i[:,2]
    off=np.stack([table[(h+s)&262143] for s in (29,905,367)],1)
    r=.16+.25*(table[(h+8)&262143]*.5+.5)**2
    return sat((1-norm(a-i-.5-.095*off)/r)*2)
def maps(P,shape,br=False):
    a,b,c,d,e=[noise(P,f,i) for i,f in enumerate((7,23,61,126,259))]
    pits=(cavities(P,16)*.95+cavities(P,32)*.84+cavities(P,58)*.66)*sat(.86+.5*a)
    if br:pits*=.63
    grain=rng.normal(size=len(P))
    green=0 if br else boundary(P)
    vein=0 if br else veins(P,green)
    val=(68 if br else 43)+7*a+8*b+10*c+12*d+14*e+9*grain-39*pits
    val=val*(1-vein)+vein*(161+26*b+23*c+30*e+16*grain-25*pits)
    rgb=val[:,None]+[-1,0,3]+a[:,None]*[2,1,-1]
    h=(a*.008+b*.004+c*.0027+d*.0019+e*.0014+grain*.00078-pits*.013)*(1-.55*vein)+.003*vein
    if br:h+=.021*noise(P,9,12)+.009*noise(P,26,13)+.012*np.tanh(7*(noise(P,5,45)+.25*b))
    dy,dx=np.gradient(h.reshape(shape))
    normal=unit(np.stack([-dx.ravel()/.004,-dy.ravel()/.003,np.ones(len(P))],1))*127.5+127.5
    rough=255*sat(.88-.38*vein+.043*b+.04*d+.04*pits)
    result=[rgb,normal,np.stack([rough]*3,1)]
    if not br:result.append(255*np.stack([vein,green,np.zeros(len(P))],1))
    return np.clip(np.array(result),0,255).astype('uint8').reshape(-1,*shape,3)
def save(arr,name):
    for data,s,quality in zip(arr,['color','normal','rough','mask'],[87,84,76,0]):
        im=Image.fromarray(data[::-1])
        if s=='mask':im.save('geode_mask.png')
        else:im.save(name+'_'+s+'.jpg',quality=quality,subsampling=0)
atlas=np.zeros((4,1024,1024,3),dtype='uint8')
for k in range(6):
    print('chart',k,flush=True)
    X=k%3*341;Y=k//3*512
    pts=np.full((496,327,3),np.nan)
    for tri,(a,b,c) in zip(T[charts==k],uv[charts==k]*1024-[X+7.5,Y+8.5]):
        l,m=np.ceil(np.minimum.reduce([a,b,c])).astype(int)
        r,s=np.floor(np.maximum.reduce([a,b,c])).astype(int)
        j,i=np.mgrid[m:s+1,l:r+1].reshape(2,-1)
        u,v=np.linalg.inv(np.array([b-a,c-a]).T)@np.array([i-a[0],j-a[1]])
        ok=(u>=-1e-8)&(v>=-1e-8)&(u+v<=1.00000001)
        pts[j[ok],i[ok]]=np.stack([1-u-v,u,v],1)[ok]@p[tri]
    assert np.isfinite(pts).all()
    tile=maps(pts.reshape(-1,3),(496,327))
    atlas[:,Y:Y+512,X:X+341]=np.pad(tile,((0,0),(8,8),(7,7),(0,0)),mode='edge')
atlas[:,:,-1]=atlas[:,:,-2]
save(atlas,'rind')
v,u=np.mgrid[:512,:512].reshape(2,-1)/320
save(maps(np.stack([u,v,u*.3],1),(512,512),True),'break')
