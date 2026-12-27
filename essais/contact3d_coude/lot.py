import d10,numpy as np,sys,time
from multiprocessing import Pool
MUS=(.1,.2,.35,.45,.5)
def tirage(graine,n,mus=MUS):
    R=np.random.default_rng(graine); co=[(p,t) for p in(-20,0,20) for t in(-15,0,20)]; L=[]
    for i in range(n):
        p,t=co[i%9] if i%3 else (float(R.uniform(-20,20)),float(R.uniform(-15,20)))
        L.append((mus[i%len(mus)],float(R.choice([40.,40.5])),float(R.uniform(-74,-31)),p,t))
    return L
KW={}
def f(c):
    mu,d,ph,pan,tl=c; a=d10.lance(mu,d,ph,pan,tl,**KW); ev=[]
    for t in a[1]:
        P=a[2][int((t-.05)/3e-3)]*1e3; P=P[P[:,2]>-100]; r=[]
        # maillon chargé le plus loin : dernière balle (dans l'ordre de la file) comprimée par la précédente
        s=np.where(P[:,1]>25,300+P[:,1],np.where(P[:,1]>-6,P[:,2]+50,P[:,1])); P=P[np.argsort(s)]; g=[d-np.linalg.norm(P[i]-P[i+1]) for i in range(len(P)-1)]; h=[i for i in range(len(g)) if g[i]>.12]
        ev.append((round(float(t),1),round(float(a[3][int(t/3e-3)-15:int(t/3e-3)-2].mean()),2),P[h[-1]+1].round(0).tolist() if h else 'entrée'))
    q=a[0][:,0]                                  # deux reculs de suite sans tir entre eux = file arrêtée, même sans effort
    for u,w in zip(a[1][:-1],a[1][1:]):
        if not ((q>u)&(q<w)).any(): ev.append((round(float(w),1),9.99,'SILENCE'))
    n=(a[0][:,0]>.2).sum(); k=240
    z=a[3]>.3; arr=0; r=0
    for x in z:
        r=r+1 if x else 0; arr=max(arr,r)
    return dict(arr=arr*3e-3,c=c,tirs=int(n),ev=ev,p99=float(np.percentile(a[3][k:],99)),v=float(np.median(a[0][1:,1])) if len(a[0])>1 else 0)
def go(L,var={},**k):
    global KW; KW=k; d10.VAR=var; d10.grilles()
    with Pool(4) as q: return q.map(f,L,chunksize=2)
def bilan(A,nom,det=8):
    A=[dict(a,ev=[e for e in a['ev'] if e[1]>.2]) for a in A]; b=[a for a in A if a['ev']]; print(f"{nom}: {len(A)} essais, {len(b)} bloqués ; tirs mini {min(a['tirs'] for a in A)}, moy {np.mean([a['tirs'] for a in A]):.1f} ; p99 couple max {max(a['p99'] for a in A):.2f} ; µ",{m:f"{sum(a['c'][0]==m for a in b)}/{sum(a['c'][0]==m for a in A)}" for m in sorted({a['c'][0] for a in A})},'| à l entrée',sum(a['ev'][0][2]=='entrée' for a in b),flush=True)
    for a in b[:det]: print('   ',[round(x,1) for x in a['c']],a['tirs'],a['ev'][:2])
