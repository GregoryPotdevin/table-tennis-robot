# tuyau idéal Ø43 (même chemin) au-dessus de z 125, contre les vraies pièces, sites tilt 0
from lot import *; import e8
def h(c):
    d10.grilles=lambda v=None:GI; a=d10.lance(*c,T=8.); return dict(c=c,tirs=len(a[0]),b=any(a[3][int(t/3e-3)-15:int(t/3e-3)-2].mean()>.2 for t in a[1]))
GI=None
if __name__=='__main__':
    L=[(m,D,p,0,0) for m in(.5,.6,.7,.8) for D in(40.,40.5) for p in np.linspace(-72,-33,8)]
    d10.VAR=e8.V; R=d10.grilles()
    for n,G in (('idéal',e8.ideal()),('réel',R)):
        GI=G
        with Pool(4) as q: A=q.map(h,L)
        print(n,{m:f"{sum(a['b'] for a in A if a['c'][0]==m)}/16 tirs {np.mean([a['tirs'] for a in A if a['c'][0]==m]):.0f}" for m in(.5,.6,.7,.8)},flush=True)
