# Construct each cell interface once in a cube, before deforming the complex.
seeds=np.array([[-.65,-.65,-.62],[.27,-.72,-.51],[-.18,.54,-.74],
 [.84,.03,-.12],[-.38,-.72,.44],[.71,-.54,.70],[-.78,.41,.13],[.12,.54,.69]])
axes=[(1,3),(2,3),(-1,3),(-2,3),(1,2),(1,-2)]
def axis(i):return np.eye(3)[abs(i)-1]*np.sign(i)
box=np.vstack((np.eye(3),-np.eye(3)))
def bisect(i,j):
    n=unit(seeds[j]-seeds[i])
    return n,n@((seeds[i]+seeds[j])/2)
def triangulate(xy):
    # Incremental Delaunay, with collinear perimeter samples.
    pts=np.vstack([xy,[[-100,-100],[100,-100],[0,100]]])
    fs=np.zeros((2*len(pts)+8,3),int);cir=np.zeros_like(fs,float)
    fs[0]=[-3,-2,-1];cir[0]=[0,-25,125**2];n=1
    for k,(x,y) in enumerate(xy):
        a,b,r=cir[:n].T
        ix=np.flatnonzero((a-x)**2+(b-y)**2<r+1e-11)
        rim={}
        for i,j,l in fs[ix].tolist():
            for e in ((i,j),(j,l),(l,i)):
                if e[::-1] in rim:del rim[e[::-1]]
                else:rim[e]=1
        new=np.array(list(rim))
        m=len(new)
        ids=np.r_[ix,n:n+m-len(ix)]
        fs[ids,:2]=new;fs[ids,2]=k
        (a,b),(c,d)=(pts[new]-[x,y]).transpose(1,2,0)
        h=2*(a*d-b*c);u=a*a+b*b;v=c*c+d*d
        X=(d*u-b*v)/h;Y=(a*v-c*u)/h
        cir[ids]=np.stack([X+x,Y+y,X*X+Y*Y],1)
        n+=m-len(ix)
    return fs[:n][(fs[:n]>=0).all(1)]
lookup={};coords=[];outer=[];groups=[];charts=[];cuts=[];pairs=[];edges=set()
def vertex(pt):
    key=tuple(np.round(pt,8))
    if key not in lookup:lookup[key]=len(coords);coords.append(pt)
    return lookup[key]
def panel(i,j):
    skin=j<0
    if skin:
        u,v=map(axis,axes[~j]);normal=np.cross(u,v);base=normal
    else:
        normal,h=bisect(i,j);base=h*normal
        u=unit(np.cross(normal,np.eye(3)[abs(normal).argmin()]));v=np.cross(normal,u)
    basis=np.array([u,v])
    poly=np.array([[-4,-4],[4,-4],[4,4],[-4,4]])@basis+base
    for n,h in [(a,1) for a in box]+[bisect(i,k) for k in range(8) if k not in (i,j)]:
        out=[]
        for a,b in zip(poly,np.roll(poly,-1,axis=0)):
            A=a@n-h;B=b@n-h
            if A<=1e-9:out.append(a)
            if (A>1e-9)!=(B>1e-9):out.append(a+(b-a)*A/(A-B))
        if not out:return
        poly=np.array(out)
    step=.043 if skin else .087
    ids=[]
    for a,b in zip(poly,np.roll(poly,-1,axis=0)):
        onbox=np.any(abs(abs((a+b)/2)-1)<1e-7)
        count=max(1,round(norm(b-a)/(.043 if onbox else .087)))
        line=[vertex(a+(b-a)*l/count) for l in range(count)]+[vertex(b)]
        ids.extend(line[:-1])
        if onbox and not skin:edges.update(zip(line,line[1:]))
    xy=(poly-base)@basis.T
    lo=xy.min(0);hi=xy.max(0)
    grid=np.mgrid[lo[0]:hi[0]:step,lo[1]:hi[1]:step].reshape(2,-1).T
    grid+=rng.uniform(-.26,.26,grid.shape)*step
    for a,b in zip(xy,np.roll(xy,-1,axis=0)):
        t=unit(b-a)
        grid=grid[(grid-a)@[-t[1],t[0]]>.68*step]
    border=len(ids)
    ids.extend(vertex(pt) for pt in grid@basis+base)
    f=triangulate((np.array([coords[k] for k in ids])-base)@basis.T)
    assert len(f)==2*len(ids)-border-2,(i,j,len(f),len(ids),border)
    if skin:
        outer.extend(np.array(ids)[f]);groups.extend([i]*len(f));charts.extend([~j]*len(f))
    else:
        # Peel triangles spanning a cube edge into the panel interior.
        # The two skin lines become nearly collinear on the rounded stone.
        for _ in range(border):
            wings={}
            for t,tri in enumerate(f.tolist()):
                for l in range(3):
                    a,b,c=tri[l],tri[(l+1)%3],tri[(l+2)%3]
                    if a<border and b<border:wings[a,b]=(t,c)
            changed=False
            for (a,b),(t,c) in wings.items():
                if c>=border or (b,a) not in wings:continue
                other,d=wings[b,a]
                if d<border:continue
                f[t]=[c,a,d];f[other]=[c,d,b]
                changed=True
                break
            if not changed:break
        cuts.extend(np.array(ids)[f]);pairs.extend([(i,j)]*len(f))
for i in range(8):
    for j in [*range(-6,0),*range(i+1,8)]:panel(i,j)
q=np.array(coords);E=np.array(sorted(edges));T=np.array(outer);K=np.array(cuts)
print('base',len(T),len(K),flush=True)
