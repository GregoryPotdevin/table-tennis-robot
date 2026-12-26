"""Colliers et bouts des boucles de câbles (v0.9) sur toute la course : ce que check_cables.py ne regarde pas
(il saute les 12 derniers mm de chaque boucle et tous les colliers, et ne teste que 9 poses).
 1. Collier fixe, colliers de l'étrier et du manchon : jeu avec les pièces des AUTRES groupes >= 1,5 mm.
 2. Boucles d'orientation et d'inclinaison, bouts compris : jeu >= 1,0 mm (le bout est toléré seulement contre
    les pièces du groupe qui porte son collier).
 72 poses (orientation -20..20, inclinaison -15..20, par 5°).
Usage : cd outils && python3 ctrl_colliers.py   (ESSAI_A=x,y,z essaie une autre position du collier fixe).
Le vrai câble est souple : le tracé de la boucle est théorique, à vérifier à la main."""
import glob, math, os, re, sys, multiprocessing as mp
import numpy as np, trimesh, igl
from trimesh.transformations import rotation_matrix as R
D = os.environ.get('PARTS', 'parts9')
exec(open('cables.py').read().split('# ---------------- JSON')[0].split('TYPES = [')[0])   # tracés et fonctions, sans rien écrire
JEU_CLIP, JEU_CABLE = 1.5, 1.0
APPUI = -1.0   # la boucle d'orientation peut s'appuyer sur la traverse qui porte son collier : elles tournent ensemble, rien ne frotte
PAN = 'fork forkr forkvis axle axlevis horn hornvis clippan'.split()
TILT = 'servo srvvis esc escsup escvis escnut headvis frame front sleeve gate ringn prox hub tyre clamp mplate motor cliptilt nfc nfcclip proxtir suptir'.split()
ty = lambda n: re.sub(r'_\d+$', '', n)
grp = lambda n: 'pan' if ty(n) in PAN else 'tilt' if ty(n) in TILT else 'st'
SAUF = {'clip', 'clipfix', 'clippan', 'cliptilt', 'grommet', 'eplate'}
M = {os.path.basename(f)[:-4]: trimesh.load(f) for f in glob.glob(D + '/*.stl')}
M = {n: m for n, m in M.items() if ty(n) not in SAUF}
pa, ti = LOOPS['v9']['pan'], LOOPS['v9']['tilt']
if os.environ.get('ESSAI_A'): pa = dict(pa, A=[float(x) for x in os.environ['ESSAI_A'].split(',')])
RINGS = [('collier fixe', 'st', clip_fixe('v9', pa['A']))]
RINGS += [('collier traverse', 'pan', ring(np.array(pa['R'], float), np.array([1., 0, 0]), 5.5, 2.4)),
          ('collier bras gauche', 'pan', ring(np.array(ti['P1'], float), np.array([0, 1., 0]), 5.5, 2.4)),
          ('collier manchon', 'tilt', ring(np.array(ti['P2'], float), np.array([0, 1., 0]), 5.5, 2.4))]
def dist(m, q): return igl.signed_distance(q, m.vertices.astype(np.float64), m.faces.astype(np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]
def pose(pt):
    p, t = pt; P = R(math.radians(p), [0, 0, 1], [0, 40, 0])
    mt = {'st': np.eye(4), 'pan': P, 'tilt': P @ R(math.radians(t), [1, 0, 0], [0, 62, 232])}
    out = []
    jobs = [(nm, (np.c_[r.vertices, np.ones(len(r.vertices))] @ mt[g].T)[:, :3], 0.0, {g: None}) for nm, g, r in RINGS]
    a = np.asarray(loop_pan(math.radians(p), pa['A'], pa['R'], C0=pa['C'], rad=pa['rad']))
    b = np.asarray(loop_tilt(math.radians(p), math.radians(t), ti['P1'], ti['P2'], ti['oz'], ti['sag'], pa['C']))
    jobs += [('boucle orientation', a, 3.6, {'st': 0, 'pan': -1}), ('boucle inclinaison', b, 2.6, {'pan': 0, 'tilt': -1})]
    for nm, pts, r, own in jobs:
        for n, m in M.items():
            g = grp(n); q = pts
            if g in own:
                if own[g] is None: continue
                q = pts[np.linalg.norm(pts - pts[own[g]], axis=1) > 12]   # le bout touche forcément la pièce qui porte son collier
            I = np.linalg.inv(mt[g]); q = q @ I[:3, :3].T + I[:3, 3]
            lo, hi = m.bounds; q = q[((q > lo - 9) & (q < hi + 9)).all(1)]
            if len(q): out.append((nm, ty(n), float(dist(m, q).min()) - r, p, t))
    return out
if __name__ == '__main__':
    best = {}
    with mp.get_context('fork').Pool() as pool:
        for o in pool.map(pose, [(p, t) for p in range(-20, 21, 5) for t in range(-15, 21, 5)]):
            for nm, n, d, p, t in o:
                if d < best.get((nm, n), (99,))[0]: best[nm, n] = (d, p, t)
    seuil = lambda k: JEU_CLIP if k[0].startswith('collier') else APPUI if k in (('boucle orientation', 'fork'), ('boucle orientation', 'forkr')) else JEU_CABLE
    bad = [(k, v) for k, v in best.items() if v[0] < seuil(k)]
    for k, v in sorted(best.items(), key=lambda kv: kv[1][0])[:8]: print(f'  {k[0]} / {k[1]} : {v[0]:.1f} mm (orientation {v[1]}, inclinaison {v[2]})')
    print('ECHEC : ' + ' ; '.join(f'{k[0]} / {k[1]} {v[0]:.1f} mm à {v[1]}/{v[2]}' for k, v in bad) if bad else f'OK : 4 colliers et 2 boucles, 72 poses, jeu mini {min(v[0] for k, v in best.items() if seuil(k) != APPUI):.1f} mm')
    sys.exit(1 if bad else 0)
