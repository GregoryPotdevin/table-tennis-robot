"""File de balles en 3D, du trou du seau aux roues de tir, tête inclinée comprise (v0.9).
ctrl_montee.py calcule la montée dans le plan x = 0 et s'arrête avant le coude : il ne voit ni une balle coincée de côté sous le bord de
l'entrée du pied, ni la file bloquée à l'entrée du manchon quand la tête penche. Ici les balles sont lâchées dans les vraies pièces.
Un essai est BLOQUÉ si la roue force (> 0,2 N·m ; moteur plafonné à 0,4) sans tir pendant 1,5 s. Comptent aussi : 2 reculs de suite
sans un tir, ou moins de 2 tirs dans l'essai (file arrêtée sans effort, par exemple une balle posée sur les lèvres de la goulotte). Un recul sans
effort isolé n'est pas un blocage : à faible frottement la pile redescend d'un cran et la roue la remonte ensuite.
Témoin : les pièces du 26/12 (temoin_file3d.npz : pied, goulotte, planche, manchon) DOIVENT se bloquer, sinon le contrôle ne vaut rien.
Usage : python3 ctrl_file3d.py [--long graine,n,durée]   (~1 min 30 sur 4 cœurs ; --long : jeu de réserve, autres tirages)"""
import math, os, sys, time, numpy as np, trimesh, igl
from multiprocessing import Pool
from scipy.ndimage import map_coordinates
import file3d
os.chdir(os.path.dirname(os.path.abspath(__file__)))
P = os.environ.get('PARTS', 'parts9'); T0 = time.time()
# groupes de pièces fixes : (pièces, coin bas, coin haut) ; la tête est dans son repère (pan 0, inclinaison 0) ; la roue tourne
GR = [(['chute', 'top', 'bowl', 'feedprox'], [-20, -98, 32], [20, -4, 165]), (['foot', 'bracket', 'base', 'ir'], [-20, -62, 28], [20, 18, 195]), (['elbow', 'basevis', 'ptfe', 'fork'], [-15, -20, 120], [15, 60, 262]),
      (['sleeve', 'ringn', 'frame', 'front', 'prox', 'proxtir', 'suptir', 'escsup', 'headvis', 'gate'], [-20, 30, 205], [20, 140, 262]), (['crank'], [-15, -40, -25], [15, 105, 115])]
O = np.array([g[1] for g in GR], float); MUS = (.1, .2, .35, .45, .5); G = None
def piece(n, temoin):
    if temoin and n + '_v' in temoin: return trimesh.Trimesh(temoin[n + '_v'], temoin[n + '_f'], process=False)
    return trimesh.load(f'{P}/{n}_0.stl')
def grille(a):
    """distance signée aux parois : 2 mm partout, 0,5 mm là où une balle (r 20 à 20,25) peut toucher"""
    (no, lo, hi), tem = a; lo = np.array(lo, float); hi = np.array(hi, float); ms = [piece(n, tem) for n in no if os.path.exists(f'{P}/{n}_0.stl')]
    ms = [m for m in ms if (m.bounds[1] > lo - 23).all() and (m.bounds[0] < hi + 23).all()]
    def dist(Q): return np.min([igl.signed_distance(Q, np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] for m in ms], 0)
    def pts(h): return np.stack(np.meshgrid(*[np.arange(lo[i], hi[i] + h / 2, h) for i in range(3)], indexing='ij'), -1)
    C = pts(2.); c = dist(C.reshape(-1, 3)).reshape(C.shape[:3]); F = pts(.5); S = map_coordinates(c, np.moveaxis((F - lo) / 2., -1, 0), order=1, mode='nearest').ravel()
    s = (S > 16.5) & (S < 22.5); S[s] = dist(F.reshape(-1, 3)[s]); return S.reshape(F.shape[:3]).astype(np.float32)
def chemin(s):
    a = 85.; b = a + 25 * math.pi
    if s < a: return (0, 0, 97 + s)
    if s < b: q = (s - a) / 50; return (0, 50 - 50 * math.cos(q), 182 + 50 * math.sin(q))
    return (0, 50 + s - b, 232)
def tete(pan, tilt):
    r = trimesh.transformations.rotation_matrix; M = r(math.radians(pan), [0, 0, 1], [0, .04, 0]) @ r(math.radians(tilt), [1, 0, 0], [0, .062, .232]); return M[:3, :3].copy(), M[:3, 3].copy()
