"""Contrôle croisé 2D / 3D : mêmes tirages que ctrl_montee.py (frottement, Ø, départ, charge permanente et frein au démarrage), mais dans le solveur 3D, la charge
étant AJOUTÉE sur la balle du haut de la colonne droite (z < 200) en plus de la vraie file de la tête. Mode plan : balles tenues dans x = 0.
Sans pause ni marche arrière, roue centrée. Usage : cd outils && PARTS=dossier python3 ../essais/contact3d_coude/croise.py"""
import os, sys, types, math, numpy as np
from multiprocessing import Pool
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'outils'); sys.path.insert(0, OUT)
s = open(OUT + '/file3d.py').read()
def rp(a, b):
    global s; assert s.count(a) == 1, a; s = s.replace(a, b)
rp("tours, every):", "tours, every, PP, BO, TB, plan):")
rp("        for i in range(3): Tq[i] = 0.\n", """        for i in range(3): Tq[i] = 0.
        it = -1; zm = 0.
        for b in range(n):
            if X[b, 1] < .02 and zm < X[b, 2] < .2: it = b; zm = X[b, 2]
        F[it, 2] -= PP
        if TB < t < TB + .2: F[it, 2] -= BO * min(max(V[it, 2] / .002, 0.), 1.)
""")
rp("            for q in range(3): V[b, q] +=", """            if plan: F[b, 0] = 0.; M[b, 1] = 0.; M[b, 2] = 0.
            for q in range(3): V[b, q] +=""")
s = s.replace("cache=True, ", ""); f = types.ModuleType('f3c'); exec(compile(s, 'f3c', 'exec'), f.__dict__)
import ctrl_file3d as K, ctrl_montee as C2
def un(a):
    (mu, d, dy, dz, P, dep, pause, rec, bo, tb), plan, charge = a; R, p = K.tete(0., 0.)
    X = np.array([K.chemin((d + .4) * i) for i in range(6)][::-1] + [K.pose(K.G[1], K.O[1], d / 2, 0, -4.5, 45), (0, -42, 63), (0, -81, 105)] + [(0, 0, -5000.)] * 2, float) / 1e3
    t, r, X, C, TH = f.sim(*[K.G[i] for i in range(5)], K.O, d / 2e3, X, 2.8, 6e-6, mu, .7, R, p, np.full(3, 4750 * math.pi / 30), math.radians(dep), .4, .3, .028, 1.479e-5, 3e4, 30., 500, P * charge[0], bo * charge[1], tb, plan)
    return mu, float(np.percentile(C[183:], 99)) > .3, len(r) > 0
if __name__ == '__main__':
    with Pool(4) as q: K.G = q.map(K.grille, [(x, None) for x in K.GR], chunksize=1)
    L = C2.cas(); un((L[0], False, (1., 1.)))
    M = [('3D, sans charge ajoutée', False, (0., 0.)), ('3D, charge du modèle plan', False, (1., 1.)), ('3D tenu dans le plan, sans charge', True, (0., 0.)), ('3D tenu dans le plan, avec charge', True, (1., 1.))]
    if '--marge' in sys.argv: M = [(f'3D, permanente × {a}, démarrage × {b}', False, (a, b)) for a, b in ((.25, .25), (.5, .5), (1., 0.), (0., 1.))]
    for nom, plan, ch in M:
        with Pool(4) as q: A = q.map(un, [(c, plan, ch) for c in L], chunksize=2)
        print(nom, ': couple > 0,3', {m: f'{sum(a[1] for a in A if a[0] == m)}/{sum(a[0] == m for a in A)}' for m in (.1, .2, .35, .5)}, '; avec recul', sum(a[2] for a in A), flush=True)
