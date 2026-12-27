import os,math,hashlib,numpy as np,trimesh,igl
from scipy.spatial import cKDTree
import coeur
B=os.path.dirname(os.path.abspath(__file__)); D=B+'/stl9/'; VAR={}; _G={}
AXE=np.array([(0,-81,z) for z in range(90,241,3)]+[(0,-81+33*q,96-30*q) for q in np.linspace(0,1,15)]+[(0,-48+48*q,66-21*q) for q in np.linspace(0,1,18)]+[(0,0,z) for z in range(42,183,3)]+[(0,50-50*math.cos(a),182+50*math.sin(a)) for a in np.linspace(0,1.57,24)]+[(0,y,232) for y in range(50,200,3)],float)
PC=[(['chute','top','bowl'],[-20,-98,32],[20,-4,165]),(['foot','bracket','base'],[-20,-62,28],[20,18,195]),(['elbow'],[-15,-20,120],[15,60,262]),
 (['sleeve','ringn','frame','front','prox','proxtir','suptir','escsup','headvis','gate'],[-20,30,205],[20,140,262]),(['crank'],[-15,-40,-25],[15,105,115])]
def grille(no,lo,hi,var,H=.5):
    """distance aux parois : grille de 2 mm partout, affinée à 0,5 mm là où une balle peut toucher (14 à 24 mm)"""
    from scipy.ndimage import map_coordinates
    ms=[trimesh.load(var.get(n,D+n+'.stl')) for n in no]; lo=np.array(lo,float); hi=np.array(hi,float); ms=[m for m in ms if (m.bounds[1]>lo-23).all() and (m.bounds[0]<hi+23).all()]
    def dist(Q): return np.min([igl.signed_distance(Q,m.vertices.astype(float),m.faces.astype(np.int64),sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] for m in ms],0)
    def pts(h): ax=[np.arange(lo[i],hi[i]+h/2,h) for i in range(3)]; return np.stack(np.meshgrid(*ax,indexing='ij'),-1)
    G=pts(2.); g=dist(G.reshape(-1,3)).reshape(G.shape[:3]); F=pts(H); S=map_coordinates(g,np.moveaxis((F-lo)/2.,-1,0),order=1,mode='nearest').ravel()
    a,b=(-3,8) if no==['crank'] else (14,24); sel=(S>a-0)&(S<b); 
    if no==['crank']: sel=(S>12)&(S<24)
    S[sel]=dist(F.reshape(-1,3)[sel]); return S.reshape(F.shape[:3]).astype(np.float32)
def grilles(var=None):
    var=VAR if var is None else var; out=[]
    for no,lo,hi in PC:
        h=hashlib.md5(repr((no,lo,hi,6)).encode()); [h.update(open(var.get(n,D+n+'.stl'),'rb').read()) for n in no]; k=h.hexdigest()[:12]; f=f'{B}/g_{k}.npy'
        if k not in _G:
            if not os.path.exists(f): np.save(f[:-4]+'_t.npy',grille(no,lo,hi,var)); os.replace(f[:-4]+'_t.npy',f)
            _G[k]=np.load(f)
        out.append(_G[k])
    return out
O=np.array([p[1] for p in PC],float)
def chemin(s):
    a=85.; b=a+25*math.pi
    if s<a: return (0,0,97+s)
    if s<b: q=(s-a)/50; return (0,50-50*math.cos(q),182+50*math.sin(q))
    return (0,50+s-b,232)
def tete(pan,tilt):
    P=trimesh.transformations.rotation_matrix(math.radians(pan),[0,0,1],[0,.04,0])@trimesh.transformations.rotation_matrix(math.radians(tilt),[1,0,0],[0,.062,.232]); return P[:3,:3].copy(),P[:3,3].copy()
def lance(mu,d,ph,pan,tilt,T=6.,Tst=.4,REC=.3,dt=6e-6,kw=3e4,rpm=4750,tours=30.,every=500,mur=.7,var=None,J=1.479e-5):
    G=grilles(var); X=np.array([chemin((d+.4)*i) for i in range(6)][::-1]+[(0,-4.5,45),(0,-42,63),(0,-81,105)]+[(0,0,-5000.)]*2,float)/1e3; R,p=tete(pan,tilt)
    return coeur.sim(*G,O,d/2e3,X,T,dt,mu,mur,R,p,np.full(3,rpm*math.pi/30),math.radians(ph),Tst,REC,.028,J,kw,tours,every)
