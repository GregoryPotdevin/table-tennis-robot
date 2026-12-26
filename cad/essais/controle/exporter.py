import subprocess,sys,os,trimesh,numpy as np
from concurrent.futures import ThreadPoolExecutor
D=os.path.dirname(os.path.abspath(__file__)); W=os.path.join(D,'..','roue_vague.scad'); O=os.path.join(D,'ess',''); os.makedirs(O,exist_ok=True)
N=sys.argv[1:] or 'corps toit roue_tpu moyeu languette_souple languette_ferme couvercle puits paroi_fermee paroi_gouttiere chapeau arbre_manivelle bras_manivelle poignee berceau_servo palier pied tube sortie servo disque'.split()
def f(n):
    r=subprocess.run(['openscad','-o',O+n+'.stl','-D',f'which="{n}"',W],capture_output=True,text=True,timeout=500); m=trimesh.load(O+n+'.stl'); w=[l for l in r.stderr.splitlines() if 'WARN' in l or 'ERR' in l]
    return n,m.is_watertight,len(m.split(only_watertight=False)),(m.bounds.round(1)).tolist(),round(m.volume/1000,1),round(m.area/100),w[:2]
with ThreadPoolExecutor(3) as p:
    for r in p.map(f,N): print(*r,flush=True)
