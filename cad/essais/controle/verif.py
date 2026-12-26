from c import *; from inv import inv
# 1) passage : diamètre libre le long de la veine, hors languette
for md in 'bg':
    S,o=static({**G0,'mode':md}); L=[]
    P=[(x,38,21.5) for x in range(0,42,2)]+[(42+45*math.sin(a),38,21.5+45*(1-math.cos(a))) for a in np.linspace(0,1.57,24)]+[(87,38,z) for z in range(67,116,2)]
    for q in P:
        q=np.array(q,float); best=max(sd(S,o,(q+np.array([dx,dy,dz]))/1e3)[0] for dx in(-1,0,1) for dy in(-1,0,1) for dz in(-1,0,1)); L.append(best*2e3)
    print(md,'Ø libre mini veine %.1f à %s'%(min(L),P[int(np.argmin(L))]))
# 2) roue : forme du solveur = STL
R=trimesh.util.concatenate([trimesh.load(ESS+n+'.stl') for n in('roue_tpu','moyeu','chapeau')]); A=np.array(inv(30.,55.,4.,17),float)
rng=np.random.default_rng(0); a=rng.uniform(0,2*np.pi,400); q=rng.uniform(15,75,400); Q=np.c_[q*np.cos(a),q*np.sin(a),rng.uniform(12,30,400)]
d=igl.signed_distance(Q,R.vertices.astype(float),R.faces.astype(np.int64),sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]; e=np.array([rotor(p/1e3,0.,A,3,14.,21.,11.,42.)[0]*1e3 for p in Q]); k=d>1
print('écart roue solveur/STL max %.2f mm'%abs(d-e)[k].max())
# 3) jeu roue / fixes sur 360°
Rr=trimesh.load(ESS+'roue_tpu.stl'); Hb=trimesh.util.concatenate([trimesh.load(ESS+n+'.stl') for n in('moyeu','chapeau')])
from scipy.spatial import cKDTree
for nom,m in(('roue TPU',Rr),('moyeu+chapeau',Hb)):
    V=m.sample(6000) 
    for fx in('corps','toit','paroi_fermee','paroi_gouttiere','languette_souple','languette_ferme','berceau_servo'):
        M=trimesh.load(ESS+fx+'.stl'); b=9
        for t in np.arange(0,120 if m is Rr else 90,5):
            c,s=math.cos(math.radians(t)),math.sin(math.radians(t)); W=V@np.array([[c,-s,0],[s,c,0],[0,0,1.]]).T
            b=min(b,igl.signed_distance(W,M.vertices.astype(float),M.faces.astype(np.int64),sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0].min())
        print(nom,'/',fx,'jeu mini %.2f'%b)
