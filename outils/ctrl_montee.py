"""Contrôle : la roue à 4 bras MONTE-t-elle vraiment les balles, sans coincer ? (ctrl_balle ne regarde que le passage, ctrl_mobiles que le jeu.)
Simulation de contact dans le plan de symétrie x = 0, contre les VRAIES pièces exportées (pied, goulotte, planche, seau, roue) : file de balles pleine dans
la goulotte et la colonne, frottement de Coulomb balle/pièces et balle/balle, moteur à couple limité (0,4 N·m, bien moins que le JGA25 bloqué),
30 tr/min. 150 cas tirés une fois pour toutes : frottement 0,1 à 0,5, balle Ø39,8 à 40,6, roue décalée de ±0,5 mm, position de départ variable,
une pause en pleine montée puis reprise (un cas sur deux), une marche arrière de 0,6 s comme au débourrage du firmware (un cas sur cinq).
ECHEC si la roue cale, si un bras ne monte pas sa balle, ou si le couple nécessaire dépasse 0,3 N·m (99e centile).
Le solveur 3D complet (tête comprise) donne le même résultat jusqu'à un frottement de 0,45 ; à 0,5 il voit encore de rares coincements,
que la marche arrière du firmware libère : ce contrôle plan est un peu optimiste à cette valeur extrême.
Limites : balle et pièces rigides (contact élastique), pas de tolérance en x, coude et tête remplacés par une charge sur la balle du haut.
Charge MESURÉE le 29/12 dans le solveur 3D (essais/contact3d_coude/mesure_charge.py : 3 × 405 essais de 8 s, frottement 0,1 à 0,5, tête -15 à 20° et ±20°,
tir compris ; avant, 0,2 à 1,2 N permanents étaient supposés). Force que la file de la tête et du coude met sur la colonne, moyenne sur 50 ms :
  en marche : médiane 0,05 N, maxi habituel d'un essai 0,1 à 0,25 N, maxi absolu 0,45 N ;
  au démarrage (la file se tasse contre les roues de tir) : une bosse de 0,16 s au plus, maxi 1,44 N à travers le plan z 182 (haut de la colonne droite).
  Un essai a donné 3,9 N entre deux balles DANS le coude, coincées contre sa paroi : 1,22 N seulement arrivent à la colonne au même instant.
Retenu, avec marge : 0 à 0,6 N PERMANENTS, plus à chaque démarrage un frein de 0,2 s de 0,5 à 1,6 N, porté à 2,2 N un cas sur dix.
Le frein ne s'oppose qu'à la montée, comme une file qui résiste ; la charge permanente tire vers le bas même à l'arrêt (sévère).
Mesure aussi le jeu entre la roue et les pièces fixes sur 360° (1 mm mini, comme ctrl_mobiles).
Usage : cd outils && PARTS=parts9 python3 ctrl_montee.py   (parts9, parts10, parts9g ; ROUE=fichier.stl essaie une autre roue).
  --graine n : autres tirages (jeu de réserve).
  python3 ctrl_montee.py --temoin : contrôle du contrôle, l'ancienne roue à bras droits doit être REFUSÉE (code 1 si elle passe).
État au 29/12 : v0.9 (branche coude-fix) ECHEC, voir essais/contact3d_coude/LISEZMOI.md ; v0.9g et v0.10 ECHEC (ancienne roue) : ne pas imprimer leur roue ni leur pied."""
import math, os, sys, multiprocessing as mp
import numpy as np, trimesh, igl, shapely
from numba import njit
TEMOIN = '--temoin' in sys.argv
D = os.environ.get('PARTS', 'parts9'); TAG = os.path.basename(D.rstrip('/'))
CY, CZ = 32.0, 45.0                      # axe de la roue dans le repère du pied (wh_c)
COUPLE, COUPLE_MAX, TR_MIN, T_FIN, N_CAS = 0.4, 0.3, 30.0, 2.8, 150
JEU_MIN = 1.0                            # mm, pièces lentes (ctrl_mobiles)
G9 = TAG == 'parts9g'                    # variante gouttière : pied tourné de 180° et 153 mm plus bas, balles lâchées en y = -57
HY, HZ = (-57.0, 118.0) if G9 else (-81.0, 118.0)
H = 0.5
GRAINE = int(sys.argv[sys.argv.index('--graine') + 1]) if '--graine' in sys.argv else 26   # autre tirage : jeu de réserve

def charge(n, f=None):
    m = trimesh.load(f or f'{D}/{n}_0.stl')
    if G9 and not f:
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi, [0, 0, 1])); m.apply_translation([0, 0, 153])
    return m
