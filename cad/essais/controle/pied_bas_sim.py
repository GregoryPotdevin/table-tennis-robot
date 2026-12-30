"""Banc « pied du bas » dans le solveur de contact 3D du robot (outils/file3d.py : mêmes contacts, mêmes grilles de 0,5 mm).
La balle qui dépasse le haut de la rallonge est retirée et reposée au bout de la réserve. Charge : un godet qui ne bouge qu'en hauteur, posé sur la file.
BLOQUÉ : la roue force (> 0,2 N·m, plafond 0,4) et n'avance pas de 3° en 0,5 s. FILE ARRÊTÉE : aucune balle ne sort pendant 2 s de marche (essais sans godet).
Usage : python3 pied_bas_sim.py A [dossier des anciennes pièces]"""
import sys, os, hashlib, math, time, numpy as np, trimesh, igl
from multiprocessing import Pool
from numba import njit
R = os.path.abspath(os.path.dirname(__file__) + '/../../..'); sys.path.insert(0, R + '/outils')
A = os.path.abspath(sys.argv[1]); V = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else None; H = 285.      # avant ctrl_file3d, qui change de dossier
import file3d
from file3d import sd, force
from ctrl_file3d import tirage
from scipy.ndimage import map_coordinates
Z = [([-214, -112, 40], [30, -4, 165]), ([-24, -62, 28], [24, 24, 292]), ([-15, -40, -25], [15, 105, 115])]; O = np.array([z[0] for z in Z], float); G = {}
def grille(a):
    ca = A + '/g_' + hashlib.sha1(b''.join(open(f, 'rb').read() for f in a[0]) + repr(a[1]).encode()).hexdigest()[:12] + '.npy'      # grille gardée tant que les pièces ne changent pas
    if not os.path.exists(ca): np.save(ca, grille0(a))
    return np.load(ca)
def grille0(a):
    fs, (lo, hi) = a; lo = np.array(lo, float); hi = np.array(hi, float); ms = [trimesh.load(f) for f in fs]
    def dist(Q): return np.min([igl.signed_distance(Q, np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] for m in ms], 0)
    def pts(h): return np.stack(np.meshgrid(*[np.arange(lo[i], hi[i] + h / 2, h) for i in range(3)], indexing='ij'), -1)
    C = pts(2.); c = dist(C.reshape(-1, 3)).reshape(C.shape[:3]); F = pts(.5); S = map_coordinates(c, np.moveaxis((F - lo) / 2., -1, 0), order=1, mode='nearest').ravel()
    s = (S > 16.5) & (S < 22.5); S[s] = dist(F.reshape(-1, 3)[s]); return S.reshape(F.shape[:3]).astype(np.float32)
