import trimesh, numpy as np, glob, json, math, sys
from trimesh.transformations import rotation_matrix as R
sys.argv=['x']; exec(open('cables.py').read().split('# ---------------- maillages')[0])
PAN={'panring','elbow','fork','axle','servo','esc','clippan'}
TILT={'frame','front','sleeve','gate','ringn','prox','proxtir','suptir','hub','tyre','clamp','mplate','motor','cliptilt','nfc','nfcclip'}
SKIP={'clip','grommet','clipfix','clippan','cliptilt','eplate','gate'}
J=json.load(open('site/cables.json'))
def load(d): return {f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(d+'/*.stl')}
def grp(n): t=n.rsplit('_',1)[0]; return 'pan' if t in PAN else 'tilt' if t in TILT else 'st'
import os
ONLY=os.environ.get('ONLY')
def hits(pts, r, meshes, mats, ends=12):
    pts=np.asarray(pts); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))])
    keep=(L>ends)&(L<L[-1]-ends); P=pts[keep]; bad=[]
    if not len(P): return bad
    for n,m in meshes.items():
        if n.rsplit('_',1)[0] in SKIP: continue
        T=mats[grp(n)]; Pl=(np.linalg.inv(T)@np.c_[P,np.ones(len(P))].T).T[:,:3]
        lo,hi=m.bounds; sel=((Pl>lo-r-2)&(Pl<hi+r+2)).all(1)
        if not sel.any(): continue
        sd=trimesh.proximity.signed_distance(m,Pl[sel])
        k=sd>-(r*0.8)
        if k.any(): bad.append((n,int(k.sum()),round(float(-sd.max()),1)))
    return bad
for ver,d,oz in (('v5','parts',272),('v6','parts6',200),('v7','parts7',272),('v8','parts8',272),('v9','parts9',232)):
    if ONLY and ver!=ONLY: continue
    if ver=='v9':
        PAN={'fork','forkr','forkvis','axle','axlevis','horn','hornvis','clippan'}; TILT=TILT|{'servo','srvvis','esc','escsup','escvis','escnut','headvis'}   # v0.9 : l'ESC et son support basculent avec la tête; SKIP=SKIP|{'cover'} if False else SKIP
    M=load(d); res={}; C0=[0,40,0] if ver=='v9' else [0,0,0]; pm=20 if ver=='v9' else 40
    for pan in (-pm,0,pm):
        for tilt in (-15,0,20):
            Pm=R(math.radians(pan),[0,0,1],C0); Tm=Pm@R(math.radians(tilt),[1,0,0],[0,62,oz])
            mats={'st':np.eye(4),'pan':Pm,'tilt':Tm}
            for c in J[ver]['cables']:
                if c['g']=='st' and (pan,tilt)!=(0,0):
                    # câbles fixes : seulement contre les pièces mobiles aux autres poses
                    mm={n:m for n,m in M.items() if grp(n)!='st'}
                else: mm=M
                pts=np.array(c['pts']); pts=(mats[c['g']]@np.c_[pts,np.ones(len(pts))].T).T[:,:3]
                b=hits(pts,c['r'],mm,mats)
                if b: res.setdefault(c['id'],set()).update((x[0],x[2]) for x in b)
            lp=J[ver]['loop']; pa=lp['pan']; ti=lp['tilt']
            for nm,pts in (('boucle_orientation',loop_pan(math.radians(pan),pa['A'],pa['R'],C0=pa.get('C',[0,0]),rad=pa.get('rad',70))),('boucle_inclinaison',loop_tilt(math.radians(pan),math.radians(tilt),ti['P1'],ti['P2'],ti['oz'],ti['sag'],pa.get('C',[0,0])))):
                b=hits(pts,3.6 if 'orient' in nm else 2.6,M,mats)
                if b: res.setdefault(nm+f' p{pan} t{tilt}',set()).update((x[0],x[2]) for x in b)
    print(ver, 'OK' if not res else '')
    for k,v in res.items(): print('  ',k,sorted(v))
