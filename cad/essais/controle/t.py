import sys,time
from inv import *
from multiprocessing import Pool
def f(j):
    nom,md,kw,ph=j; kw={**dict(N=3,H=365.,kr=2e3,T=9.,klip=340.,lip=3.4,mu=.2,nb=5),**kw}; mu=kw.pop('mu')
    r=run(dict(mode=md),arm=inv(30.,55.,4.,17),mu=mu,mub=min(mu,.3),phase=ph,seed=ph,rh=14.,zh=42.,**kw)
    return nom,float((r['out']>3).sum()/(kw['T']-3)),r['nst'],float(np.percentile(r['tr'][:,2],99)),float(np.median(np.maximum(r['tr'][:,2],0))),r['perdu'],math.degrees(r['phm']),r['nstack']
def go(J,np_=3):
    t=time.time(); R={}
    with Pool(np_) as p:
        for nom,*x in p.imap(f,J): R.setdefault(nom,[]).append(x)
    for k,v in R.items(): print(f"{k:38s} b/s",[round(x[0],1) for x in v],'bloc',[x[1] for x in v],'p99',[round(x[2],2) for x in v],'méd',[round(x[3],2) for x in v],'perdues',[x[4] for x in v],'lang°',round(max(x[5] for x in v)),'pile',v[0][6],flush=True)
    print(round(time.time()-t),'s')
if __name__=='__main__':
    P=(5,40,75); q=sys.argv[1]
    f(('x','b',dict(T=.05),0))
    if q=='A': go([(f'dessus mu{mu} D{D}','b',dict(mu=mu,D=D),p) for mu in(.1,.2,.35,.5) for D in(40.,40.5) for p in P])
    if q=='B':
        J=[('sans languette mu.2','b',dict(klip=0.),p) for p in P]+[('sans languette mu.35','b',dict(klip=0.,mu=.35),p) for p in P]
        J+=[('languette ferme mu.35','b',dict(klip=590.,lip=4.2,mu=.35),p) for p in P]
        J+=[(f'tete {F}N mu.2','b',dict(Fh=F),p) for F in(1.,3.,10.) for p in P]
        J+=[(f'gouttiere mu{m}','g',dict(mu=m),p) for m in(.1,.2,.35,.5) for p in P]
        J+=[(f'bras kr{k:.0f} mu.35','b',dict(kr=k,mu=.35),p) for k in(1e3,5e3) for p in P]
        go([j for j in J if len(sys.argv)<3 or sys.argv[2] in j[0]])
    if q=='C': go([(f'dessus mu{mu} T20','b',dict(mu=mu,T=20.,D=D),p) for mu,D in((.25,40.),(.35,40.5),(.42,40.)) for p in P]+[(f'{cps} b/s mu.35','b',dict(mu=.35,cps=cps),p) for cps in(1.,1.5) for p in P]+[('arriere','b',dict(cps=-2.),p) for p in P])
