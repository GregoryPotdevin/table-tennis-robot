import json,numpy as np,d9f,trimesh,igl,math
from multiprocessing import Pool
from rejeu import B
NOMS=['foot','bracket','base','ir','feedprox','chute','top','bowl','elbow','basevis','ptfe','fork','sleeve','ringn','frame','front','prox','proxtir','suptir','escsup','headvis','gate']
TETE=NOMS[12:]
def f(a):
    c,Tst,tl2=a; mu,d,ph,pan,tl,_=c; tl=tl if tl2 is None else tl2
    r=d9f.lance(rpm=(4750,)*3,T=6.,ta=.5,Tst=Tst,mur=mu,mub=mu,phase=ph,pan=pan,tilt=tl,every=500,dt=6e-6,REC=.3,de=d-40); s=f'--- mu {mu} d {d} ph {ph:.0f} tilt {tl} Tst {Tst} reculs {[round(float(x[0]),1) for x in r[6]]} tirs {sum(e[1]>.2 for e in r[0])}\n'
    if len(r[6])==0: return s
    te=float(r[6][0][0])-.05; P=r[1][int(te/3e-3)]*1e3; Rh,ph0=d9f.tete(pan,tl); P=[p for p in P if abs(p[0])<60 and -30<p[1]<112 and 30<p[2]<290]; P=sorted(P,key=lambda p:-(p[1]+p[2]*(p[1]>-25)))[:5]
    for p in P:
        L=[]
        for n in NOMS:
            m=M[n]; q=Rh.T@(p-ph0*1e3) if n in TETE else p
            dd,_,cl=igl.signed_distance(np.array([q]),m.vertices.astype(float),m.faces.astype(np.int64),sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[:3]
            if d/2-dd[0]>-.05:
                v=(q-cl[0])/np.linalg.norm(q-cl[0]); v=Rh@v if n in TETE else v; L.append(f'{n} pen {d/2-dd[0]:.2f} pt {np.round(cl[0],1).tolist()} normale {np.round(v,2).tolist()}')
        s+=f'  balle {np.round(p,1).tolist()} : '+(' | '.join(L) or 'rien')+'\n'
    return s
M={n:trimesh.load(d9f.D+n+'.stl') for n in NOMS}
if __name__=='__main__':
    J=[(B[i],1.5,None) for i in(1,3,4,7,8,9)]+[(B[0],.4,None),(B[14],.4,None)]+[(B[i],.4,0) for i in(1,4,7,9)]
    with Pool(4) as q:
        for s in q.imap(f,J): print(s,end='',flush=True)
