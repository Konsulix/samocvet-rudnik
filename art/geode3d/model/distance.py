def boundary(P):
    out=np.ones(len(P))*.08
    bins=np.floor(P*8).astype(int)@[1,32,1024]
    order=np.argsort(bins); ids,starts=np.unique(bins[order],return_index=True)
    A,B=p[E].transpose(1,0,2);D=B-A
    for ix,ind in enumerate(np.split(order,starts[1:])):
        center=(np.floor(P[ind[0]]*8)+.5)/8
        sel=norm((A+B)/2-center)<.19+norm(D)*.5
        if not sel.any():continue
        L=D[sel]; delta=P[ind,None]-A[sel]
        t=sat((delta*L).sum(2)/(L*L).sum(1))
        out[ind]=norm(delta-t[:,:,None]*L).min(1)
    return sat(1-out/.08)
