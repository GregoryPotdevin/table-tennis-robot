import d9f,numpy as np,sys,time,json,collections
from multiprocessing import Pool
T=6.
def f(c):
    mu,d,ph,pan,tl,REC=c
    r=d9f.lance(rpm=(4750,)*3,T=T,ta=.5,Tst=.4,mur=mu,mub=mu,phase=ph,pan=pan,tilt=tl,every=500,dt=6e-6,REC=REC,de=d-40); Tc=-r[3][:-1]; X=r[1]*1e3
    J=[]
    for t in [float(x[0]) for x in r[6]]:
        P=X[min(int((t-.05)/3e-3),len(X)-2)]; P=P[(abs(P[:,0])<60)&(P[:,1]<112)&(P[:,2]>30)&(P[:,2]<290)]; s=np.where(P[:,1]>25,300+P[:,1],np.where(P[:,1]>-25,P[:,2],-1000)); P=P[np.argsort(-s)]
        ec=d if False else 40.; pen=ec-np.linalg.norm(P[0]-P[1]); J.append(('tete' if pen>.05 and P[0][1]>40 else 'roue',round(t,1),P[0].round(0).tolist(),round(float(pen),2)))
    ts=[float(e[1]) for e in r[0] if e[1]>.2]; k=int(.7/3e-3)
    # reparti : au moins un tir dans les 3 s après chaque recul, si la durée le permet
    ok=all(any(j[1]<x<=j[1]+REC+1.05+1.5 for x in ts) for j in J if j[1]+REC+2.55<T)
    return dict(mu=mu,d=d,ph=round(ph),pan=pan,tilt=tl,REC=REC,tirs=len(ts),J=J,reparti=ok,juge=any(j[1]+REC+2.55<T for j in J),med=float(np.median(Tc[k:])),p99=float(np.percentile(Tc[k:],99)))
def table(A,cle):
    G=collections.defaultdict(list)
    for a in A: G[tuple(a[k] for k in cle)].append(a)
    for k in sorted(G):
        g=G[k]; b=[x for x in g if x['J']]; print(*k,'| essais',len(g),'| blocages roue',sum(x['J'][0][0]=='roue' for x in b),'tête',sum(x['J'][0][0]=='tete' for x in b),'| repartis',sum(x['reparti'] for x in b if x['juge']),'/',sum(x['juge'] for x in b),'| tirs %.1f'%np.mean([x['tirs'] for x in g]),'| couple med %.2f p99 max %.2f'%(np.median([x['med'] for x in g]),max([x['p99'] for x in g if not x['J']] or [0])),flush=True)
if __name__=='__main__':
    out,NP,cas=sys.argv[1],int(sys.argv[2]),sys.argv[3]; R=np.random.default_rng(5); t=time.time(); d9f.lance(T=.001)
    L=eval(cas,{'R':R}); 
    with Pool(NP) as q: A=list(q.imap(f,L,chunksize=1))
    json.dump(A,open(out,'w')); table(A,('REC','tilt','mu')); print('%.0f s'%(time.time()-t))
    for a in A:
        if a['J']: print(a['mu'],a['d'],a['ph'],a['pan'],a['tilt'],a['REC'],a['J'][:2])
