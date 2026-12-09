"""Balayage fin orientation × inclinaison : collisions + jeu minimal entre groupes, v0.5 et v0.6."""
import os, trimesh, numpy as np, glob, math, json, itertools, sys
from trimesh.transformations import rotation_matrix as R
PAN={'fork','axle','servo','horn','clippan'}
TILT={'esc','escsup','escvis','lever','frame','front','sleeve','gate','ringn','prox','hub','tyre','clamp','mplate','motor','cliptilt','nfc','nfcclip'}
OKP={frozenset(p) for p in [('axle','sleeve'),('panring','column'),('elbow','column'),('panring','support'),('panring','belt'),('elbow','droptube'),('panring','droptube'),('clippan','fork'),('cliptilt','sleeve'),('axle','fork'),('servo','fork'),('servo','axle'),('clipfix','support'),('panring','clipfix'),('panring','hall'),('lever','axle'),('lever','fork'),('lever','servo'),('panmotor','fork'),('ptfe','fork')]}   # bande PTFE du patin : 0,5 mm sous l'arc d'appui de l'étrier, voulu (patin anti-basculement)
out={}
for ver,d,oz in (('v9','parts9',232),):
    M={f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(os.environ.get('PARTS',d)+'/*.stl') if not f.endswith('link_0.stl')}
    typ=lambda n:n.rsplit('_',1)[0]
    g=lambda n:'pan' if typ(n) in PAN else 'tilt' if typ(n) in TILT else 'st'
    mov=[n for n in M if g(n)!='st']
    # échantillons de surface des pièces mobiles
    N=int(os.environ.get('SWEEP_N',800)); S={n:np.vstack([M[n].vertices, M[n].sample(N,seed=0)]) for n in mov}   # graine fixe : résultat reproductible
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
    # affinage : les paires à moins de 5 mm sont remesurées avec 100 000 points autour de leur pire pose
    for (ta,tb),(d0,p0,t0) in list(clear.items()):
        if d0>5: continue
        A=[n for n in mov if typ(n)==ta]; B=[n for n in M if typ(n)==tb]
        for pan in range(max(-20,p0-5),min(20,p0+5)+1,5):
            for tilt in range(max(-15,t0-5),min(20,t0+5)+1,5):
                P=R(math.radians(pan),[0,0,1],[0,40,0]); T=P@R(math.radians(tilt),[1,0,0],[0,62,oz])
                mat={'st':np.eye(4),'pan':P,'tilt':T}
                for a in A:
                    pts=np.vstack([M[a].vertices,M[a].sample(100000,seed=1)])
                    pa=(mat[g(a)]@np.c_[pts,np.ones(len(pts))].T).T[:,:3]
                    for b in B:
                        pb=(np.linalg.inv(mat[g(b)])@np.c_[pa,np.ones(len(pa))].T).T[:,:3]
                        lo,hi=M[b].bounds; sel=((pb>lo-6)&(pb<hi+6)).all(1)
                        if not sel.any(): continue
                        q=pb[sel]; dmin=-max(float(trimesh.proximity.signed_distance(M[b],q[i:i+5000]).max()) for i in range(0,len(q),5000))
                        if dmin<clear[(ta,tb)][0]: clear[(ta,tb)]=(round(dmin,1),pan,tilt)
                        if dmin<0: coll.add((ta,tb))
    tight=sorted(clear.items(),key=lambda kv:kv[1][0])[:10]
    out[ver]=dict(poses=9*8,collisions=sorted(map(list,coll)),tight=[[a,b,v[0],v[1],v[2]] for (a,b),v in tight])
    print(ver,'collisions:',sorted(coll)); [print('  ',x) for x in out[ver]['tight']]
json.dump(out,open(os.environ.get('PARTS','parts9').replace('parts','sweep')+'.json','w'))
