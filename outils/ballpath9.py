import os,trimesh,numpy as np,math,glob
from trimesh.transformations import rotation_matrix as R
_PD=os.path.basename(os.environ.get('PARTS','parts9'))
V10=_PD in ('parts10','parts10g','parts10b')
PAN={'fork','forkr','forkvis','axle','axlevis','horn','hornvis'} if not V10 else {'fork','forkvis','tiltclamp','axle','axlevis','servo','horn','horndisc','hornvis','link','linkvis'}
SKIP={'tyre','hub','clamp','crank','plate','star','link','gate','clip'}
M={f.split('/')[-1][:-4]:trimesh.load(f) for f in glob.glob(os.environ.get('PARTS','parts9')+'/*.stl')}
typ=lambda n:n.rsplit('_',1)[0]
TILT={'servo','srvvis','esc','escsup','escvis','escnut','headvis','frame','front','sleeve','ringn','prox','mplate','motor','nfc','nfcclip','proxtir','suptir'} if not V10 else {'esc','escsup','escvis','escnut','headvis','frame','front','sleeve','ringn','prox','mplate','motor','proxtir','suptir'}
if V10:
    z0_col = -120.0 if _PD in ('parts10g','parts10b') else 45.5
    fixed=[(0,0,z) for z in np.arange(z0_col,202,4)]+[(0,42-42*math.cos(math.radians(a)),202+42*math.sin(math.radians(a))) for a in range(0,85,3)]
else:
    fixed=[(0,0,z) for z in np.arange(45.5,182,4)]+[(0,50-50*math.cos(math.radians(a)),182+50*math.sin(math.radians(a))) for a in range(0,77,3)]
for pan in (-20,0,20):
  for tilt in (-15,0,20):
    if V10:
      P=R(math.radians(pan),[0,0,1],[0,50,0]); T=P@R(math.radians(tilt),[1,0,0],[0,74,244])
      head=[(T@[0,y,244,1])[:3] for y in np.arange(60,185,3)]
    else:
      P=R(math.radians(pan),[0,0,1],[0,40,0]); T=P@R(math.radians(tilt),[1,0,0],[0,62,232])
      head=[(T@[0,y,232,1])[:3] for y in np.arange(52,215,3)]
    a=np.array(fixed[-1]); b=head[0]; trans=[a+(b-a)*t for t in np.linspace(0,1,8)]
    pts=np.array(fixed+trans+head)
    worst=(99,None)
    for n,m in M.items():
        if typ(n) in SKIP: continue
        mat=P if typ(n) in PAN else T if typ(n) in TILT else np.eye(4)
        mm=m.copy(); mm.apply_transform(mat)
        lo,hi=mm.bounds; sel=((pts>lo-25)&(pts<hi+25)).all(1)
        if not sel.any(): continue
        d=-trimesh.proximity.signed_distance(mm,pts[sel]).max()   # distance centre balle -> pièce
        if d-20<worst[0]: worst=(round(float(d-20),1),n)
    print(pan,tilt,'jeu mini balle',worst)