def jeu360():                            # jeu roue / pièces fixes sur un tour
    w = charge('crank', os.environ.get('ROUE')); p = np.asarray(trimesh.sample.sample_surface_even(w, 5000, seed=1)[0]); p = np.r_[p, w.vertices]; pire = (9e9, '', 0)
    p = p[p[:, 0] < 3.5]                 # le moyeu traverse exprès l'équerre et le passage Ø16
    for n in ('foot', 'chute', 'bracket', 'top', 'base', 'junction'):
        if not os.path.exists(f'{D}/{n}_0.stl'): continue
        m = charge(n); q = []
        for a in range(0, 360, 4):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); y, z = p[:, 1] - CY, p[:, 2] - CZ
            q.append(np.c_[p[:, 0], CY + c * y - s * z, CZ + s * y + c * z])
        d = igl.signed_distance(np.concatenate(q), np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]
        i = int(np.argmin(d))
        if d[i] < pire[0]: pire = (float(d[i]), n, i // len(p) * 4)
    return pire
def murs(ms):                            # distance signée 3D aux parois, dans le plan x = 0
    y, z = np.arange(-120, 45, H), np.arange(-10, 150, H)
    q = np.stack(np.meshgrid(y, z, indexing='ij'), -1).reshape(-1, 2); q = np.c_[np.full(len(q), 1e-3), q]
    d = [igl.signed_distance(q, np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] for m in ms]
    return np.min(d, 0).reshape(len(y), len(z))
def alesage(m):                          # demi-alésage de la colonne imprimée, à z 140 (22 si le pied s'arrête plus bas) ; murs() ne va que jusqu'à z 150
    s = m.section(plane_origin=[0, 0, 140], plane_normal=[0, 0, 1])
    return 22. if s is None else round(float(np.hypot(*s.vertices[:, :2].T).min()), 1)
def bras(m):                             # nombre de bras : passages de la matière sur le cercle de rayon 36
    a = np.radians(np.arange(720) / 2); q = np.c_[np.full(720, .01), CY + 36 * np.cos(a), CZ + 36 * np.sin(a)]; i = m.contains(q); return int((i & ~np.roll(i, 1)).sum())
def roue(m):                             # profil de la roue dans le plan x = 0, centré sur son axe
    s = m.section(plane_origin=[0, 0, 0], plane_normal=[1, 0, 0])
    p = shapely.Polygon(max(s.discrete, key=lambda c: abs(shapely.Polygon(c[:, 1:]).area))[:, 1:] - [CY, CZ])
    a = np.arange(-60, 60, H); q = shapely.points(np.stack(np.meshgrid(a, a, indexing='ij'), -1).reshape(-1, 2))
    d = shapely.distance(p.boundary, q); return np.where(shapely.contains(p, q), -d, d).reshape(len(a), len(a))

@njit(cache=True)
def sd(S, oy, oz, y, z):                 # distance et normale, interpolation bilinéaire
    u = (y - oy) / .5; v = (z - oz) / .5; i = int(math.floor(u)); j = int(math.floor(v))
    if i < 0 or j < 0 or i >= S.shape[0] - 1 or j >= S.shape[1] - 1: return 1e3, 0., 0.
    u -= i; v -= j; a = S[i, j]; b = S[i + 1, j]; c = S[i, j + 1]; d = S[i + 1, j + 1]
    gy = (b - a) * (1 - v) + (d - c) * v; gz = (c - a) * (1 - u) + (d - b) * u; n = math.sqrt(gy * gy + gz * gz) + 1e-12
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v, gy / n, gz / n

@njit(cache=True)
def sim(M, W, cy, cz, r, mu, om, Tst, poids, bosse, t_b, T, depart, pause, recul, hy, hz, rc):
    """unités : mm pour les positions, SI pour le reste. th croît quand la roue tourne dans le sens de la montée."""
    dt = 8e-6; k = 4e4; m = 2.7e-3; I = 2 / 3 * m * (r * 1e-3) ** 2 * .96; c = .24 * math.sqrt(k * m); nb = 4; n = nb + 4
    X = np.zeros((n, 2)); V = np.zeros((n, 2)); w = np.zeros(n); xi = np.zeros((n, 2)); xb = np.zeros((n, n))
    for i in range(nb): X[i, 1] = cz + 2 * r + 8 + (2 * r + .3) * (nb - 1 - i)
    X[nb] = np.array([-6., 46.])
    while sd(M, -120., -10., X[nb, 0], X[nb, 1])[0] < r - .1 and X[nb, 1] < 70: X[nb, 1] += .25
    X[nb + 1] = np.array([-43., 65.]); X[nb + 2] = np.array([hy + 2, 103.]); X[nb + 3] = np.array([hy, 146.])
    ns = int(T / dt); tr = np.zeros(((ns - 1) // 125 + 1, 2)); th0 = th = depart; o = 0.; mont = 0; bas = np.zeros(n); t0 = -1.
    for s in range(ns):
        t = s * dt; F = np.zeros((n, 2)); C = np.zeros(n); Q = 0.; F[:, 1] -= m * 9.81; ct = math.cos(th); st = math.sin(th); it = 0
        sens = -1. if (recul > 0 and recul < t < recul + .6) else 1.
        if t0 < 0 and pause > 0 and th - th0 >= pause: t0 = t
        for b in range(n):
            if X[b, 1] > X[it, 1]: it = b
        if t_b < t < t_b + .2: F[it, 1] -= bosse * min(max(V[it, 1] / .002, 0.), 1.)
        F[it, 1] -= poids                                                  # frottements de la file dans le coude et la tête
        for b in range(n):
            y = X[b, 0]; z = X[b, 1]
            if z < cz + 8 and y > -30: bas[b] = 1.
            if bas[b] > 0 and z > cz + 42 and y > -4: mont += 1; bas[b] = 0.
            for g in range(2):
                if g == 0:
                    d, ny, nz = sd(M, -120., -10., y, z)
                    if y > -38 and z > 118:                                # colonne : alésage mesuré sur le pied (ALES)
                        e = rc - r; d = 1e3; ny = 0.; nz = 0.
                        if abs(y) > e: d = r - (abs(y) - e); ny = -1. if y > 0 else 1.
                    if y < -38 and z > hz:                                 # balle suivante, tenue par le plateau du seau
                        e = 22. - r
                        if abs(y - hy) > e and r - (abs(y - hy) - e) < d: d = r - (abs(y - hy) - e); ny = 1. if y < hy else -1.; nz = 0.
                else:
                    a = y - cy; e = z - cz; d, p1, p2 = sd(W, -60., -60., ct * a - st * e, st * a + ct * e); ny = ct * p1 + st * p2; nz = -st * p1 + ct * p2
                pen = (r - d) * 1e-3; N = 0.
                if pen > 0:
                    ry = -r * 1e-3 * ny; rz = -r * 1e-3 * nz; vy = V[b, 0] - w[b] * rz; vz = V[b, 1] + w[b] * ry
                    if g == 1: py = (y - cy) * 1e-3 + ry; pz = (z - cz) * 1e-3 + rz; vy -= o * pz; vz += o * py
                    N = k * pen - c * (vy * ny + vz * nz)
                if N > 0:
                    vt = -vy * nz + vz * ny; xi[b, g] += vt * dt; f = -.8 * k * xi[b, g] - .8 * c * vt; L = mu * N
                    if abs(f) > L: f = L if f > 0 else -L; xi[b, g] = -f / (.8 * k)
                    fy = N * ny - f * nz; fz = N * nz + f * ny; F[b, 0] += fy; F[b, 1] += fz; C[b] += ry * fz - rz * fy
                    if g == 1: Q += py * fz - pz * fy
                else: xi[b, g] = 0
            for a in range(b):
                dy = X[a, 0] - y; dz = X[a, 1] - z; q = dy * dy + dz * dz; N = 0.
                if q < 4 * r * r:
                    q = math.sqrt(q); ny = dy / q; nz = dz / q; e = (w[a] + w[b]) * r * 1e-3; vy = V[a, 0] - V[b, 0] + e * nz; vz = V[a, 1] - V[b, 1] - e * ny
                    N = .5 * k * (2 * r - q) * 1e-3 - .7 * c * (vy * ny + vz * nz)
                if N > 0:
                    vt = -vy * nz + vz * ny; xb[a, b] += vt * dt; f = -.4 * k * xb[a, b] - .5 * c * vt; L = mu * N
                    if abs(f) > L: f = L if f > 0 else -L; xb[a, b] = -f / (.4 * k)
                    fy = N * ny - f * nz; fz = N * nz + f * ny; F[a, 0] += fy; F[a, 1] += fz; F[b, 0] -= fy; F[b, 1] -= fz
                    q = -r * 1e-3 * (ny * fz - nz * fy); C[a] += q; C[b] += q
                else: xb[a, b] = 0
        if t > .5:                                                         # moteur : droite couple-vitesse ; réducteur irréversible
            o += (sens * Tst * (1 - sens * o / om) + Q) / 2e-4 * dt
            if sens * o < 0 or (t0 > 0 and t < t0 + .25): o = 0.
        th += o * dt
        for b in range(n): V[b] += F[b] / m * dt; w[b] += C[b] / I * dt; X[b] += V[b] * dt * 1e3
        if X[it, 1] > cz + 2 * r * (nb + .75):                             # la balle du haut part dans la tête ; une autre tombe du seau
            libre = True
            for b in range(n):
                if X[b, 0] < hy + 21 and X[b, 1] > 106: libre = False
            if libre: X[it] = np.array([hy, 146.5]); V[it] = 0.; w[it] = 0.; bas[it] = 0.
        if s % 125 == 0: tr[s // 125] = np.array([th, -Q])
    return tr, mont

def cas():                               # tirage fixe : mêmes cas à chaque passage
    R = np.random.default_rng(GRAINE); B = np.random.default_rng(GRAINE + 1000); L = []
    for i in range(N_CAS):
        mu = (.1, .2, .35, .35, .5, .5)[i % 6]
        L.append((mu, R.uniform(39.8, 40.6), R.uniform(-.5, .5), R.uniform(-.5, .5), R.uniform(0., .6), R.uniform(-70, -47),
                  R.uniform(95, 185) if i % 2 else 0., 1.1 if i % 5 == 0 else 0., 2.2 if i % 10 == 7 else B.uniform(.5, 1.6), B.uniform(.5, .75)))
    return L
def un(c):
    mu, d, dy, dz, poids, depart, pause, recul, bosse, t_b = c
    tr, mont = sim(M, W, CY + dy, CZ + dz, d / 2, mu, TR_MIN * math.pi / 30, COUPLE, poids, bosse, t_b, T_FIN + (1.2 if recul else 0), math.radians(depart), math.radians(pause), recul, HY, HZ, ALES)
    q = tr[550:, 1]; tours = (tr[-1, 0] - tr[0, 0]) / 2 / math.pi
    return c, tr[-1, 0] - tr[-200, 0] < .05, tours, mont, float(np.percentile(q, 99))

if __name__ == '__main__':
    M = murs([charge(n) for n in ('foot', 'chute', 'top', 'bowl', 'junction') if os.path.exists(f'{D}/{n}_0.stl')]); W = None; BRAS = 4; ALES = alesage(charge('foot'))
    if TEMOIN:                           # ancienne roue (celle de la v0.9g, ramenée dans le repère du pied) sur le pied testé
        G9 = True; D0, D = D, 'parts9g'; W = roue(charge('crank')); D = D0; G9 = False
    else: w = charge('crank', os.environ.get('ROUE')); W = roue(w); BRAS = bras(w)
    un((.2, 40., 0, 0, .1, -47., 0., 0., 1., .6))                                       # compile avant de lancer les processus
    with mp.get_context('fork').Pool() as pool: R = pool.map(un, cas()[:40] if TEMOIN else cas(), chunksize=2)
    nom = lambda c: f'frottement {c[0]}, balle Ø{c[1]:.1f}, roue {c[2]:+.1f}/{c[3]:+.1f} mm, départ {c[5]:.0f}°'
    cale = [r for r in R if r[1]]
    rate = [r for r in R if not r[1] and r[3] < math.floor(BRAS * r[2]) - 1]     # le premier et le dernier bras peuvent être en cours de montée
    fort = [r for r in R if not r[1] and r[4] > COUPLE_MAX]
    if TEMOIN:
        ko = len(cale) + len(rate) + len(fort)
        print(f"{'OK' if ko else 'ECHEC'} témoin ({TAG}) : l'ancienne roue à bras droits est {'refusée' if ko else 'ACCEPTÉE : le contrôle ne vaut plus rien'} ({len(cale)} blocages, {len(rate)} balles non montées sur {len(R)} cas)")
        sys.exit(0 if ko else 1)
    jeu = jeu360(); serre = jeu[0] < JEU_MIN - .02
    if serre: print(f'ECHEC roue à 4 bras ({TAG}) : jeu {jeu[0]:.2f} mm avec {jeu[1]} à {jeu[2]}° (min {JEU_MIN})')
    if cale: print(f'ECHEC roue à 4 bras ({TAG}) : cale dans {len(cale)} cas sur {len(R)} (ex. {nom(cale[0][0])}) : la balle se coince')
    if rate: print(f'ECHEC roue à 4 bras ({TAG}) : balle non montée dans {len(rate)} cas sur {len(R)} (ex. {nom(rate[0][0])} : {rate[0][3]} balles en {rate[0][2]:.1f} tour)')
    if fort: print(f'ECHEC roue à 4 bras ({TAG}) : couple > {COUPLE_MAX} N·m dans {len(fort)} cas sur {len(R)} (maxi {max(r[4] for r in fort):.2f})')
    if not (cale or rate or fort):
        print(f'OK roue à 4 bras ({TAG}) : monte une balle par bras dans {len(R)} cas (frottement 0,1 à 0,5, Ø39,8 à 40,6, reprise et marche arrière), '
              f'couple {np.median([r[4] for r in R]):.2f} N·m, maxi {max(r[4] for r in R):.2f} (limite {COUPLE_MAX}), jeu sur 360° {jeu[0]:.2f} mm ({jeu[1]})')
    sys.exit(1 if cale or rate or fort or serre else 0)
