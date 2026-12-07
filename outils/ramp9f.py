"""Variante filet (v0.9f) : trajet de la balle (Ø40) du bout de la gouttière jusqu'à la chambre du pied.
Balle libre sur l'axe des conduits ; jeu = distance de sa surface à toutes les pièces ; pente de chaque tronçon.
Usage : python3 ramp9f.py   (depuis outils/, après python3 export.py 9f)"""
import glob, os, json, numpy as np, trimesh
G_Y, G_Z0, PENTE, X0, X1 = -300, 128, 0.04, 26, 762
CHF = [[0, G_Y, G_Z0], [0, -224, 118], [0, -106, 106], [0, -55, 88]]   # au-delà : tronçon -55 -> pied identique à la v0.9 (couvert par interf9/ballpath9)
M = {os.path.basename(f)[:-4]: trimesh.load(f) for f in glob.glob('parts9f/*.stl')}
gz = lambda x: G_Z0 + PENTE * (abs(x) - X0)
P = [[x, G_Y, gz(x)] for x in np.linspace(X1 - 25, X0, 200)] + [[0, G_Y, G_Z0]]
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
ok = w[1][0] > 0 and min(pentes[:-1]) >= 3
print('VERDICT', 'OK' if ok else 'ÉCHEC', f'jeu mini {w[1][0]} mm ({w[0]})')
json.dump(dict(pentes=pentes, jeu=jeu, ok=bool(ok)), open('ramp9f.json', 'w'), ensure_ascii=False)