@njit(cache=True, fastmath=True)
def sim(S0, S1, S4, O, r, X, T, dt, mu, th, Tst, tours, mc, zc, ordres, every):
    """ordres : lignes (début, fin, sens) ; sens 1 = marche, 0 = arrêt tenu, -1 = recul. mc : masse posée (kg, 0 = sans godet)."""
    n = X.shape[0]; m = 2.7e-3 * (r / .02) ** 2; I = 2 / 3 * m * r * r * .96; kw = 3e4; cw = .1824 * math.sqrt(kw * m); ns = int(T / dt); om = tours * math.pi / 30
    V = np.zeros((n, 3)); W = np.zeros((n, 3)); F = np.zeros((n, 3)); M = np.zeros((n, 3)); xs = np.zeros((n, 3, 3)); xc = np.zeros((n, 3)); xb = np.zeros((n, n, 3))
    so = np.zeros(80); nso = 0; nt = (ns - 1) // every + 1; tr = np.zeros((nt, n, 3)); Tc = np.zeros(nt); TH = np.zeros(nt); SE = np.zeros(nt); ZC = np.zeros(nt); oc = 0.; vc = 0.
    for s in range(ns):
        t = s * dt; th += oc * dt; ct = math.cos(th); st = math.sin(th); Q = 0.; Fc = -mc * 9.81; se = 0.
        for q in range(ordres.shape[0]):
            if ordres[q, 0] <= t < ordres[q, 1]: se = ordres[q, 2]
        for b in range(n):
            for q in range(3): F[b, q] = 0.; M[b, q] = 0.
            F[b, 2] = -m * 9.81
        for b in range(n):
            x = X[b, 0]; y = X[b, 1]; z = X[b, 2]
            if z < -1.: continue
            for g in range(4):
                if g == 0:
                    if y > -.005: continue
                    d, a1, a2, a3 = sd(S0, O[0, 0], O[0, 1], O[0, 2], x * 1e3, y * 1e3, z * 1e3)
                elif g == 1: d, a1, a2, a3 = sd(S1, O[1, 0], O[1, 1], O[1, 2], x * 1e3, y * 1e3, z * 1e3)
                elif g == 2:
                    if z > .12: continue
                    py = y - .032; pz = z - .045; d, a1, b2, b3 = sd(S4, O[2, 0], O[2, 1], O[2, 2], x * 1e3, 32. + (ct * py - st * pz) * 1e3, 45. + (st * py + ct * pz) * 1e3); a2 = ct * b2 + st * b3; a3 = -st * b2 + ct * b3
                else:
                    if mc == 0. or x * x + y * y > .0004: continue
                    d = (zc - z) * 1e3; a1 = 0.; a2 = 0.; a3 = -1.
                pen = r - d * 1e-3; xi = xs[b, g] if g < 3 else xc[b]
                if pen > 0:
                    rx = -r * a1; ry = -r * a2; rz = -r * a3
                    vx = V[b, 0] + W[b, 1] * rz - W[b, 2] * ry; vy = V[b, 1] + W[b, 2] * rx - W[b, 0] * rz; vz = V[b, 2] + W[b, 0] * ry - W[b, 1] * rx
                    if g == 2: ly = y + ry - .032; lz = z + rz - .045; vy -= oc * lz; vz += oc * ly
                    if g == 3: vz -= vc
                    fx, fy, fz, N = force(a1, a2, a3, pen, vx, vy, vz, xi, kw, cw, mu, dt)
                    F[b, 0] += fx; F[b, 1] += fy; F[b, 2] += fz; M[b, 0] += ry * fz - rz * fy; M[b, 1] += rz * fx - rx * fz; M[b, 2] += rx * fy - ry * fx
                    if g == 2: Q += ly * fz - lz * fy
                    if g == 3: Fc -= fz
                else: xi[0] = 0.; xi[1] = 0.; xi[2] = 0.
            if mc == 0. and z > (.285 + .004):
                if nso < 80: so[nso] = t; nso += 1
                X[b, 2] = -5.
                for q in range(3): V[b, q] = 0.; W[b, q] = 0.
        if se > .5: oc = max(oc + (min(Tst * (1 - oc / om), Tst) + Q) / 2e-4 * dt, 0.)
        elif se < -.5: oc = min(oc + (-Tst * (1 + oc / om) + Q) / 2e-4 * dt, 0.)
        else: oc = 0.
        if mc > 0.: vc += Fc / mc * dt; zc += vc * dt
        for a in range(n):
            if X[a, 2] < -1.: continue
            for b in range(a + 1, n):
                ex = X[a, 0] - X[b, 0]; ey = X[a, 1] - X[b, 1]; ez = X[a, 2] - X[b, 2]; q = ex * ex + ey * ey + ez * ez
                if q < 4 * r * r:
                    di = math.sqrt(q); ex /= di; ey /= di; ez /= di; wx = W[a, 0] + W[b, 0]; wy = W[a, 1] + W[b, 1]; wz = W[a, 2] + W[b, 2]; rx = -r * ex; ry = -r * ey; rz = -r * ez
                    fx, fy, fz, N = force(ex, ey, ez, 2 * r - di, V[a, 0] - V[b, 0] + wy * rz - wz * ry, V[a, 1] - V[b, 1] + wz * rx - wx * rz, V[a, 2] - V[b, 2] + wx * ry - wy * rx, xb[a, b], kw / 2, cw / 2, mu, dt)
                    F[a, 0] += fx; F[a, 1] += fy; F[a, 2] += fz; F[b, 0] -= fx; F[b, 1] -= fy; F[b, 2] -= fz; cx = ry * fz - rz * fy; cy = rz * fx - rx * fz; cz = rx * fy - ry * fx
                    M[a, 0] += cx; M[a, 1] += cy; M[a, 2] += cz; M[b, 0] += cx; M[b, 1] += cy; M[b, 2] += cz
                else: xb[a, b, 0] = 0.; xb[a, b, 1] = 0.; xb[a, b, 2] = 0.
        for b in range(n):
            if X[b, 2] < -1.: continue
            for q in range(3): V[b, q] += F[b, q] / m * dt; W[b, q] += M[b, q] / I * dt; X[b, q] += V[b, q] * dt
        if s % 2000 == 0:                # la main repose une balle au bout de la réserve
            li = -1; pl = True
            for b in range(n):
                if X[b, 2] < -1.: li = b
                elif X[b, 0] < -.126: pl = False
            if pl and li >= 0:
                X[li, 0] = -.166; X[li, 1] = -.081; X[li, 2] = .1455; xs[li] = 0.; xc[li] = 0.; xb[li] = 0.; xb[:, li] = 0.
        if s % every == 0: k = s // every; tr[k] = X; Tc[k] = -Q; TH[k] = th; SE[k] = se; ZC[k] = zc
        if mc > 0. and zc > .270: return so[:nso], tr[:s // every + 1], Tc[:s // every + 1], TH[:s // every + 1], SE[:s // every + 1], ZC[:s // every + 1]
    return so[:nso], tr, Tc, TH, SE, ZC
def zr(x): return 108.4 + (-21 - x) * math.tan(math.radians(8)) + 14.9
def essai(a):
    k, (mu, d, ph, *_), T, mc, ordre, garde = a; g = G[k]; rr = d / 2
    z = 45.
    while sd(g[1], *O[1], 0., -4.5, z)[0] < rr - .1 and z < 70: z += .25
    def roue(ph, y): c, q = math.cos(math.radians(ph)), math.sin(math.radians(ph)); y, w = y - 32, z - 45; return sd(g[2], *O[2], 0., 32 + c*y - q*w, 45 + q*y + c*w)[0]
    y0 = -4.5                                               # départ sans bras enfoncé dans la balle de la chambre : on recule la roue (90° au plus), puis la balle vers l'entrée
    for y0 in (-4.5, -6., -7.5, -9.):
        p = next((ph - i for i in range(91) if roue(ph - i, y0) > rr), None)
        if p is not None: ph = p; break
    assert p is not None, 'départ avec un bras dans la balle'
    nc = 2 if mc else 5
    X = [(0, 0, 97 + (d + .4) * i) for i in range(nc)][::-1] + [(0, y0, z), (0, -46, 66), (0, -81, 106)] + [(x, -81, zr(x) + .6) for x in (-44, -85, -126.5)] + [(0, 0, -5000.)] * 3
    X = np.array(X, float) / 1e3; zc = (97 + (d + .4) * (nc - 1) + rr + .3) / 1e3
    if ordre == 'continu': o = [(.4, 99, 1)]
    elif ordre == 'arrets': o = [(.4 + .73 * i, .4 + .73 * i + .43, 1) for i in range(40)]                            # 0,43 s de marche (~77°), 0,3 s d'arrêt : l'arrêt tombe à des angles variés
    else: o = [y for i in range(20) for y in ((.4 + 2 * i, 1.7 + 2 * i, 1), (1.8 + 2 * i, 1.95 + 2 * i, -1), (2.05 + 2 * i, 2.4 + 2 * i, 1))]  # recul de ~27° au milieu de la montée
    so, tr, C, TH, SE, ZC = sim(*g, O, rr / 1e3, X, T, 6e-6, mu, math.radians(ph), .4, 30., mc / 1e3, zc, np.array(o, float), 500)
    h = 3e-3; w = int(.5 / h); av = SE > .5; bl = None
    for i in range(0, len(C) - w, 10):
        if av[i:i + w].all() and TH[i + w - 1] - TH[i] < math.radians(3) and C[i + 20:i + w].mean() > .2: bl = i * h; break
    if ordre == 'arrets' and bl is None:                                                                              # phases de marche courtes : bloquée si deux phases de suite n'avancent pas
        q = [(TH[int(b / h) - 1] - TH[int(a / h)], a) for a, b, _ in o if b < len(C) * h]; bl = next((a for (u, _), (v, a) in zip(q, q[1:]) if u < math.radians(3) and v < math.radians(3)), None)
    ar = None
    if not mc and bl is None:
        cu = np.cumsum(av) * h; ts = [0.] + [cu[min(int(t / h), len(cu) - 1)] for t in so] + [cu[-1]]; e = max(np.diff(ts)); ar = e > 2.0
    p = tr[:, :, :].reshape(-1, 3); p = p[(p[:, 2] > 0) & (p[:, 1] > -70) & (p[:, 1] < -.01) & (abs(p[:, 0]) < .012)] * 1e3; p = p[(p[:, 2] > 62)][::5] if garde else None
    pos = None if bl is None else [q.round(0).tolist() for q in tr[min(int(bl / h) + 60, len(tr) - 1)] * 1e3 if q[2] > 0 and abs(q[1]) < 45 and q[2] < 160]
    ok = C[av[:len(C)]]; q99 = float(np.percentile(ok, 99)); med = float(np.median(ok))
    return dict(k=k, c=(mu, d, round(ph)), mc=mc, o=ordre, n=len(so), tours=float((TH[-1] - TH[0]) / 2 / math.pi), bl=bl, ar=bool(ar), zc=float(ZC[-1] * 1e3), q99=q99, med=med, pos=pos, p=p)
def bilan(t, L):
    b = [a for a in L if a['bl'] is not None]; r = [a for a in L if a['ar']]
    par = {m: f"{sum(a['bl'] is not None for a in L if a['c'][0] == m)}/{sum(a['c'][0] == m for a in L)}" for m in sorted({a['c'][0] for a in L})}
    bon = [a for a in L if a['bl'] is None]
    print(f"{t} : BLOQUÉ {len(b)} sur {len(L)}, file arrêtée {len(r)} ; par frottement {par} ; sorties {sum(a['n'] for a in L)} pour {sum(a['tours'] for a in L)*4:.0f} bras ; couple médian {np.median([a['med'] for a in bon] or [0]):.3f}, 99e centile (médiane / pire des essais non bloqués) {np.median([a['q99'] for a in bon] or [0]):.2f} / {max([a['q99'] for a in bon] or [0]):.2f} N·m", flush=True)
    for a in b[:4]: print('    ', a['c'], a['o'], f"{a['mc']} g à {a['bl']:.1f} s, balles (x, y, z) :", a['pos'][:4])
if __name__ == '__main__':
    T0 = time.time(); f = lambda D, *n: [f'{D}/{x}.stl' for x in n]
    J = {'neuf': [f(A, 'goulotte', 'reserve'), f(A, 'pied_colonne', 'rallonge'), f(A, 'roue_4bras')]}
    if V: J['26/12'] = [f(V, 'goulotte26') + f(A, 'reserve'), f(V, 'pied26') + f(A, 'rallonge'), f(A, 'roue_4bras')]; J['main'] = [f(V, 'goulotte_main') + f(A, 'reserve'), f(V, 'pied_main') + f(A, 'rallonge'), f(V, 'roue_main')]
    with Pool(4) as p: g = p.map(grille, [(q, z) for k in J for q, z in zip(J[k], Z)], 1)
    for i, k in enumerate(J): G[k] = g[3 * i:3 * i + 3]
    print(f'grilles {time.time() - T0:.0f} s', flush=True); essai(('neuf', (.2, 40., -45.), .6, 0, 'continu', 0)); essai(('neuf', (.2, 40., -45.), .6, 5, 'continu', 0))
    t = tirage(1, 135); D = t[:90]; e = [c for c in t if c[0] >= .45][:40]
    lots = [('neuf, sans charge', [('neuf', c, 7., 0, 'continu', 1) for c in D]), ('neuf, arrêts et départs', [('neuf', c, 6., 0, 'arrets', 0) for c in D[:45]]), ('neuf, petits reculs', [('neuf', c, 6., 0, 'recul', 0) for c in D[:45]])]
    lots += [(f'neuf, godet {m} g', [('neuf', c, 3.5, m, 'continu', 0) for c in tirage(10 + m, 45)]) for m in (5, 45, 140)] + [('neuf, godet 140 g, arrêts et départs', [('neuf', c, 5., 140, 'arrets', 0) for c in D[:45]])]
    if V: lots += [('pied et goulotte du 26/12, roue à crochets', [('26/12', c, 6., 0, 'continu', 0) for c in e]), ('pied, goulotte et roue de main', [('main', c, 6., 0, 'continu', 0) for c in D[:45]])]
    if V: lots += [(f'pied et goulotte du 26/12, godet {m} g, {o}', [('26/12', c, 3.5 if o == 'continu' else 5., m, o, 0) for c in e]) for m, o in ((45, 'continu'), (140, 'continu'), (45, 'arrets'), (140, 'arrets'))] + [('neuf, godet 140 g, mêmes tirages', [('neuf', c, 3.5, 140, 'continu', 0) for c in e])]
    seul = os.environ.get('LOTS'); lots = [l for i, l in enumerate(lots) if not seul or str(i) in seul.split(',')]
    with Pool(4) as p:
        for n, j in lots:
            L = p.map(essai, j, 1); bilan(n, L)
            q = [a['p'] for a in L if a['p'] is not None and len(a['p'])]
            if q:
                q = np.concatenate(q); m = trimesh.load(f'{A}/planche.stl'); d = igl.signed_distance(q, np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]; print(f'    bord du trou de la planche du robot : surface de balle à {d.min() - 20.25:.1f} mm au plus près')
            print(f'    ({time.time() - T0:.0f} s)', flush=True)
