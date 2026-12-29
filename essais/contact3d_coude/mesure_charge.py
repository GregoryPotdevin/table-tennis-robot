"""Mesure, dans le solveur 3D, de la charge que la file de la tête et du coude met sur la colonne (le « poids » supposé par ctrl_montee.py).
Le modèle plan s'arrête à la balle du haut, centre entre z 195 et 235 (tuyau droit) : sur la vraie ligne de balles, c'est l'abscisse 98 à 138 mm depuis
z 97, donc le premier tiers du coude. On relève la force que la balle suivante exerce sur cette balle, le long de la ligne (tangente), et la même
force à la coupe z 160 (colonne encore droite). Moyenne sur 3 ms, puis glissante 50 ms, quand la roue pousse. Usage : cd outils && python3 ../essais/contact3d_coude/mesure_charge.py graine n durée"""
import os, sys, types, math, numpy as np
from multiprocessing import Pool
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'outils'); sys.path.insert(0, OUT)
s = open(OUT + '/file3d.py').read()
def rp(a, b):
    global s; assert s.count(a) == 1, a; s = s.replace(a, b)
rp("trace = np.zeros((ns // every + 1, n, 3));", "trace = np.zeros((ns // every + 1, n, 3)); FB = np.zeros((ns // every + 1, n, n, 3), np.float32);")
rp("F[a, 0] += fx; F[a, 1] += fy; F[a, 2] += fz; F[b, 0] -= fx;", "FB[s // every, a, b, 0] += fx / every; FB[s // every, a, b, 1] += fy / every; FB[s // every, a, b, 2] += fz / every; FB[s // every, b, a, 0] -= fx / every; FB[s // every, b, a, 1] -= fy / every; FB[s // every, b, a, 2] -= fz / every; F[a, 0] += fx; F[a, 1] += fy; F[a, 2] += fz; F[b, 0] -= fx;")
rp("return tirs[:nt], rc[:nr], trace, Tc, TH", "return tirs[:nt], rc[:nr], trace, Tc, TH, FB")
s = s.replace("cache=True, ", "")
f = types.ModuleType('f3m'); exec(compile(s, 'f3m', 'exec'), f.__dict__)
import ctrl_file3d as K
def absc(X):                             # abscisse le long de la ligne et tangente (mm)
    y, z = X[:, 1] * 1e3, X[:, 2] * 1e3
    if_ = z < 182; q = np.arctan2(z - 182, 50 - y); s = np.where(if_, z - 97, 85 + 50 * np.clip(q, 0, math.pi / 2)); h = y > 50; s = np.where(h & ~if_, 85 + 25 * math.pi + y - 50, s)
    q = np.where(if_, 0, np.where(h, math.pi / 2, q)); s = np.where((y < -25) | (z < -1), -999, s); return s, np.stack([0 * q, np.sin(q), np.cos(q)], 1)
def un(a):
    (mu, d, ph, pan, tilt), T = a; R, p = K.tete(pan, tilt)
    X = np.array([K.chemin((d + .4) * i) for i in range(6)][::-1] + [(0, -4.5, 45), (0, -42, 63), (0, -81, 105)] + [(0, 0, -5000.)] * 2, float) / 1e3
    tirs, rec, X, C, TH, FB = f.sim(*[K.G[i] for i in range(5)], K.O, d / 2e3, X, T, 6e-6, mu, .7, R, p, np.full(3, 4750 * math.pi / 30), math.radians(ph), .4, .3, .028, 1.479e-5, 3e4, 30., 500)
    H = np.zeros((len(X), 4)); av = np.r_[0, np.diff(TH)] > 1e-4           # la roue avance
    for t in range(170, len(X) - 1):
        s, u = absc(X[t]); o = np.argsort(-s)
        for j, c in enumerate((118., 63.)):                                # balle dont l'abscisse est la plus proche de la coupe, à une demi-balle près
            i = int(np.argmin(abs(s - c)))
            if abs(s[i] - c) <= d / 2 + 1: H[t, j] = sum(-FB[t, i, b] @ u[i] for b in range(len(s)) if s[b] > s[i])
        for j, z in enumerate((.182, .160)):                               # force VERTICALE à travers un plan horizontal (balles au-dessus sur balles en dessous)
            h = X[t, :, 2] > z; o = (X[t, :, 1] > -.03) & (X[t, :, 2] > 0); H[t, 2 + j] = -FB[t][np.ix_(o & ~h, o & h)][..., 2].sum()
    m = lambda x: np.convolve(x, np.ones(17) / 17, 'same'); v = av & (np.arange(len(X)) > 180)
    bl = len(rec); g = [m(H[:, j])[v] for j in range(4)]
    return mu, tilt, len(tirs), bl, [[float(np.median(q)), float(np.percentile(q, 95)), float(np.percentile(q, 99)), float(q.max())] for q in g], epi(m(H[:, 0]) * v), a[0], (float((m(H[:, 0]) * v)[400:].max()), float((H[:, 0] * v)[400:].max()))
