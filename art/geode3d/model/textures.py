from common import *
exec(Path('cells.py').read_text())
rho=abs(q).max(1)
d=unit(np.tan(q/rho[:,None]*np.pi/4))
x,y,z=d.T
d=unit(d+np.stack([.09*y-.075*z,.08*z-.08*x,.1*x+.06*y],1))
x,y,z=d.T
p=d.copy()
p[:,0]*=1-.145*z+.04*y
p[:,1]*=1-.094*z
p[:,2]*=1.09
p[:,0]+=.058*z
forms=np.random.default_rng(128)
dirs=unit(forms.normal(size=(58,3)))
dirs=np.vstack([dirs,unit(np.array([[-.62,-1,.27],[.22,-1,.72],[.34,-1,-.38],[-.47,-1,-.55],[.84,-.66,.25]]))])
support=p@dirs.T/np.r_[forms.uniform(.91,1.055,len(dirs)-5),.91,.92,.89,.94,.94]
m=support.max(1)
r=1/(m+np.log(np.exp((support-m[:,None])*118).sum(1))/118)
p*=np.minimum(1.055,r)[:,None]
p[:,2]+=.145*sat(z)**4-.025*x*sat(z)
p[:,2]=-.795+np.logaddexp(0,(p[:,2]+.795)*42)/42
p*=1+(noise(d,3)*.024+noise(d,7)*.016+noise(d,16)*.011+noise(d,32)*.008)[:,None]
p[:,2]=np.maximum(p[:,2],-.803+.008*noise(d,6))
# Broaden the crown and roll its highest ridge into a short cap.
p[:,:2]*=(1+.04*sat((p[:,2]-.31)/.53)**2)[:,None]
cap=1.09+.05*p[:,0]-.022*p[:,1]-.30*(p[:,0]**2+p[:,1]**2)
p[:,2]=.34*p[:,2]+.66*(cap-np.logaddexp(0,(cap-p[:,2])*19)/19)+.007*noise(d,9)*sat(z)
p*=rho[:,None]
# Relax the mapped interior while pinning all rind vertices.
interior=np.setdiff1d(K,T)
links=np.unique(np.vstack([K[:,[i,j]] for i,j in [(0,1),(1,2),(2,0),(1,0),(2,1),(0,2)]]),axis=0)
a,b=links.T
deg=np.bincount(a,minlength=len(p))
for _ in range(5):
    mean=np.zeros_like(p)
    np.add.at(mean,a,p[b])
    p[interior]=.55*p[interior]+.45*mean[interior]/deg[interior,None]

# Shared stepped displacement, reduced near the skin.
def relief(a):
    w=noise(a,3,23)+.34*noise(a,6,26)
    return .046*w+.022*np.tanh(6*w)+.018*noise(a,11,7)+.012*noise(a,22,12)
p+=np.stack([relief(p+s) for s in [0,5,11]],1)*(.21+.46*sat((1-rho)*5))[:,None]
p-=.5*(p.max(0)+p.min(0));p*=[2,1.26,1.83]/np.ptp(p,axis=0)
# Replace selected vertex fans with excavated bowls and uneven lips.
stars=[set() for _ in p]
for a,b,c in T.tolist():
    stars[a].update([b,c]);stars[b].update([c,a]);stars[c].update([a,b])
blocked=set(E.ravel());centers={};verts=list(p);params=list(q)
blocked.update(set().union(*(stars[i] for i in list(blocked))))
density=noise(p,4,91)
for i in rng.permutation(np.unique(T)):
    if i in blocked or min(norm(p[list(stars[i])]-p[i]))<.016:continue
    if rng.random()>.33+.42*density[i]:continue
    blocked.update(stars[i]);centers[i]={}
    radius=rng.uniform(.36,.73)
    direction=unit(p[i]/[1,.46,.88])
    for j in sorted(stars[i]):
        t=radius*rng.uniform(.82,1.05)
        centers[i][j]=len(verts)
        verts.append(p[i]+t*(p[j]-p[i])+direction*rng.uniform(-.003,.005))
        params.append(q[i]+t*(q[j]-q[i]))
    verts[i]=p[i]-direction*rng.uniform(.024,.068)
    if len(centers)==850:break
faces=[];G=[];charts2=[]
for f,g,k in zip(T.tolist(),groups,charts):
    new=[f]
    for l,a in enumerate(f):
        if a in centers:
            b,c=f[(l+1)%3],f[(l+2)%3]
            h,j=centers[a][b],centers[a][c]
            new=[[a,h,j],[h,b,c],[h,c,j]]
            break
    faces.extend(new);G.extend([g]*len(new));charts2.extend([k]*len(new))
p=np.array(verts)
skin=p[np.unique(faces)]
p-=.5*(skin.max(0)+skin.min(0))
p*=[2,1.26,1.83]/np.ptp(skin,axis=0)
q=np.array(params);T=np.array(faces);charts=np.array(charts2)
uv=np.empty((len(T),3,2))
for k,(a,b) in enumerate(axes):
    uv[charts==k]=((q[T[charts==k]]@np.array([axis(a),axis(b)]).T+1)*[163.5,248]+[k%3*341+7,k//3*512+8])/1024
print('pits',len(centers),'tris',len(T),flush=True)
exec(Path('distance.py').read_text())
def veins(P,green):
    x,y,z=P.T
    a=noise(P,5,1);b=noise(P,17,3);c=noise(P,47,2);e=noise(P,128,5)
    warp=.058*a+.024*b+.012*c+.006*e
    main=x-np.interp(z,[-1,-.7,-.42,-.22,.02,.32,.61,.8,1],[-.26,-.32,-.29,-.23,-.075,.23,.37,.31,.16])-.12*(y+.5)+warp
    branch=z+.08+.78*(x+.18)-.22*(y+.5)+.047*a-.031*b+.01*c+.005*e
    side=z+.10-.53*y-.46*(x-.62)+.062*noise(P,6,6)+.02*b+.01*c-.005*e
    width=.017+.011*b+.009*c+.006*e
    def band(dist,w):return sat((w+.004-abs(dist))/.008)
    traced=band(.08*(1-green),(.009+.006*b+.005*c+.005*e)*sat(.58+1.25*noise(P,2,35)+.55*y))
    return np.maximum.reduce([traced,band(main,width*sat(.82-y*.66)),band(branch,width*.61)*sat(-main*160),
        band(side,width*.53)*sat((x-.28)*4),band(main+.82*(z+.48)-.5*warp,width*.44)*sat((-.42-z)*22)*sat(-main*-80),
        band(branch-.52*x-.33,.004+.003*c)*sat((-x-.55)*18),band(main-.43*(z-.3)-.7*warp,width*.29)*sat((z-.28)*12),
        band(side-.48*(x-.69)-.9*(z+.17)+warp,width*.27)*sat((x-.62)*15)*sat((-z-.12)*15)])
if __name__=='__main__':
    green=boundary(p)
    np.savez('surface.npz',p=p,T=T,uv=uv,groups=G,cuts=K,pairs=pairs,col=np.stack([veins(p,green),green],1))
    exec(Path('bake.py').read_text())
