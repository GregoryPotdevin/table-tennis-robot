"""Exporte les STL d'impression (à plat, z = 0) dans stl/essais/ et vérifie qu'ils sont étanches et tiennent sur 256 mm."""
import os,subprocess,trimesh
D=os.path.dirname(os.path.abspath(__file__)); S=os.path.join(D,'..','roue_vague.scad'); O=os.path.join(D,'..','..','..','stl','essais'); os.makedirs(O,exist_ok=True)
N='corps toit roue_tpu moyeu languette_souple languette_ferme couvercle puits paroi_fermee paroi_gouttiere chapeau arbre_manivelle bras_manivelle poignee berceau_servo palier pied tube sortie'.split()
for n in N:
    f=os.path.join(O,n+'.stl'); subprocess.run(['openscad','-o',f,'-D',f'which="{n}"','-D','imp=1',S],check=True,capture_output=True)
    m=trimesh.load(f); b=m.bounds; m.apply_translation([-(b[0][0]+b[1][0])/2,-(b[0][1]+b[1][1])/2,-b[0][2]]); m.export(f)
    m=trimesh.load(f); ap=m.area_faces[(m.triangles_center[:,2]<.01)].sum(); assert m.is_watertight and max(m.extents)<250 and ap>80,n
    print(f'{n:18s} {m.extents.round(1)}  appui {ap:.0f} mm²')