def epi(x):                              # épisodes au-dessus de 0,2 N : (début s, durée s, maxi N)
    h = np.r_[0, x > .2, 0].astype(int); k = np.flatnonzero(np.diff(h)); return [(round(float(i * 3e-3), 2), round(float((j - i) * 3e-3), 2), round(float(x[i:j].max()), 2)) for i, j in zip(k[::2], k[1::2])]
if __name__ == '__main__':
    g, n, T = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3])
    with Pool(4) as q: K.G = q.map(K.grille, [(x, None) for x in K.GR], chunksize=1)
    un((K.tirage(1, 1)[0], 2.)); L = [(c, T) for c in K.tirage(g, n)]
    with Pool(4) as q: A = q.map(un, L, chunksize=1)
    for j, nom in enumerate(('haut du modèle plan', 'coupe z 160', 'force verticale, plan z 182', 'force verticale, plan z 160')):
        print(nom, ': par frottement, charge en N : médiane des essais [médiane, 95 %, 99 %, maxi], puis pire essai')
        for mu in K.MUS:
            Q = np.array([a[4][j] for a in A if a[0] == mu]); print(f'  {mu}', np.median(Q, 0).round(2), Q.max(0).round(2), 'essais', len(Q), 'avec recul', sum(a[3] > 0 for a in A if a[0] == mu))
    Q = np.array([a[4] for a in A])[:, :, 3]; k = np.argsort(-Q[:, 0])[:5]; print('5 plus fortes en haut du modèle [haut, z160, vert. 182, vert. 160] :', Q[k].round(2).tolist()); k = np.argsort(-Q[:, 3])[:5]; print('5 plus fortes verticales z 160 :', Q[k].round(2).tolist())
    E = [(e, a) for a in A for e in a[5]]; tot = n * (T - .5)
    print(f'épisodes > 0,2 N : {len(E)} dans {len({id(a) for _, a in E})} essais sur {n}, {sum(e[1] for e, _ in E):.1f} s sur {tot:.0f} s de marche')
    for nom, z in (('démarrage (avant 1,2 s)', [q for q in E if q[0][0] < 1.2]), ('ensuite', [q for q in E if q[0][0] >= 1.2])):
        print(f'  {nom} : {len(z)} épisodes, durée maxi', max([q[0][1] for q in z], default=0), 's, maxi', max([q[0][2] for q in z], default=0), 'N')
    M = np.array([a[7] for a in A]); print('  régime établi (après 1,2 s), maxi sur 50 ms par essai : médiane %.3f, 99 %% %.3f, maxi %.3f N ; sur 3 ms, maxi %.2f N' % (np.median(M[:, 0]), np.percentile(M[:, 0], 99), M[:, 0].max(), M[:, 1].max()))
    for e, a in sorted(E, key=lambda q: (q[0][0] < 1.2, -q[0][2]))[:8]: print('  début, durée, maxi', e, '| frott., Ø, roue, orient., incl.', tuple(round(x, 1) for x in a[6]), 'reculs', a[3])
