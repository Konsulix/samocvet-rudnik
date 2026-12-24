"""(23.12) reads what tests/arc_*.gd printed. usage: arc_report.py prices|pack|levels|shapes|k <dir with txt> [out]"""
import sys,json,glob,collections as C,statistics as S,math
def rd(d,tag): return [json.loads(l[len(tag)+1:]) for f in sorted(glob.glob(d+'/*.txt')) for l in open(f,encoding='utf8',errors='ignore') if l.startswith(tag+' {')]
def won(r,k=1.0): return bool(r['w']) and r['u']<=round(r['g']*k)
mean=lambda x:sum(x)/max(1,len(x))
def pf(d):
    P=rd(d,'PR'); W={}
    by=C.defaultdict(list)
    for p in P:
        if p['leg']: continue
        by['skull' if p['sk'] and p['astra'] else p['sid']].append(p)
    for s,v in by.items():
        base=[(p['t'] if p['t']>=0 else p['r']) for p in v]
        if len(v)>=5: W[s]=round(sum(p['p'] for p in v)/max(1,sum(base)),3)
    return P,by,W
c,d=sys.argv[1:3]
if c=='prices':
    P,by,W=pf(d)
    for a in range(5):
        q=[p for p in P if p['a']==a and not p['leg']]
        if q: print('mine',a,'n',len(q),'rolled %.0f built %.0f'%(mean([p['r'] for p in q]),mean([p['p'] for p in q])),'median built',S.median([p['p'] for p in q]),'legend',[(p['r'],p['p']) for p in P if p['a']==a and p['leg']][:4])
    for s,v in sorted(by.items(),key=lambda x:(x[1][0]['a'],x[0])): print('  %d %-14s n %3d rolled %5.0f table %5.0f built %5.0f  k %s'%(v[0]['a'],s,len(v),mean([p['r'] for p in v]),mean([p['t'] for p in v]),mean([p['p'] for p in v]),W.get(s)))
if c=='pack':
    P,by,W=pf(d+'/pr')
    with open(sys.argv[3],'w',encoding='utf8') as o:
        o.write('WF '+json.dumps(W)+'\n')
        if len(sys.argv)>4: o.write('BOSS '+sys.argv[4]+'\n')
        for r in [r for r in rd(d+'/lv','ROW') if not r.get('picked')]: o.write('ROW '+json.dumps(r)+'\n')
if c=='levels':
    R=rd(d,'ROW')
    for key in sorted({(r['sl'],r['gi']) for r in R}):
        print('sloppy %s gifts %s'%key)
        for a in range(5):
            line='  mine %d'%a
            for b in ['easy','normal','hard','super']:
                q=[r for r in R if (r['sl'],r['gi'])==key and r['a']==a and r['b']==b]
                if q: line+=' | %s %3.0f%% (n %d, moves %.0f, near miss<=5 %.0f%%)'%(b,100*mean([won(r) for r in q]),len(q),mean([r['g'] for r in q]),100*mean([not won(r) and r['w'] and r['u']<=r['g']+5 for r in q]))
            q=[r for r in R if (r['sl'],r['gi'])==key and r['a']==a and won(r)]
            if q: print(line,'| fe %.1f ore %.1f'%(mean([r['fe'] for r in q]),mean([r['ore'] for r in q])))
    base=[r for r in R if r['sl']==0 and r['gi']==0]
    print('by depth: win% (n)')
    for a in range(5): print('  mine',a,' '.join('%d:%.0f(%d)'%(dl,100*mean([won(r) for r in base if r['a']==a and r['dl']==dl]),len([1 for r in base if r['a']==a and r['dl']==dl])) for dl in range(9)))
    print('by feature (mines 1-4)')
    fs=C.defaultdict(list)
    for r in base:
        if r['a']: fs[(r['a'],'+'.join(r['f']) or '-')].append(r)
    for k,q in sorted(fs.items()):
        if len(q)>=8: print('  ',k,'n',len(q),'win %.0f%%'%(100*mean([won(r) for r in q])),'need/given %.2f'%S.median([r['u']/r['g'] for r in q]))
