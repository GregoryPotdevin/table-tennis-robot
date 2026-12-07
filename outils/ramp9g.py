"""Variante gouttière (v0.9g, robot derrière la table) : trajet de la balle (Ø40) du bout de la gouttière, par la jonction
et la goulotte courte, jusqu'au dernier tronçon (identique à la v0.9) avant le pied.
Étoile de l'agitateur : un tour complet sans toucher la jonction, le servo ni la goulotte.
Balle libre sur l'axe des conduits ; jeu = distance de sa surface à toutes les pièces ; pente de chaque tronçon.
Usage : python3 ramp9g.py   (depuis outils/, après python3 export.py 9g)"""
import glob, os, json, numpy as np, trimesh
G_Y, G_Z0, PENTE, X0, X1 = -120, 105, 0.04, 54, 762     # = ex9g.scad
CHF = [[0, G_Y + 40, 101], [0, G_Y + 56, 99], [0, -55, 88]]   # au-delà : tronçon -55 -> pied identique à la v0.9 (couvert par interf9/ballpath9)
M = {os.path.basename(f)[:-4]: trimesh.load(f) for f in glob.glob('parts9g/*.stl') if 'star' not in f}   # l'étoile tourne : contrôlée à part
gz = lambda x: G_Z0 + PENTE * (abs(x) - X0)
P = [[x, G_Y, gz(x)] for x in np.linspace(X1 - 25, X0, 200)]
RJ = 28.5        # dans la poche, la balle tourne autour du moyeu de l'étoile (Ø14) : rayon 28,5 -> 1,5 mm de chaque côté
P += list(np.linspace([X0, G_Y, G_Z0], [RJ, G_Y, 101], 15)) + [[RJ * np.cos(t), G_Y + RJ * np.sin(t), 101] for t in np.linspace(0, np.pi / 2, 20)]
P += list(np.linspace([0, G_Y + RJ, 101], CHF[0], 10))   # jonction : entrée, quart de tour dans la poche, sortie
for a, b in zip(CHF[:-1], CHF[1:]): P += list(np.linspace(a, b, 60)[1:])
P = np.array(P)
pentes = [float(round(100 * (a[2] - b[2]) / np.hypot(a[0] - b[0], a[1] - b[1]), 1)) for a, b in zip(CHF[:-1], CHF[1:])]
jeu = {}
for n, m in M.items():
    lo, hi = m.bounds
    near = np.all((P > lo - 30) & (P < hi + 30), axis=1)
    if not near.any(): continue
    q = P[near]; d = trimesh.proximity.closest_point(m, q)[1]
    d = d - 20                       # distance non signée : la balle reste dans les conduits
    i = int(np.argmin(d)); jeu[n] = (round(float(d[i]), 2), [round(float(v)) for v in q[i]])
w = min(jeu.items(), key=lambda kv: kv[1][0])
print('pentes des tronçons (%) :', f'gouttière {PENTE*100}', pentes)
for n, (j, p) in sorted(jeu.items(), key=lambda kv: kv[1][0])[:6]: print(f'{n:10s} jeu {j} mm en {p}')
import manifold3d as mf
man = lambda m: mf.Manifold(mf.Mesh(vert_properties=m.vertices.astype('float32'), tri_verts=m.faces.astype('uint32')))
st = trimesh.load('parts9g/star_0.stl'); vmax = 0
for a in range(0, 120, 5):
    r = st.copy(); r.apply_transform(trimesh.transformations.rotation_matrix(np.radians(a), [0, 0, 1], [0, G_Y, 0]))
    for n in ('junction_0', 'feedmotor_0', 'chute_0'): vmax = max(vmax, (man(r) ^ man(M[n])).volume())
print('étoile : chevauchement maxi sur un tiers de tour', round(vmax, 2), 'mm³')
ok = vmax < 0.5 and w[1][0] > 0 and min(pentes[:-1]) >= 3
print('VERDICT', 'OK' if ok else 'ÉCHEC', f'jeu mini {w[1][0]} mm ({w[0]})')
json.dump(dict(pentes=pentes, jeu=jeu, ok=bool(ok)), open('ramp9g.json', 'w'), ensure_ascii=False)
