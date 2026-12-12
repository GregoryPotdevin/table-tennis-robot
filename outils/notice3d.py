"""Vues 3D de la notice (notice/v9_3d.json = robot v0.9 entier, notice/head3d.json = tête seule), à jour du modèle.
Chaque pièce de ces glb est remplacée par la pièce de même nom exportée dans parts9/ (repère monde ; la tête est
ramenée dans son repère : -head_y, -out_z). Les pièces « d'animation » (axleL, hubL, …, shim_*) sont gardées.
    python3 notice3d.py            : contrôle (sortie 1 si une vue ne correspond plus aux pièces de parts9/)
    python3 notice3d.py --ecrire   : met les 2 vues à jour
À lancer après export.py 9 (verifier.py le fait)."""
import os, sys, json, base64, io, hashlib
import numpy as np, trimesh
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
P9 = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'parts9')
REF = os.path.join(ROOT, 'notice', '3d_empreintes.json')
TETE = np.array([0, 124.0, 232.0])          # en_tete() : head_y, out_z (tête à 0°)
VUES = {'v9_3d.json': np.zeros(3), 'head3d.json': -TETE}

def md5(p): return hashlib.md5(open(p, 'rb').read()).hexdigest()

ref = json.load(open(REF)) if os.path.exists(REF) else {}
ecrire, perimees = '--ecrire' in sys.argv, []
for vue, dec in VUES.items():
    chemin = os.path.join(ROOT, 'notice', vue)
    d = json.load(open(chemin)); pre, b64 = d['glb'].rsplit(',', 1) if ',' in d['glb'] else ('', d['glb'])
    sc = trimesh.load(io.BytesIO(base64.b64decode(b64)), file_type='glb')
    emp = {}
    for n in sorted(sc.graph.nodes_geometry):
        src = os.path.join(P9, n + '.stl')
        if not os.path.exists(src): continue
        emp[n] = md5(src)
        if ecrire and ref.get(vue, {}).get(n) != emp[n]:
            T, g = sc.graph[n]
            m = trimesh.load(src); m.apply_translation(dec); m.apply_transform(np.linalg.inv(T))
            sc.geometry[g].vertices = m.vertices; sc.geometry[g].faces = m.faces
    if ecrire:
        d['glb'] = (pre + ',' if pre else '') + base64.b64encode(sc.export(file_type='glb')).decode()
        json.dump(d, open(chemin, 'w')); ref[vue] = emp; print('écrit', vue, len(emp), 'pièces')
    else:
        diff = sorted(n for n in emp if ref.get(vue, {}).get(n) != emp[n])
        if diff: perimees.append(f"{vue} : {', '.join(diff)}")
if ecrire: json.dump(ref, open(REF, 'w'), indent=1, sort_keys=True)
if perimees:
    print('PÉRIMÉES : ' + ' ; '.join(perimees) + ' (python3 notice3d.py --ecrire)'); sys.exit(1)
print('OK vues 3D de la notice à jour')