if c=='shapes':
    # moves a shape needs over the generator's own reckoning, against the mean of its mine, beat, gifts and player; with a
    # third argument (dir of arc_counts) the obstacles' share (FIX) is taken out first where the counts are known
    K=dict(easy=1.55,normal=1.32,hard=1.02,super=.8)
    R=rd(d,'ROW'); key=lambda r:(r['a'],r['b'],r['gi'],r['sl'])
    for r in R: r['x']=min(r['u'],2.5*r['g'])-r['g']/K[r['b']]
    m=C.defaultdict(list)
    for r in R:
        if not r.get('picked'): m[key(r)].append(r)
    for name,A_ in [('Old Adit',[0]),('mines 1-4',[1,2,3,4]),('all',range(5))]:
        by=C.defaultdict(list)
        for r in R:
            if r['a'] in A_ and key(r) in m: by[r['sh']].append(r)
        print(name); out=[]
        for s,q in by.items():
            if len(q)<12: continue
            w=mean([won(r) for r in q]); e=mean([mean([won(z) for z in m[key(r)]]) for r in q])
            x=[r['x']-mean([z['x'] for z in m[key(r)]]) for r in q]
            out.append((S.mean(x),s,len(q),w,e,S.pstdev(x)/math.sqrt(len(q))))
        for o in sorted(out,reverse=True): print('  %-10s n %3d win %3.0f%% expected %3.0f%% (%+.0f) | moves short %+.1f ±%.1f'%(o[1],o[2],100*o[3],100*o[4],100*(o[3]-o[4]),o[0],o[5]))
if c=='k':
    R=[r for r in rd(d,'ROW') if r['sl']==0 and r['gi']==0]
    for b in ['easy','normal','hard','super']:
        for a in range(5):
            q=[r for r in R if r['b']==b and r['a']==a]
            print(b,a,len(q),' '.join('x%.2f:%.0f%%'%(k,100*mean([won(r,k) for r in q])) for k in [.8,.85,.9,.95,1,1.05,1.1,1.15,1.2]))
if c=='boss':
    # the fights print a table row "hp N | 0 | win% | boards | hp left | moves"
    import re
    B=C.defaultdict(list)
    for f in glob.glob(d+'/*.txt'):
        t=open(f,encoding='utf8',errors='ignore').read()
        n=re.search(r'^(.+?): hp',t,re.M); m=re.search(r'^hp (\d+) \| 0 \| (\d+) \| ([\d/]+) \| (\d+) \| ([\d.]+)',t,re.M)
        if m: B[n[1]].append((round(int(m[2])*sum(map(int,m[3].split('/')))/100),sum(map(int,m[3].split('/'))),m[3],int(m[4]),float(m[5])))
    for k,v in B.items():
        w=sum(x[0] for x in v); n=sum(x[1] for x in v)
        print(k,'won %d of %d = %.0f%%'%(w,n,100*w/n),'boards reached',[sum(int(x[2].split('/')[i]) for x in v) for i in range(len(v[0][2].split('/')))],'moves when won %.0f'%(sum(x[0]*x[4] for x in v)/max(1,w)),'hp left when lost %.0f'%(sum((x[1]-x[0])*x[3] for x in v)/max(1,n-w)))
if c=='career':
    X=rd(d,'ARC')
    for who in ['sell','coll','keep']:
        for a in range(5):
            q=[x for x in X if x['who']==who and x['a']==a]
            if not q: continue
            f=lambda k:mean([x.get(k,0) for x in q])
            w=lambda k:mean([x['wait'][k] for x in q])
            t=[z for x in q for z in x['tries']]
            print('%s mine %d (n %d): wins %.0f (%d-%d) levels %.0f moves %.0f fights %.1f | waits ore %.0f iron %.0f coins %.0f | start %.0f boss %.0f bag %.0f (%.0f stones) | drills %.0f'%(who,a,len(q),f('wins'),min(x['wins'] for x in q),max(x['wins'] for x in q),f('levels'),f('moves'),f('fights'),w('ore'),w('iron'),w('coins'),f('start'),f('end'),f('bag'),f('bag_n'),f('out_drill')))
            print('     in: '+' '.join('%s %.0f'%(k,f('in_'+k)) for k in ['pay','finds','dupes','legend','award','awards','chest','oresale','hoard','boss'] if f('in_'+k)),'| finds n %.0f own %.1f x %.0f guest %.1f x %.0f legend %.2f x %.0f clear share %.0f%%'%(f('finds'),f('n_own'),f('v_own')/max(.01,f('n_own')),f('n_guest'),f('v_guest')/max(.01,f('n_guest')),f('n_leg'),f('v_leg')/max(.01,f('n_leg')),100*f('v_clear')/max(1,f('v_own')+f('v_guest')+f('v_leg'))),'| a level >=4 tries %.1f per run, worst %.0f'%(sum(z>=4 for z in t)/len(q),mean([max(x['tries']) for x in q])))
        q=[x for x in X if x['who']==who]
        S_=len({x['seed'] for x in q})
        if S_: print('  %s whole arc: wins %.0f levels %.0f moves %.0f'%(who,sum(x['wins'] for x in q)/S_,sum(x['levels'] for x in q)/S_,sum(x['moves'] for x in q)/S_))
