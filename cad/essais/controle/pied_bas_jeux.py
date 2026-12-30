"""Banc « pied du bas » : chevauchements entre pièces, tour complet de la manivelle (pas de 2°), montage, stabilité. Usage : python3 pied_bas_jeux.py A"""
import sys, itertools, numpy as np, trimesh, igl
A = sys.argv[1]; L = lambda n: trimesh.load(f'{A}/{n}.stl')
FIX = 'pied_colonne goulotte rallonge socle palier tour reserve vis_fixes'.split(); MOB = 'roue_4bras arbre bras poignee vis_mobiles'.split()
M = {n: L(n) for n in FIX + MOB + ['equerre', 'moteur', 'outils', 'planche', 'godet']}; ax = [0, 32, 45]
def vol(a, b):
    if (a.bounds[0] > b.bounds[1]).any() or (b.bounds[0] > a.bounds[1]).any(): return 0.
    return trimesh.boolean.intersection([a, b], engine='manifold').volume
def dist(P, m): return igl.signed_distance(np.asarray(P, float), np.asarray(m.vertices, float), np.asarray(m.faces, np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0]
def tr(m, T): m = m.copy(); m.apply_transform(T); return m
tl = lambda *v: trimesh.transformations.translation_matrix(v); ro = lambda a: trimesh.transformations.rotation_matrix(np.radians(a), [1, 0, 0], ax)
b = [(x, y, round(vol(M[x], M[y]), 3)) for x, y in itertools.combinations(FIX + MOB + ['godet'], 2)]; print('chevauchements > 0,01 mm³ :', [q for q in b if q[2] > .01] or 'aucun', f'({len(b)} paires)')
b = [(x, y, round(vol(M[x], M[y]), 3)) for x in ('equerre', 'moteur', 'roue_4bras') for y in FIX if y != 'palier']; print('équerre + JGA25 à la place du palier :', [q for q in b if q[2] > .01] or 'aucun chevauchement')
rng = 1; res = {}
for n in MOB:                              # nuage serré sur chaque pièce mobile, tourné ; et l'inverse pour les arêtes des pièces fixes
    p = np.r_[trimesh.sample.sample_surface_even(M[n], 9000, seed=1)[0], M[n].vertices]
    for f in FIX:
        if n == 'arbre' and f == 'palier': continue
        q = np.concatenate([trimesh.transform_points(p, ro(a)) for a in range(0, 360, 2)]); lo, hi = M[f].bounds; k = ((q > lo - 6) & (q < hi + 6)).all(1)
        if not k.any(): continue
        qq = q[k]; d = dist(qq, M[f]); i = int(d.argmin()); res[n, f] = (round(float(d[i]), 2), qq[i].round(1).tolist())
        if len(M[f].vertices) < 60000:
            v = M[f].vertices; r = np.hypot(v[:, 1] - 32, v[:, 2] - 45); v = v[r < 66]
            if len(v): e = float(dist(np.concatenate([trimesh.transform_points(v, ro(a)) for a in range(0, 360, 2)]), M[n]).min()); res[n, f] = (min(res[n, f][0], round(e, 2)), res[n, f][1])
v = max((vol(tr(M[n], ro(a)), M[f]) for n in MOB for f in FIX for a in range(0, 360, 2)), default=0); print(f'tour complet, 180 positions : plus gros chevauchement {v:.4f} mm³')
for k, d in sorted(res.items(), key=lambda t: t[1][0])[:7]: print('  jeu', *k, d[0], 'mm en', d[1])
w = np.r_[trimesh.sample.sample_surface_even(M['roue_4bras'], 9000, seed=1)[0], M['roue_4bras'].vertices]
for dx in (-.3, .3): print(f'  roue décalée de {dx} mm en x : jeu au pied', round(float(min(dist(trimesh.transform_points(w, ro(a)) + [dx, 0, 0], M['pied_colonne']).min() for a in range(0, 90, 2))), 2))
print('bas de la poignée au-dessus de la table :', round(min(tr(M['poignee'], ro(a)).bounds[0][2] for a in range(0, 360, 5)) + 40, 1), 'mm')
# montage : pied et goulotte en place, roue par l'arrière (y +), puis palier + arbre + bras ensemble par le côté
S = ['pied_colonne', 'goulotte', 'tour', 'socle', 'vis_fixes']
def pire(ms, fs, Ts): return max(vol(tr(M[m], T), M[f]) for m in ms for f in fs for T in Ts)
an = {a: pire(['roue_4bras'], S, [tl(0, y, 0) @ ro(a) for y in np.arange(0, 75, 3.)]) for a in range(0, 90, 15)}; print('roue poussée dans la fente, chevauchement selon son angle (°) :', {a: round(x, 2) for a, x in an.items()})
print('palier + arbre + bras, translation en x :', round(pire(['palier', 'arbre', 'bras', 'poignee'], ['pied_colonne', 'goulotte', 'tour', 'socle', 'roue_4bras'], [tl(x, 0, 0) for x in np.arange(0, 45, 1.5)]), 3), 'mm³')
print('tour, translation en y, pied et goulotte en place :', round(pire(['tour'], ['pied_colonne', 'goulotte', 'socle'], [tl(0, -y, 0) for y in np.arange(0, 70, 2.)]), 3), 'mm³')
print('arbre dans le palier par l\'intérieur :', round(pire(['arbre'], ['palier'], [tl(-x, 0, 0) for x in np.arange(0, 60, 2.)]), 3), 'mm³ ; outils :', [(f, round(vol(M['outils'], M[f]), 2)) for f in FIX[:7] + MOB[:4] if vol(M['outils'], M[f]) > .01] or 'passent')
# stabilité
D = dict(pied_colonne=(1.27, 4, .3), goulotte=(1.27, 3, .2), roue_4bras=(1.27, 4, .6), rallonge=(1.27, 4, .15), arbre=(1.27, 4, .4), socle=(1.24, 3, .15), palier=(1.24, 3, .2), tour=(1.24, 3, .15), reserve=(1.24, 3, .12), bras=(1.24, 3, .25), poignee=(1.24, 3, .15), godet=(1.27, 2, 0))
def masse(n): d, p, r = D[n]; V = M[n].volume / 1e3; c = min(V, .9*M[n].area/100*p*.042); return d*(c + (V - c)*r)      # parois pleines + remplissage : estimation
m = {n: masse(n) for n in D}; W = sum(m.values()) - m['godet']; G = sum(m[n] * M[n].center_mass for n in m if n != 'godet') / W; x0, x1, y0, y1 = -98, 50, -108, 58
print('masse estimée (g) :', {n: round(x) for n, x in m.items()}, 'total', round(W), 'centre', G.round(0))
g = .00981; r = .05; X = 82.; print(f'bascule : manivelle tirée vers le haut {W*g*(G[0]-x0)/(X-x0):.1f} N ({W*g*(G[0]-x0)/(X-x0)*r:.2f} N·m), poussée vers le bas {W*g*(x1-G[0])/(X-x1):.1f} N, poussée de côté en y (hauteur 135 mm) {W*g*min(G[1]-y0,y1-G[1])/135:.1f} N')
