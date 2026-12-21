"""Contrôle de la transmission servo -> disque alu cannelé -> pièce imprimée (v0.10), sur les pièces exportées.
Une pièce peut n'avoir ni collision ni jeu anormal et n'être entraînée par RIEN (manivelle d'inclinaison du 11/12 : trou lisse
Ø3,2 à 0,1 mm du bout de la cannelure). Pour chaque servo :
 1. cannelure engagée d'au moins PRISE_SPL mm dans le disque alu ;
 2. disque plaqué contre la pièce imprimée : au moins APPUI mm² de face en contact ;
 3. disque et pièce entraînée à au moins JEU_B mm du dessus du boîtier (sweep9 ne contrôle pas ces paires) ;
 4. au moins 4 vis qui traversent la pièce imprimée ET mordent d'au moins PRISE_VIS mm dans le disque, hors de l'axe.
Usage : cd outils && PARTS=parts10 python3 ctrl_liaison.py   (sortie : OK / ECHEC, code 1 si un ECHEC)."""
import os, sys, numpy as np, trimesh, igl
P = os.environ.get('PARTS', 'parts10')
PRISE_SPL, APPUI, PRISE_VIS, JEU_B = 2.0, 100.0, 2.5, 1.5
# nom, pièce du servo, pièce du disque, pièce entraînée, vis, point de l'axe sur le dessus du boîtier, sens de sortie
CHAINES = [
    ('orientation', 'panmotor', 'panmotor', 'fork', 'forkvis', (0, 50.0, 170.5), (0, 0, 1)),
    ('inclinaison', 'servo', 'horndisc', 'horn', 'hornvis', (17.5, 68.6, 195.95), (1, 0, 0)),
]
def corps(n):
    f = f'{P}/{n}_0.stl'
    return list(trimesh.load(f).split(only_watertight=False)) if os.path.exists(f) else []
def dedans(ms, Q):
    r = np.zeros(len(Q), bool)
    for m in ms:
        r |= igl.signed_distance(Q, m.vertices.astype(float), m.faces.astype(np.int64), sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] < 0
    return r
bad = 0
for nom, s, d, piece, vis, o, u in CHAINES:
    o, u = np.array(o, float), np.array(u, float)
    e1 = np.array([0, 1., 0]); e2 = np.cross(u, e1); pb = []
    ang = np.linspace(0, 2 * np.pi, 24, endpoint=False)
    anneau = lambda r, t: (o + np.multiply.outer(t, u))[:, None, :] + r * (np.cos(ang)[:, None] * e1 + np.sin(ang)[:, None] * e2)[None]
    S, D, F, V = corps(s), corps(d), corps(piece), corps(vis)
    if d == s:   # servo et disque dans le même STL : le disque est le corps qui ne contient pas le boîtier
        S.sort(key=lambda m: -m.volume); S, D = S[:1], S[1:]
    if not (S and D and F and V):
        manque = [n for n, x in ((s, S), (d + ' (disque alu)', D), (piece, F), (vis, V)) if not x]
        print(f"ECHEC servo d'{nom} : {', '.join(manque)} absent(s), rien ne relie la cannelure à {piece}"); bad += 1; continue
    t = np.arange(0.05, 15, 0.1)
    plein = lambda ms, r: dedans(ms, anneau(r, t).reshape(-1, 3)).reshape(len(t), -1).mean(1) > 0.9
    prise = 0.1 * (plein(S, 2.6) & plein(D, 3.6)).sum()
    if prise < PRISE_SPL - 0.05: pb.append(f'cannelure en prise {prise:.1f} mm < {PRISE_SPL} dans le disque')
    h1 = max(((m.vertices - o) @ u).max() for m in D); h0 = min(((m.vertices - o) @ u).min() for m in D)   # faces du disque
    g = np.arange(-13, 13.01, 0.25); a, b = [x.ravel() for x in np.meshgrid(g, g)]
    plan = lambda h: o + h * u + np.outer(a, e1) + np.outer(b, e2)
    appui = 0.0625 * (dedans(D, plan(h1 - 0.05)) & dedans(F, plan(h1 + 0.05))).sum()
    if appui < APPUI: pb.append(f'appui disque/{piece} {appui:.0f} mm² < {APPUI:.0f}')
    jb = min([h0] + [((m.vertices - o) @ u).min() for m in F] if d != s else [h0])   # étrier : le reste de la pièce descend, contrôlé par sweep9
    if jb < JEU_B: pb.append(f'à {jb:.1f} mm du boîtier < {JEU_B}')
    n = 0; mord = []
    for m in V:
        q = m.vertices - o; h = q @ u; r = np.linalg.norm(q.mean(0) - (q.mean(0) @ u) * u)
        m_d = min(h.max(), h1) - max(h.min(), h0)
        if 5 < r < 12 and m_d >= PRISE_VIS - 0.05 and h.max() - h1 >= 2.0: n += 1; mord.append(m_d)
    if n < 4: pb.append(f'{n} vis dans le disque < 4')
    bad += bool(pb)
    print(('ECHEC' if pb else 'OK') + f" servo d'{nom} -> disque alu -> {piece} : cannelure en prise {prise:.1f} mm, appui {appui:.0f} mm², jeu au boîtier {jb:.1f} mm, "
          f"{n} vis (prise {min(mord, default=0):.1f} mm)" + (' — ' + ' ; '.join(pb) if pb else ''))
sys.exit(1 if bad else 0)
