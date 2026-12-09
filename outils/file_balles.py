"""File de balles dans la goulotte v0.9 : position de la balle du trou, file pleine au repos.
Minimum d'énergie potentielle (gravité sans frottement) = cas le plus BAS pour la balle du trou (pire cas).
Usage : cd outils && python3 file_balles.py"""
import numpy as np, sys
def segs(CH):
    P=[np.array(p,float) for p in CH]   # CH du haut vers la chambre
    S=[(np.array([0,-81,CH[0][2]]),np.array([0,-81,400.]),22)]  # chute verticale Ø44 (ouverture de goulotte5 + trou du seau)
    S+=[(P[i],P[i+1],22) for i in range(len(P)-1)]
    S+=[(np.array([0,-35,45.]),np.array([0,-5,45.]),21.5)]        # perçage Ø43 de la chambre
    return S
def proj_seg(p,a,b):
    ab=b-a; t=np.clip(np.dot(p-a,ab)/np.dot(ab,ab),0,1); return a+t*ab
def project(p,S,r):
    best=None
    for a,b,R in S:
        q=proj_seg(p,a,b); v=p-q; d=np.linalg.norm(v); rf=R-r
        if d<=rf: return p
        c=q+v/d*rf; dd=np.linalg.norm(c-p)
        if best is None or dd<best[0]: best=(dd,c)
    return best[1]
def settle(CH,D,N=6,it=20000):
    r=D/2; S=segs(CH); c0=np.array([0,0,45.])
    # init : le long de l'axe
    path=[c0]+[np.array(p,float) for p in CH[::-1]]+[np.array([0,-81,400.])]
    pts=np.concatenate([np.linspace(path[i],path[i+1],400,endpoint=False) for i in range(len(path)-1)])
    C=[c0]; i=0
    while len(C)<N+1:
        d=np.linalg.norm(pts[i:]-C[-1],axis=1); j=np.argmax(d>=D+0.5); i+=j; C.append(pts[i].copy())
    C=np.array(C)
    for k in range(it):
        C[1:,2]-=0.02
        for _ in range(3):
            for a in range(len(C)-1):
                v=C[a+1]-C[a]; d=np.linalg.norm(v)
                if d<D:
                    corr=(D-d)*v/d
                    if a==0: C[1]+=corr
                    else: C[a]-=corr/2; C[a+1]+=corr/2
            for a in range(1,len(C)): C[a]=project(C[a],S,r)
    return C
if __name__=='__main__':
    for nom,CH in (('avant 10/12',[[0,-81,77],[0,-48,58],[0,-16,48]]),('retouchée 10/12',[[0,-81,96],[0,-48,66],[0,-16,48]])):
        for D in (40,40.5):
            C=settle(CH,D)
            print(nom, 'balle', D, ': centre de la balle du trou z = %.1f (haut de la paroi des alvéoles : 117,5)' % C[3][2], [(round(float(p[1]),1), round(float(p[2]),1)) for p in C])
