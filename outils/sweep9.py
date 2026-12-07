"""Balayage fin orientation × inclinaison : collisions + jeu minimal entre groupes, v0.5 et v0.6."""
import trimesh, numpy as np, glob, math, json, itertools, sys
from trimesh.transformations import rotation_matrix as R
PAN={'fork','axle','servo','esc','clippan'}
TILT={'lever','frame','front','sleeve','gate','ringn','prox','hub','tyre','clamp','mplate','motor','cliptilt'}
OKP={frozenset(p) for p in [('axle','sleeve'),('panring','column'),('elbow','column'),('panring','support'),('panring','belt'),('elbow','droptube'),('panring','droptube'),('clippan','fork'),('cliptilt','sleeve'),('esc','fork'),('axle','fork'),('servo','fork'),('servo','axle'),('clipfix','support'),('panring','clipfix'),('panring','hall'),('lever','axle'),('lever','fork'),('lever','servo'),('panmotor','fork'),('esc','fork')]}
out={}
for ver,d,oz in (('v9','parts9',232),):
    M={f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(d+'/*.stl') if not f.endswith('link_0.stl')}
    typ=lambda n:n.rsplit('_',1)[0]
    g=lambda n:'pan' if typ(n) in PAN else 'tilt' if typ(n) in TILT else 'st'
    mov=[n for n in M if g(n)!='st']
    # échantillons de surface des pièces mobiles
    S={n:np.vstack([M[n].vertices, M[n].sample(800)]) for n in mov}
    clear={}; coll=set()
    for pan in range(-20,21,5):
        for tilt in range(-15,21,5):
            P=R(math.radians(pan),[0,0,1],[0,40,0]); T=P@R(math.radians(tilt),[1,0,0],[0,62,oz])
            mat={'st':np.eye(4),'pan':P,'tilt':T}
            for a in mov:
                pa=(mat[g(a)]@np.c_[S[a],np.ones(len(S[a]))].T).T[:,:3]
                for b in M:
                    if a==b or g(a)==g(b) or (g(b)!='st' and g(b)<g(a)): continue
                    if frozenset((typ(a),typ(b))) in OKP: continue
                    inv=np.linalg.inv(mat[g(b)]); pb=(inv@np.c_[pa,np.ones(len(pa))].T).T[:,:3]
                    lo,hi=M[b].bounds; sel=((pb>lo-15)&(pb<hi+15)).all(1)
                    if not sel.any(): continue
                    sd=trimesh.proximity.signed_distance(M[b],pb[sel]); dmin=-float(sd.max())
                    k=(typ(a),typ(b))
                    if k not in clear or dmin<clear[k][0]: clear[k]=(round(dmin,1),pan,tilt)
                    if dmin<0: coll.add(k)
    tight=sorted(clear.items(),key=lambda kv:kv[1][0])[:10]
    out[ver]=dict(poses=9*8,collisions=sorted(map(list,coll)),tight=[[a,b,v[0],v[1],v[2]] for (a,b),v in tight])
    print(ver,'collisions:',sorted(coll)); [print('  ',x) for x in out[ver]['tight']]
json.dump(out,open('sweep9.json','w'))
