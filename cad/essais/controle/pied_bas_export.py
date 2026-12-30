"""Banc « pied du bas » : exporte les pièces assemblées (dossier A) et posées pour l'impression (stl/essais/pied_bas/), puis contrôle maillages, plateau, jeux.
Usage : OPENSCAD=... python3 pied_bas_export.py A"""
import os, sys, subprocess, numpy as np, trimesh
from multiprocessing.pool import ThreadPool
R = os.path.abspath(os.path.dirname(__file__) + '/../../..'); sys.path.insert(0, R + '/outils')
import oscad
A = os.path.abspath(sys.argv[1]); I = R + '/stl/essais/pied_bas'; S = R + '/cad/essais/pied_bas.scad'; os.makedirs(A, exist_ok=True); os.makedirs(I, exist_ok=True)
N = 'pied_colonne goulotte roue_4bras rallonge arbre socle palier tour reserve bras poignee godet'.split(); F = 'equerre moteur planche vis_fixes vis_mobiles outils'.split()
def ex(a):
    n, imp = a; f = f'{I if imp else A}/{n}.stl'; r = subprocess.run(oscad.OPENSCAD() + ['-D', f'which="{n}"', '-D', f'imp={imp}', '-o', f, S], capture_output=True, text=True)
    assert r.returncode == 0, r.stderr
    if imp: m = trimesh.load(f); m.apply_translation([-m.bounds[:, 0].mean(), -m.bounds[:, 1].mean(), -m.bounds[0][2]]); m.export(f)
if __name__ == '__main__':
    with ThreadPool(4) as p: p.map(ex, [(n, i) for n in N for i in (0, 1)] + [(n, 0) for n in F], 1)
    for n in N:
        m = trimesh.load(f'{I}/{n}.stl'); ap = m.area_faces[(m.triangles_center[:, 2] < .01)].sum(); nb = len(m.split(only_watertight=False))
        z = m.triangles_center[:, 2]; s = (m.face_normals[:, 2] < -.72) & (z > .3)
        print(f'{n:13s} étanche {m.is_watertight} coques {nb} {m.extents.round(1)} appui {ap:.0f} mm² volume {m.volume/1e3:.1f} cm³ aire {m.area/100:.0f} cm² surplomb>46° {m.area_faces[s].sum():.0f} mm²')
