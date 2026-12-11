"""Contrôle f : passage de la balle avec les VRAIES parois (pas des capsules), plan x = 0, tête au neutre.
Distance signée (libigl) de chaque point du plan à toutes les pièces fixes et à la tête au neutre ; espace libre du CENTRE
de la balle = {d >= r}. On cherche le chemin le plus large (bottleneck) : trou du seau -> chambre du pied -> colonne -> coude ->
entrée de la tête. Puis file de balles posée au plus bas (comme file_balles.py, mais contre les vraies parois) :
la balle du trou doit rester au-dessus de la paroi des alvéoles (z 117,5).
Complète ballpath9.py (9 positions de la tête, capsule) et file_balles.py (capsules).
Usage : cd outils && python3 ctrl_balle.py   (PARTS=dossier des pièces exportées, défaut parts9). Sortie : lignes OK/AVERT/ECHEC."""
import os, sys, glob, heapq, numpy as np, trimesh
from scipy import ndimage
from scipy.interpolate import RegularGridInterpolator
import igl
P = os.environ.get('PARTS', 'parts9')
R_BALLE = 20.3                     # balle Ø40,6 : la plus grosse tolérée
PAROI_ALV = 117.5                  # haut de la paroi des alvéoles du plateau
# pièces ignorées (liste blanche commentée) : elles bougent dans le passage ou le pincent volontairement
IGNORE = {'crank',                 # roue à 4 bras : ses bras traversent la chambre (c'est elle qui monte la balle)
          'plate',                 # plateau du seau : tourne, une alvéole vient au-dessus du trou
          'tyre', 'hub', 'clamp',  # roues de la tête : elles pincent la balle (écrasement voulu), cible = avant les roues
          'feedprox'}              # capteur « goulotte pleine » (option) : hors du plan x = 0, sa fenêtre est 2 mm en retrait
H = 0.5
ys = np.arange(-115, 135.01, H); zs = np.arange(20, 270.01, H)
Y, Z = np.meshgrid(ys, zs, indexing='ij'); Q = np.c_[np.zeros(Y.size), Y.ravel(), Z.ravel()]
D = np.full(len(Q), 99.0)
for f in sorted(glob.glob(P + '/*.stl')):
    n = os.path.basename(f)[:-4]
    if n.rsplit('_', 1)[0] in IGNORE: continue
    m = trimesh.load(f); lo, hi = m.bounds
    if lo[0] > 25 or hi[0] < -25: continue
    sel = ((Q[:, 1] > lo[1] - 25) & (Q[:, 1] < hi[1] + 25) & (Q[:, 2] > lo[2] - 25) & (Q[:, 2] < hi[2] + 25))
    if not sel.any(): continue
    d = igl.signed_distance(Q[sel], m.vertices.astype(float), m.faces.astype(np.int64),
                            sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]
    D[sel] = np.minimum(D[sel], d)
D = D.reshape(Y.shape)
ij = lambda y, z: (int(np.argmin(abs(ys - y))), int(np.argmin(abs(zs - z))))
def widest(s, t):   # chemin le plus large (max du min de D), 8-voisins
    best = np.full(D.shape, -1e9); best[s] = D[s]; prev = {}; h = [(-D[s], s)]
    while h:
        v, u = heapq.heappop(h); v = -v
        if u == t: break
        if v < best[u]: continue
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                w = (u[0] + di, u[1] + dj)
                if (di or dj) and 0 <= w[0] < D.shape[0] and 0 <= w[1] < D.shape[1]:
                    nv = min(v, D[w])
                    if nv > best[w]: best[w] = nv; prev[w] = u; heapq.heappush(h, (-nv, w))
    path = [t]
    while path[-1] != s and path[-1] in prev: path.append(prev[path[-1]])
    k = min(path, key=lambda p: D[p]); return best[t], (ys[k[0]], zs[k[1]])
bad = 0
def out(etat, msg):
    global bad; bad += etat == 'ECHEC'; print(etat, msg, flush=True)
# tronçons : (nom, départ, arrivée) ; arrivée de la chambre décalée de 6 mm (le fond de la chambre arrête la balle à r 20,38)
OUT_Z = 244 if os.path.basename(P) == 'parts10' else 232
TR = [('trou du seau -> chambre du pied', (-81, 125), (-6, 46)),
      ('chambre -> haut de la colonne', (0, 60), (0, 150)),
      ('colonne -> coude -> entrée de la tête', (0, 150), (100, OUT_Z))]   # y 100 : dans le manchon, avant les roues
for nom, a, b in TR:
    w, g = widest(ij(*a), ij(*b))
    out('OK' if w >= R_BALLE else 'ECHEC', f'{nom} : passage libre r {w:.2f} mm (balle r {R_BALLE}), goulot en y {g[0]:.1f}, z {g[1]:.1f}')
# file de balles au repos, posée au plus bas (pire cas), contre les vraies parois ; au-dessus du fond du seau, colonne
# fictive Ø44 au-dessus du trou (les balles du seau qui appuient), comme file_balles.py
De = D.copy(); up = Z > 103; De[up] = np.minimum(De[up], 22 - abs(Y[up] + 81))
F = RegularGridInterpolator((ys, zs), De, bounds_error=False, fill_value=-50)
def proj(C, r):   # toutes les balles d'un coup (sauf celle de la chambre, fixe)
    p = C[1:]
    for _ in range(8):
        d = F(p); k = d < r
        if not k.any(): break
        q = p[k]; ex, ez = np.array([H, 0]), np.array([0, H])
        g = np.c_[F(q + ex) - F(q - ex), F(q + ez) - F(q - ez)] / (2 * H)
        p[k] = q + ((r - d[k] + 0.02) / (np.linalg.norm(g, axis=1) + 1e-9))[:, None] * g
    C[1:] = p
def settle(Dm, n=6, it=3000):
    r = Dm / 2; c0 = np.array([0, 45.])
    path = [c0, np.array([-16, 48.]), np.array([-48, 66.]), np.array([-81, 96.]), np.array([-81, 400.])]
    pts = np.concatenate([np.linspace(path[i], path[i + 1], 400, endpoint=False) for i in range(len(path) - 1)])
    C = [c0]; i = 0
    while len(C) < n + 1:
        d = np.linalg.norm(pts[i:] - C[-1], axis=1); i += int(np.argmax(d >= Dm + 0.5)); C.append(pts[i].copy())
    C = np.array(C)
    for _ in range(it):
        C[1:, 1] -= 0.04
        for _ in range(3):
            for a in range(len(C) - 1):
                v = C[a + 1] - C[a]; d = np.linalg.norm(v)
                if d < Dm:
                    corr = (Dm - d) * v / d
                    if a == 0: C[1] += corr
                    else: C[a] -= corr / 2; C[a + 1] += corr / 2
            proj(C, r)
    return C
if os.environ.get('SANS_FILE') != '1':
    for Dm in (40.0, 40.6):
        C = settle(Dm); zt = max(c[1] for c in C if -103 < c[0] < -59 and 100 < c[1] < 160)   # balle dans le trou du seau
        etat = 'OK' if zt - PAROI_ALV >= 2 else 'AVERT' if zt > PAROI_ALV else 'ECHEC'
        out(etat, f'file pleine, balle Ø{Dm} : balle du trou à z {zt:.1f} ({zt - PAROI_ALV:+.1f} mm / paroi des alvéoles {PAROI_ALV})')
sys.exit(1 if bad else 0)