if c=='fit':
    import numpy as np
    R={(r['a'],r['s']):r for r in rd(d+'/lv','ROW') if r['sl']==0 and r['gi']==0}
    N={(r['a'],r['s']):r['c'] for r in rd(sys.argv[3],'CNT')}
    K=dict(easy=1.55,normal=1.32,hard=1.02,super=.8)
    for name,A_ in [('all',range(5)),('mines 0-3',range(4)),('Proval',[4])]:
        Q=[(R[k],N[k]) for k in R if k in N and k[0] in A_]
        ks=sorted({x for _,c_ in Q for x in c_}); ks=[x for x in ks if sum(x in c_ for _,c_ in Q)>=12]
        # what the need is over the generator's own (given / k), by each thing on the board
        y=np.array([min(r['u'],2.5*r['g'])-r['g']/K[r['b']] for r,_ in Q]); M=np.array([[1.]+[float(c_.get(x,0)) for x in ks] for _,c_ in Q])
        b,_,_,_=np.linalg.lstsq(M,y,rcond=None); e=y-M@b; cov=np.linalg.inv(M.T@M)*e.var()
        print(name,len(Q),'const %.1f'%b[0],' '.join('%s %+.2f±%.2f(n%d,avg%.0f)'%(k,b[i+1],cov[i+1][i+1]**.5,sum(k in c_ for _,c_ in Q),mean([c_[k] for _,c_ in Q if k in c_])) for i,k in enumerate(ks)))
if c=='whatif':
    # the moves given with new prices of obstacles and shapes: win % before and after; writes the rows with the new moves
    K=dict(easy=1.55,normal=1.32,hard=1.02,super=.8); F=json.loads(sys.argv[4]); SH=json.loads(sys.argv[5])
    N={(r['a'],r['s']):r['c'] for r in rd(sys.argv[3],'CNT')}
    P,by,W=pf(d+'/pr'); Q=rd(d+'/lv','ROW')
    adj=C.defaultdict(list)
    for r in Q:
        c_=N.get((r['a'],r['s'])) if r['gi']==0 and r['sl']==0 else None
        r['g0']=r['g']
        if c_ is not None:
            dx=sum(F.get(k,0)*v for k,v in c_.items())+SH.get(r['sh'],0); r['g']=min(34,round(r['g']+dx*K[r['b']])); adj[(r['a'],r['b'])].append(r['g']-r['g0'])
    for r in Q:   # (rows with gifts or careless: the mean of their mine and beat)
        if not(r['gi']==0 and r['sl']==0): r['g']=min(34,r['g']+round(mean(adj[(r['a'],r['b'])])))
    for a in range(5):
        print('mine',a,' | '.join('%s %.0f%%->%.0f%% (moves %.0f->%.0f)'%(b,100*mean([bool(r['w']) and r['u']<=r['g0'] for r in q]),100*mean([won(r) for r in q]),mean([r['g0'] for r in q]),mean([r['g'] for r in q])) for b in K for q in [[r for r in Q if r['a']==a and r['b']==b and r['gi']==0 and r['sl']==0 and not r.get('picked')]]))
    if len(sys.argv)>6:
        with open(sys.argv[6],'w',encoding='utf8') as o:
            o.write('WF '+json.dumps(W)+'\nBOSS '+sys.argv[7]+'\n')
            for r in [r for r in Q if not r.get('picked')]: o.write('ROW '+json.dumps(r)+'\n')
if c=='depths':
    X=rd(d,'ARC')
    for who in ['sell','coll']:
        for a in range(5):
            p=C.defaultdict(lambda:[0,0,0,0])
            for x in X:
                if x['who']==who and x['a']==a:
                    for k,v in x['per'].items(): p[int(k)]=[i+j for i,j in zip(p[int(k)],v)]
            n=len([1 for x in X if x['who']==who and x['a']==a])
            if p: print(who,a,' '.join('%dm: wins %.0f fe %.0f ore %.0f coins %.0f |'%(50*(k+1),v[0]/n,v[1]/v[0],v[2]/v[0],v[3]/v[0]) for k,v in sorted(p.items())))
