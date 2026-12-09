from oscad import OPENSCAD
import subprocess, trimesh, os, numpy as np, sys
from concurrent.futures import ThreadPoolExecutor
D = '/home/claude/notice/dl/'
HEAD = 'include </home/claude/tete/systeme_v5.scad>\n'
ROUES = 'include </home/claude/roues/roues_param.scad>\n'
jobs = {
 'cadre.stl': HEAD + 'frame();',
 'plaque_avant.stl': HEAD + 'front_plate();',
 'manchon.stl': HEAD + 'rotate([-90,0,0]) manchon_v4();',
 'plaque_moteur.stl': HEAD + 'motor_plate();',
 'bague_neutre.stl': HEAD + 'bague_neutre();',
}
def run(k):
    f = f'/tmp/cmp_{k}.scad'; open(f, 'w').write(jobs[k] + '\n')
    o = f'/tmp/cmp_{k}'
    subprocess.run([*OPENSCAD(), '-o', o, f], capture_output=True)
    return k
with ThreadPoolExecutor(6) as ex: list(ex.map(run, jobs))
for k in jobs:
    a = trimesh.load(D + k); b = trimesh.load('/tmp/cmp_' + k)
    print(f'{k:22s} fichier {np.round(np.sort(a.extents),1)} vol {a.volume:9.0f} | modèle {np.round(np.sort(b.extents),1)} vol {b.volume:9.0f}')
