import json,sys,numpy as np,d9f,collections
from multiprocessing import Pool
src=open('lot2.py').read()
A=json.load(open('T1.json')); R=np.random.default_rng(5)
L=[(m,D,R.uniform(-74,-31),0,tl,.3) for tl in(0,5,10,15,20) for m in(.2,.35,.45,.5) for D in(40.,40.5)]
B=[c for c,a in zip(L,A) if a['J']]
def f(a):
    c,Tst,REC=a; mu,d,ph,pan,tl,_=c
    r=d9f.lance(rpm=(4750,)*3,T=6.,ta=.5,Tst=Tst,mur=mu,mub=mu,phase=ph,pan=pan,tilt=tl,every=500,dt=6e-6,REC=REC,de=d-40)
    ts=[float(e[1]) for e in r[0] if e[1]>.2]
    return dict(Tst=Tst,REC=REC,mu=mu,d=d,ph=round(ph),tilt=tl,tirs=len(ts),reculs=[round(float(x[0]),1) for x in r[6]],cmax=round(float(np.percentile(-r[3][120:-1],99.5)),2),fb=round(float(r[4].max()),1))
if __name__=='__main__':
    J=[(c,T,Re) for T,Re in((1.5,.3),(1.5,.6),(.4,.6)) for c in B]
    with Pool(4) as q: O=[]; 
    with Pool(4) as q:
        for o in q.imap(f,J): O.append(o); print(*o.values(),flush=True)
    json.dump(O,open('rejeu.json','w'))
    for k in((1.5,.3),(1.5,.6),(.4,.6)):
        g=[o for o in O if (o['Tst'],o['REC'])==k]; print('Tst,REC',k,'essais',len(g),'avec recul',sum(bool(o['reculs']) for o in g),'tirs moy %.1f'%np.mean([o['tirs'] for o in g]),'couple max',max(o['cmax'] for o in g),'force balle max',max(o['fb'] for o in g))
