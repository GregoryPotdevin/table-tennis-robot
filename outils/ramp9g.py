"""Variante gouttière (v0.9g) : trajet de la balle (Ø40) du bout de la gouttière à la chambre, puis montée de la pile.
1) gouttière -> jonction (quart de tour autour du moyeu de l'étoile) -> trou de chute -> goulotte -> entrée du pied ;
2) colonne rallongée par la rehausse : balle sur l'axe, de la chambre jusqu'au coude ;
3) étoile de l'agitateur : un tiers de tour sans toucher la jonction, le servo ni la goulotte ;
4) pile : nombre de balles empilées et effort sur la roue à 4 bras.
Balle libre sur l'axe des conduits ; jeu = distance de sa surface aux pièces (non signée : la balle reste dans les conduits).
Usage : python3 ramp9g.py   (depuis outils/, après python3 export.py 9g)"""
import glob, os, json, math, numpy as np, trimesh
# = ex9g.scad
Y_E = 127; G_Y = Y_E - 31; G_Z0 = -40; PENTE = 0.04; X0, X1 = 64, 762
J_R, J_F, RJ = 60, -65, 39
J_Y = G_Y; J_X = 0              # jonction sur l'axe de la gouttière et de la table
TH = math.degrees(math.atan2(J_Y, J_X)); AH = TH - 180; R_P = TH - 270; Z_P = -153
COL_TOP = 182                                         # début de l'arc du coude (ballpath9 prend le relais)
def pied(p):                                          # repère du pied -> monde
    a = math.radians(R_P); x, y, z = p
    return [x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z + Z_P]
M = {os.path.basename(f)[:-4]: trimesh.load(f) for f in glob.glob('parts9g/*.stl') if 'star' not in f and 'crank' not in f}   # l'étoile tourne (contrôlée à part) ; la roue à 4 bras pousse la balle
gz = lambda x: G_Z0 + PENTE * (abs(x - J_X) - X0)
zb = J_F + 21                                          # centre de la balle dans la poche
a_in = math.asin((G_Y - J_Y) / RJ)                     # entrée dans la poche (la gouttière arrive sur le moyeu, côté +X)
P = [[x, G_Y, gz(x)] for x in np.linspace(J_X + X1 - 25, J_X + X0, 200)]
P += list(np.linspace([J_X + X0, G_Y, G_Z0], [J_X + RJ * math.cos(a_in), G_Y, zb], 15))
P += [[J_X + RJ * math.cos(t), J_Y + RJ * math.sin(t), zb] for t in np.linspace(a_in, math.radians(AH), 40)]
CH = [pied([0, -57, zb - Z_P]), pied([0, -57, 58]), pied([0, -50, 58 - 10 * 7 / 41])]   # chute verticale, puis tronçon v0.9 jusqu'à 50 mm de l'axe (au-delà : entrée du pied v0.9)
for a, b in zip(CH[:-1], CH[1:]): P += list(np.linspace(a, b, 40)[1:])
NJ = len(P)
P += [[0, 0, z] for z in np.arange(Z_P + 45.5, COL_TOP, 4)]   # pile dans la colonne (pied + rehausse + coude)
P = np.array(P)
pente = round(100 * (CH[1][2] - CH[2][2]) / math.hypot(CH[1][0] - CH[2][0], CH[1][1] - CH[2][1]), 1)
jeu = {}
for n, m in M.items():
    lo, hi = m.bounds
    near = np.all((P > lo - 30) & (P < hi + 30), axis=1)
    if not near.any(): continue
    q = P[near]; d = trimesh.proximity.closest_point(m, q)[1] - 20
    i = int(np.argmin(d)); jeu[n] = (round(float(d[i]), 2), [round(float(v)) for v in q[i]])
w = min(jeu.items(), key=lambda kv: kv[1][0])
print(f'gouttière {PENTE*100} % ; chute verticale {round(zb - CH[1][2])} mm ; tronçon d\'entrée {pente} %')
for n, (j, p) in sorted(jeu.items(), key=lambda kv: kv[1][0])[:8]: print(f'{n:10s} jeu {j} mm en {p}')
import manifold3d as mf
man = lambda m: mf.Manifold(mf.Mesh(vert_properties=m.vertices.astype('float32'), tri_verts=m.faces.astype('uint32')))
st = trimesh.load('parts9g/star_0.stl'); vmax = 0
for a in range(0, 120, 5):
    r = st.copy(); r.apply_transform(trimesh.transformations.rotation_matrix(np.radians(a), [0, 0, 1], [J_X, J_Y, 0]))
    for n in ('junction_0', 'feedmotor_0', 'chute_0'): vmax = max(vmax, (man(r) ^ man(M[n])).volume())
print('étoile : chevauchement maxi sur un tiers de tour', round(vmax, 2), 'mm³')
# pile : balles de la chambre (centre Z_P + 45, chambre du pied à z 45 depuis le 9/12) au haut du coude
arc = 50 * math.radians(77)                            # arc du coude jusqu'à la sortie (R 50, 77°)
n9 = int((COL_TOP - 45) / 40 + arc / 40) + 1; ng = int((COL_TOP - (Z_P + 45)) / 40 + arc / 40) + 1
F = ng * 2.7e-3 * 9.81; C = F * 0.040
print(f'pile : {ng} balles (v0.9 : {n9}) ; poids soulevé {round(F, 2)} N ; couple sur la roue (bras 40 mm) {round(C*1000, 1)} mN·m = {round(C/0.0981, 2)} kg·cm')
ok = vmax < 0.5 and w[1][0] > 0
print('VERDICT', 'OK' if ok else 'ÉCHEC', f'jeu mini {w[1][0]} mm ({w[0]})')
json.dump(dict(pente=pente, jeu=jeu, pile=ng, couple_Nm=C, ok=bool(ok)), open('ramp9g.json', 'w'), ensure_ascii=False)