def pose(S, o, r, x, y, z):
    """balle de départ remontée si le fond de la chambre est plus haut que prévu"""
    while file3d.sd(S, *o, x, y, z)[0] < r - .1 and z < 70: z += .25
    return (x, y, z)
def essai(a):
    k, (mu, d, ph, pan, tilt), T = a; H = [G[i] for i in ((0, 1, 2, 3, 4) if k == 0 else (5, 6, 2, 7, 4))]; R, p = tete(pan, tilt)
    X = np.array([chemin((d + .4) * i) for i in range(6)][::-1] + [pose(H[1], O[1], d / 2, 0, -4.5, 45), (0, -42, 63), (0, -81, 105)] + [(0, 0, -5000.)] * 2, float) / 1e3
    tirs, rec, X, C, _ = file3d.sim(*H, O, d / 2e3, X, T, 6e-6, mu, .7, R, p, np.full(3, 4750 * math.pi / 30), math.radians(ph), .4, .3, .028, 1.479e-5, 3e4, 30., 500)
    b = [round(float(t), 1) for t in rec if C[int(t / 3e-3) - 15:int(t / 3e-3) - 2].mean() > .2]
    q = tirs[:, 0]; muet = [not ((q > u) & (q < w)).any() for u, w in zip(rec[:-1], rec[1:])]
    b += [round(float(w), 1) for m, w in zip(muet, rec[1:]) if m]      # file arrêtée sans effort : 2 reculs de suite sans un tir
    if len(q) < 2: b.append(T)
    return k, (mu, d, ph, pan, tilt), len(tirs), b, len(rec)
def tirage(graine, n):
    R = np.random.default_rng(graine); co = [(p, t) for p in (-20, 0, 20) for t in (-15, 0, 20)]; L = []
    for i in range(n):
        pan, t = co[i % 9] if i % 3 else (float(R.uniform(-20, 20)), float(R.uniform(-15, 20)))
        L.append((MUS[i % 5], float(R.choice([40., 40.5])), float(R.uniform(-74, -31)), pan, t))
    return L
def dire(c): return f'frottement {c[0]}, Ø{c[1]}, roue {c[2]:.0f}°, orientation {c[3]:.0f}°, inclinaison {c[4]:.0f}°'
if __name__ == '__main__':
    lg = [float(x) for x in sys.argv[sys.argv.index('--long') + 1].split(',')] if '--long' in sys.argv else None
    tem = dict(np.load('temoin_file3d.npz'))
    with Pool(4) as q: G = q.map(grille, [(g, None) for g in GR] + ([] if lg else [(GR[i], tem) for i in (0, 1, 3)]), chunksize=1)
    print(f'(grilles {time.time() - T0:.0f} s)')
    essai((0, (.2, 40., -45., 0., 0.), .001))                                     # compilation avant de partager les processus
    J = [(0, c, lg[2]) for c in tirage(int(lg[0]), int(lg[1]))] if lg else [(0, c, 6.5) for c in tirage(1, 90)] + [(1, c, 6.) for c in tirage(1, 135) if c[0] >= .45][:40]
    with Pool(4) as q: A = q.map(essai, J, chunksize=2)
    N = [a for a in A if a[0] == 0]; b = [a for a in N if a[3]]; t = [a for a in A if a[0] == 1]; tb = [a for a in t if a[3]]
    m = f"file 3D {P} : {len(b)} blocage sur {len(N)} essais ({sum(a[2] for a in N)} balles tirées, {min(a[2] for a in N)} à {max(a[2] for a in N)} par essai), frottement 0,1 à 0,5, Ø40 et 40,5, tête -15 à 20° et ±20° ; {sum(a[4] for a in N)} recul(s) du moteur"
    print('ECHEC' if b else 'OK', m + (' ; ' + ' | '.join(f'{dire(a[1])} : bloqué à {a[3][0]} s' for a in b[:3]) if b else ''))
    if t: print('OK' if len(tb) >= 5 else 'ECHEC', f"témoin : pièces du 26/12 refusées ({len(tb)} blocages sur {len(t)})" if len(tb) >= 5 else f'témoin : les pièces du 26/12 ne se bloquent que {len(tb)} fois sur {len(t)}, le contrôle ne voit plus le défaut')
    print(f'({time.time() - T0:.0f} s)'); sys.exit(1 if b or (t and len(tb) < 5) else 0)
