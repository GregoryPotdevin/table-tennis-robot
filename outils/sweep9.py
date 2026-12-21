"""Balayage fin orientation × inclinaison : collisions + jeu minimal entre groupes, v0.5 et v0.6."""
import os, trimesh, numpy as np, glob, math, json, itertools, sys, multiprocessing as mp
from trimesh.transformations import rotation_matrix as R
_PD = os.path.basename(os.environ.get('PARTS', 'parts9'))
V10 = _PD in ('parts10', 'parts10g', 'parts10b')
PAN={'fork','forkr','forkvis','axle','axlevis','horn','hornvis','clippan'} if not V10 else {'fork','forkvis','tiltclamp','axle','axlevis','servo'}
HORN={'horn','horndisc','hornvis'} if V10 else set()
LINK={'link','linkvis'} if V10 else set()
TILT={'servo','srvvis','esc','escsup','escvis','escnut','headvis','frame','front','sleeve','gate','ringn','prox','hub','tyre','clamp','mplate','motor','cliptilt','nfc','nfcclip','proxtir','suptir'} if not V10 else {'esc','escsup','escvis','escnut','headvis','frame','front','sleeve','ringn','prox','hub','tyre','clamp','mplate','motor','shim','proxtir','suptir'}
OKP={frozenset(p) for p in [('axle','sleeve'),('panring','column'),('elbow','column'),('panring','support'),('panring','belt'),('elbow','droptube'),('panring','droptube'),('clippan','fork'),('cliptilt','sleeve'),('axle','fork'),('servo','horn'),('clipfix','support'),('panring','clipfix'),('panring','hall'),('panmotor','fork'),('ptfe','fork'),('panmotor','forkvis'),('hornvis','servo')]}
if V10:
    OKP |= {frozenset(p) for p in [('horn','link'),('horn','linkvis'),('link','sleeve'),('linkvis','sleeve'),('servo','linkvis'),('servo','horndisc'),('hornvis','link')]}
    # ('servo','horn') reste permis : la manivelle tourne autour du bout de la cannelure (même axe) ; jeu au boîtier : ctrl_liaison.py
out={}
_F={}
try:   # libigl (pip install libigl) : distance signée exacte par arbre AABB en C++, ~100x plus rapide que trimesh
    import igl
    def sdist(m,q):   # jeu signé point -> pièce (négatif = pénétration), même convention que -trimesh signed_distance
        # signe par pseudo-normales (exact sur un maillage fermé, O(log n)) ; nombre d'enroulement si le maillage est ouvert
        st=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER   # robuste (les pseudo-normales se trompaient de signe sur des maillages CGAL 2021 : fausse collision de -7,8 mm en CI)
        return igl.signed_distance(q,m.vertices.astype(np.float64),m.faces.astype(np.int64),sign_type=st)[0]
except ImportError:
    def sdist(m,q):   # par paquets de 2000 points : trimesh alloue beaucoup de mémoire par point
        return np.concatenate([-trimesh.proximity.signed_distance(m,q[i:i+2000]) for i in range(0,len(q),2000)])
def jeu(m,q): return round(float(sdist(m,q).min()),6)   # arrondi à 1e-6 : le même résultat (au 0,1 mm) quel que soit le calcul
def _call(job): return _F[job[0]](job[1])   # les fonctions locales ne se transmettent pas aux processus : on passe par leur nom
def _mats(pan, tilt, oz):
    if V10:
        P = R(math.radians(pan), [0, 0, 1], [0, 50.0, 0])
        T = P @ R(math.radians(tilt), [1, 0, 0], [0, 74.0, oz])
        H = P @ R(math.radians(tilt), [1, 0, 0], [0, 68.6, 195.95])
        tr = np.eye(4); tr[1, 3] = 14.0 * (1.0 - math.cos(math.radians(tilt))); tr[2, 3] = -14.0 * math.sin(math.radians(tilt))
        L = P @ tr
        return {'st': np.eye(4), 'pan': P, 'tilt': T, 'horn': H, 'link': L}
    P = R(math.radians(pan), [0, 0, 1], [0, 40, 0])
    T = P @ R(math.radians(tilt), [1, 0, 0], [0, 62, oz])
    return {'st': np.eye(4), 'pan': P, 'tilt': T}
