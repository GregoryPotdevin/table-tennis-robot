"""crible.py nom graine n T piece1 -D.. [+ piece2 -D..] : exporte la variante, ctrl_montee, 3D"""
import sys,os,subprocess,time,hashlib,math,shutil
W=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','outils'); C=os.environ.get('CRIBLE','/tmp/crible')
os.makedirs(C,exist_ok=True); nom,g,n,T=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),float(sys.argv[4]); D=f'{C}/{nom}'; os.makedirs(D,exist_ok=True)
if not os.path.exists(C+'/base'): shutil.copytree(W+'/parts9',C+'/base')
ps=[]
for q in ' '.join(sys.argv[5:]).split('+'):
    q=q.split()
    if not q: continue
    a=[]
    for x in q[1:]: a+=['-D',x]
    ps.append(q[0])
    r=subprocess.run(['openscad','-q','-o',f'{D}/{q[0]}_0.stl','-D',f'which="{q[0]}"',*a,W+'/../cad/assemblage/ex9.scad'],capture_output=True,text=True)
    if r.returncode: sys.exit(r.stderr[-500:])
for f in os.listdir(C+'/base'):
    if f.endswith('.stl') and not os.path.exists(f'{D}/{f}'): os.symlink(f'{C}/base/{f}',f'{D}/{f}')
print('##',nom,' '.join(sys.argv[5:]),flush=True)
if '2D' in os.environ.get('Q','2D3D'): print(subprocess.run(['python3','ctrl_montee.py'],cwd=W,env={**os.environ,'PARTS':D},capture_output=True,text=True).stdout.replace('roue à 4 bras','')[:900],flush=True)
if n<2 or '3D' not in os.environ.get('Q','2D3D'): sys.exit()
os.environ['PARTS']=D; os.environ['NUMBA_CACHE_DIR']=C+'/nb'; sys.argv=sys.argv[:1]; sys.path.insert(0,W)
import ctrl_file3d as K, numpy as np
from multiprocessing import Pool
def gr(i):
    h=hashlib.md5(); [h.update(open(f'{D}/{p}_0.stl','rb').read()) for p in K.GR[i][0] if os.path.exists(f'{D}/{p}_0.stl')]; f=f'{C}/g_{i}_{h.hexdigest()[:12]}.npy'
    if not os.path.exists(f): np.save(f,K.grille((K.GR[i],None)))
    return np.load(f)
def diag(a):
    """position au blocage : balles proches du pied, contacts"""
    k,(mu,d,ph,pan,tilt),T,tb=a; R,p=K.tete(pan,tilt); X=np.array([K.chemin((d+.4)*i) for i in range(6)][::-1]+[K.pose(K.G[1],K.O[1],d/2,0,-4.5,45),(0,-42,63),(0,-81,105)]+[(0,0,-5000.)]*2,float)/1e3
    t,r,X,Cc,th=K.file3d.sim(*K.G,K.O,d/2e3,X,tb-.02,6e-6,mu,.7,R,p,np.full(3,4750*math.pi/30),math.radians(ph),.4,.3,.028,1.479e-5,3e4,30.,500)
    X=X[(int((tb-.02)/3e-3)-3)]*1e3; o=[]
    for x in X[np.argsort(X[:,2])]:
        if x[2]<0 or x[2]>190: continue
        l=[]
        for i,nm in ((0,'goul'),(1,'pied'),(2,'coude')):
            q=K.file3d.sd(K.G[i],*K.O[i],*x)
            if q[0]<d/2+.05: c=x-np.array(q[1:])*d/2; l.append(nm+str(c.round(0).astype(int).tolist()))
        o.append(str(x.round(0).astype(int).tolist())+'<'+' '.join(l)+'>')
    return ' '.join(o)
if __name__=='__main__':
    t0=time.time()
    with Pool(4) as q: K.G=q.map(gr,range(5),chunksize=1)
    K.essai((0,(.2,40.,-45.,0.,0.),.001))
    with Pool(4) as q:
        A=q.map(K.essai,[(0,c,T) for c in K.tirage(g,n)],chunksize=1); b=[a for a in A if a[3]]
        print(f'3D : {len(b)} blocages / {n} ; tirs {sum(a[2] for a in A)}, mini {min(a[2] for a in A)} ; reculs {sum(a[4] for a in A)} ; par frott.',{m:sum(a[1][0]==m for a in b) for m in K.MUS},f'({time.time()-t0:.0f} s)',flush=True)
        S=b[:5]; Z=q.map(diag,[(0,a[1],T,a[3][0]+.01) for a in S])
    for a,z in zip(S,Z): print('  ',a[1][0],a[1][1],'%.0f° %.0f %.0f'%a[1][2:],'t',a[3][0],'|',z)
