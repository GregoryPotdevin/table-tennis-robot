"""Déroulé d un essai 3D : balles du bas et angle du bras. chronologie.py variante graine "frott. Ø angle" t0 t1 (après crible.py)"""
import sys,os
D,g,cond,t0,t1=sys.argv[1],int(sys.argv[2]),sys.argv[3],float(sys.argv[4]),float(sys.argv[5])
W=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','outils'); C=os.environ.get('CRIBLE','/tmp/crible'); os.environ['PARTS']=D=f'{C}/{D}'; sys.argv=['x']; sys.path.insert(0,W)
import ctrl_file3d as K,numpy as np,math,hashlib
def gr(i):
    h=hashlib.md5(); [h.update(open(f'{D}/{p}_0.stl','rb').read()) for p in K.GR[i][0] if os.path.exists(f'{D}/{p}_0.stl')]; return np.load(f'{C}/g_{i}_{h.hexdigest()[:12]}.npy')
K.G=[gr(i) for i in range(5)]
mu,d,ph,pan,tilt=[c for c in K.tirage(g,135) if f'{c[0]} {c[1]} {c[2]:.0f}'==cond][0]
R,p=K.tete(pan,tilt); X=np.array([K.chemin((d+.4)*i) for i in range(6)][::-1]+[K.pose(K.G[1],K.O[1],d/2,0,-4.5,45),(0,-42,63),(0,-81,105)]+[(0,0,-5000.)]*2,float)/1e3
t,r,X,Cc,th=K.file3d.sim(*K.G,K.O,d/2e3,X,t1,6e-6,mu,.7,R,p,np.full(3,4750*math.pi/30),math.radians(ph),.4,.3,.028,1.479e-5,3e4,30.,500)
print('tirs',t[:,0].round(2),'reculs',r.round(2))
for q in np.arange(t0,t1,.04):
    i=int(q/3e-3); x=X[i]*1e3; x=x[(x[:,2]>0)&(x[:,2]<170)&(x[:,1]>-60)]; x=x[np.argsort(-x[:,2])]
    print('%.2f C%.2f θ%4.0f'%(q,Cc[i-5:i+1].mean(),(math.degrees(th[i])+0)%90-90),[tuple(int(round(v)) for v in b) for b in x])
