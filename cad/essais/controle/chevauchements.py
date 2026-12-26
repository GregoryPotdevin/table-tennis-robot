import trimesh,manifold3d as mf,numpy as np
import os; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'ess','')
def L(n,t=(0,0,0)):
    m=trimesh.load(O+n+'.stl'); return mf.Manifold(mf.Mesh(np.asarray(m.vertices,np.float32),np.asarray(m.faces,np.uint32))).translate(t)
b=[(65*np.cos(np.radians(345)),65*np.sin(np.radians(345))),(-32.5,-56.29),(-32.5,56.29),(106.3,57.3)]
def test(nom,A):
    k=list(A)
    for i in range(len(k)):
        for j in range(i):
            v=(A[k[i]]^A[k[j]]).volume()
            if v>.05: print(nom,k[j],'x',k[i],round(v,2),'mm3',np.round((A[k[i]]^A[k[j]]).bounding_box(),1))
base={n:L(n) for n in('corps','toit','roue_tpu','moyeu','couvercle','puits','tube')}
base['tube2']=L('tube',(0,0,130)); base['sortie']=L('sortie')
for i,p in enumerate(b): base[f'pied{i}']=L('pied',(p[0]-b[0][0],p[1]-b[0][1],0))
test('servo',{**base,**{n:L(n) for n in('languette_souple','paroi_fermee','chapeau','berceau_servo','servo','disque')}})
test('manivelle',{**base,**{n:L(n) for n in('languette_ferme','paroi_gouttiere','arbre_manivelle','bras_manivelle','poignee','palier')}})
# manivelle sur un tour
fx=mf.Manifold.batch_boolean([base[n] for n in base if n not in('roue_tpu','moyeu')],mf.OpType.Add); M=L('bras_manivelle')+L('poignee')+L('arbre_manivelle')
print('manivelle, 360° : volume max',max((M.rotate([0,0,a])^fx).volume() for a in range(0,360,10)),' jeu',min(M.rotate([0,0,a]).min_gap(fx,20) for a in range(0,360,30)))
lib=L('languette_souple'); 
print('ok')