VER_SPEC = ((_PD.replace('parts', 'v'), _PD, 244.0),) if V10 else (('v9', 'parts9', 232),)
for ver,d,oz in VER_SPEC:
    M={f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(os.environ.get('PARTS',d)+'/*.stl') if (V10 or not f.endswith('link_0.stl'))}
    typ=lambda n:n.rsplit('_',1)[0]
    g=lambda n:'horn' if typ(n) in HORN else 'link' if typ(n) in LINK else 'pan' if typ(n) in PAN else 'tilt' if typ(n) in TILT else 'st'
    mov=[n for n in M if g(n)!='st']
    # échantillons de surface des pièces mobiles
    N=int(os.environ.get('SWEEP_N',800)); S={n:np.vstack([M[n].vertices, M[n].sample(N,seed=0)]) for n in mov}   # graine fixe : résultat reproductible
    def pose(pt):   # une pose (orientation, inclinaison) : jeu mini par paire de types ; exécuté en parallèle
        pan,tilt=pt; res={}
        mat=_mats(pan, tilt, oz)
        dm={}
        for b in M:   # une seule requête par pièce b pour toutes les pièces a (l'arbre de b n'est construit qu'une fois)
            Q,K=[],[]
            for a in mov:
                if a==b or g(a)==g(b) or (g(b)!='st' and g(b)<g(a)): continue
                if frozenset((typ(a),typ(b))) in OKP: continue
                pb=(np.linalg.inv(mat[g(b)])@mat[g(a)]@np.c_[S[a],np.ones(len(S[a]))].T).T[:,:3]
                lo,hi=M[b].bounds; sel=((pb>lo-15)&(pb<hi+15)).all(1)
                if sel.any(): Q.append(pb[sel]); K.append(a)
            if not Q: continue
            d=sdist(M[b],np.vstack(Q)); i=0
            for a,q in zip(K,Q): dm[a,b]=round(float(d[i:i+len(q)].min()),6); i+=len(q)
        for a in mov:   # dépouillement dans l'ordre d'origine (a puis b) : même ordre des ex-aequo dans tight
            for b in M:
                if (a,b) not in dm: continue
                dmin=dm[a,b]; k=(typ(a),typ(b))
                if k not in res or dmin<res[k][0]: res[k]=(round(dmin,1),pan,tilt)
        return res
    def affine(item):   # paire à moins de 5 mm : remesurée avec 100 000 points autour de sa pire pose
        (ta,tb),(d0,p0,t0)=item; best=(d0,p0,t0)
        A=[n for n in mov if typ(n)==ta]; B=[n for n in M if typ(n)==tb]
        F={a:np.vstack([M[a].vertices,M[a].sample(100000,seed=1)]) for a in A}   # mêmes points à chaque pose : tirés une fois
        for pan in range(max(-20,p0-5),min(20,p0+5)+1,5):
            for tilt in range(max(-15,t0-5),min(20,t0+5)+1,5):
                mat=_mats(pan, tilt, oz)
                for a in A:
                    pts=F[a]
                    pa=(mat[g(a)]@np.c_[pts,np.ones(len(pts))].T).T[:,:3]
                    for b in B:
                        pb=(np.linalg.inv(mat[g(b)])@np.c_[pa,np.ones(len(pa))].T).T[:,:3]
                        lo,hi=M[b].bounds; sel=((pb>lo-6)&(pb<hi+6)).all(1)
                        if not sel.any(): continue
                        dmin=jeu(M[b],pb[sel])
                        if dmin<best[0]: best=(round(dmin,1),pan,tilt)
        return (ta,tb),best
    # même calcul qu'avant (mêmes poses, mêmes points, mêmes graines), réparti sur tous les cœurs
    _F['pose']=pose; _F['affine']=affine
    with mp.get_context('fork').Pool(int(os.environ.get('SWEEP_JOBS',os.cpu_count() or 1))) as pool:
        clear={}
        for res in pool.map(_call,[('pose',(p,t)) for p in range(-20,21,5) for t in range(-15,21,5)]):
            for k,v in res.items():
                if k not in clear or v[0]<clear[k][0]: clear[k]=v
        for k,v in pool.map(_call,[('affine',kv) for kv in clear.items() if kv[1][0]<=5]):
            if v[0]<clear[k][0]: clear[k]=v
    coll={k for k,v in clear.items() if v[0]<0}
    tight=sorted(clear.items(),key=lambda kv:kv[1][0])[:10]
    out[ver]=dict(poses=9*8,collisions=sorted(map(list,coll)),tight=[[a,b,v[0],v[1],v[2]] for (a,b),v in tight])
    print(ver,'collisions:',sorted(coll)); [print('  ',x) for x in out[ver]['tight']]
json.dump(out,open(os.environ.get('PARTS','parts9').replace('parts','sweep')+'.json','w'))
