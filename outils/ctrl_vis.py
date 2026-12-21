"""Contrôles d, e et c (trous) : vis du modèle v0.9.
Les vis factices sont dessinées par vis_m3() (cad/tete/systeme_v9.scad), qui les annonce par un écho « VIS; » :
nom, point d'appui sous la tête, sens tête -> pointe, longueur nominale, type de tête. Pour chaque vis :
 d. longueur en prise >= 2,5 mm (filet dans un trou Ø2,5-3 ou insert : INSERT_L premiers mm d'un trou Ø4), marge en fond de
    trou >= 0,5 mm, la tige ne traverse aucune pièce et ne déborde pas dans le passage de la balle ; « M3×NN » de la notice
    (BUY, BAG, STEPS) = longueur du modèle ;
 e. accès de la clé : cylindre Ø5 libre >= 60 mm dans l'axe, au-dessus de la tête, avec les pièces présentes à l'étape de
    montage (ETAPE) ; sinon la notice doit annoncer la clé coudée à cette étape ;
 c. matière autour du trou dans chaque pièce IMPRIMÉE traversée : >= 1,6 mm (vis de passage), >= 2 mm (autotaraudeuse, insert).
Usage : cd outils && python3 ctrl_vis.py   (PARTS=dossier des pièces, SCAD=fichier ex9 pour les échos, NOTICE=index.html).
Sortie : lignes OK / AVERT / ECHEC ; code 1 si un ECHEC."""
import os, re, sys, glob, subprocess, tempfile, numpy as np, trimesh, igl
from oscad import OPENSCAD
ICI = os.path.dirname(os.path.abspath(__file__))
P = os.environ.get('PARTS', os.path.join(ICI, 'parts9'))
SCAD = os.environ.get('SCAD', os.path.join(ICI, '..', 'cad', 'assemblage', 'ex9.scad'))
NOTICE = os.environ.get('NOTICE', os.path.join(ICI, '..', 'notice', 'index.html'))
PRISE_MIN, FOND_MIN, ACCES_MIN = 2.5, 0.5, 60.0
INSERT_L = 4.0                       # longueur des inserts M3 (4 à 5 mm : À MESURER) ; on prend le pire cas
R_BALLE = 20.3
V10 = os.path.basename(P) == 'parts10'
VIS_PIECES = {'forkvis', 'hornvis', 'srvvis', 'escvis', 'axlevis', 'headvis', 'basevis', 'linkvis'}
ACHAT = {'horn', 'panmotor', 'escnut', 'servo', 'esc', 'motor', 'nfc', 'proxtir', 'prox', 'feedprox'} if not V10 else {'horndisc', 'panmotor', 'escnut', 'pannut', 'servo', 'esc', 'motor', 'proxtir', 'prox', 'feedprox'}   # pas imprimées : pas de contrôle de paroi (en v10 horn est imprimé !)
IGNORE = {'tyre', 'hub', 'clamp', 'crank', 'plate', 'clip', 'clipfix', 'clippan', 'cliptilt', 'grommet'}
TETE_H = {'cyl': 3.0, 'bombee': 1.65, 'fraisee': 0.0, 'aucune': 0.0}
TILT = {'servo', 'srvvis', 'esc', 'escsup', 'escvis', 'escnut', 'headvis', 'frame', 'front', 'sleeve', 'ringn', 'prox', 'mplate',
        'motor', 'nfc', 'nfcclip', 'proxtir', 'suptir', 'hub', 'tyre', 'clamp'}
TETE_SEULE = TILT - {'servo', 'srvvis', 'esc', 'escsup', 'escvis', 'escnut'}
SOCLE = {'foot', 'elbow', 'top', 'chute', 'bowl', 'base', 'bracket', 'liftmotor', 'ptfe', 'feedmotor', 'cradle', 'battery'}
# pièces présentes quand on pose chaque vis (ordre de la notice) ; None = robot entier
ETAPE = {
    'palonnier inclinaison': ({'forkr', 'horn', 'servo'}, 'v9-servo'),           # à l'établi, servo hors du berceau
    'pattes servo inclinaison': (TILT | {'forkr', 'horn'}, 'v9-servo'),          # tête montée, pas encore sur l'étrier
    'etrier sur palonnier orientation': ({'fork', 'panmotor'}, 'v9-etrier'),     # à l'établi
    'bras droit sur traverse': (None, 'v9-etrier'),
    'pattes servo orientation': ({'elbow', 'panmotor'}, 'v9-coude'),             # coude pas encore sur la colonne
    'coude sur colonne': (SOCLE | {'panmotor'}, 'v9-coude'),
    'ESC fraisee': ({'escsup', 'esc'}, 'v9-etrier'),                             # à l'établi, vis prisonnières du support
    'bride haute + support ESC': (None, 'v9-etrier'),
    'bride basse E': (TETE_SEULE, 'arriere9'),
    'plaque avant D': (TETE_SEULE - {'nfc', 'nfcclip', 'proxtir', 'suptir'} | {'front'}, 'plaque-avant'),
    'clip NFC': ({'front', 'nfcclip', 'nfc'}, 'v9-tir'),
    'capteur de tir': ({'front', 'suptir', 'proxtir'}, 'v9-tir'),
    'carte capteur de tir': ({'suptir', 'proxtir'}, 'v9-tir'),
    'pivot sans tete': (None, 'v9-etrier'),
} if not V10 else {
    'plaque avant D v10': (TETE_SEULE - {'proxtir', 'suptir'} | {'front'}, None),
    'bride basse E v10': (TETE_SEULE, None),
    'capteur de tir v10': ({'front', 'suptir', 'proxtir'}, None),
    'carte capteur de tir v10': ({'suptir', 'proxtir'}, None),
    'bride haute + support ESC v10': (None, None),
    'ESC fraisee v10': ({'escsup', 'esc'}, None),
    'etrier sur palonnier orientation v10': ({'fork', 'panmotor'}, None),
    'bride servo inclinaison v10': ({'fork', 'servo', 'tiltclamp', 'panmotor', 'elbow'}, None),
    'manivelle sur disque alu v10': ({'servo', 'horn', 'horndisc'}, None),         # à l'établi, avant la biellette
    'biellette pied v10': ({'servo', 'horn', 'horndisc', 'link'}, None),
    'biellette tete v10': (None, None),
    'pivots sans tete v10': (None, None),
    'pince servo orientation v10': ({'elbow', 'panmotor', 'pannut'}, None),
    'coude sur colonne v10': (SOCLE | {'panmotor'}, None),
}
OUTIL_R = {'pivot sans tete': 1.0, 'pivots sans tete v10': 1.0}   # clé Allen de 1,5 (vis sans tête) au lieu d'une clé de 2,5 (Ø5)
# cas assumés (liste blanche commentée) : (nom, contrôle) -> (état, raison)
BLANCHE = {
    ('palonnier inclinaison', 'fond'): ('AVERT', "EN ATTENTE DE MESURE : pointe au ras du boîtier du servo si les trous du palonnier "
                                         "sont débouchants (épaisseur modélisée 2,5 mm) ; raccourcir si elle touche"),
    ('palonnier inclinaison', 'prise'): ('AVERT', "EN ATTENTE DE MESURE : épaisseur réelle du palonnier alu Ø20 (2,5 mm modélisés)"),
    ('pivot sans tete', 'fond'): ('OK', 'vis de pression : elle appuie sur le pivot, c\'est voulu'),
    ('ESC fraisee', 'fond'): ('OK', 'dépasse de l\'écrou nylstop dans l\'air (voulu)'),
    ('pivots sans tete v10', 'fond'): ('OK', 'vis de pression : appuie sur les pivots Ø8 (voulu)'),
    ('ESC fraisee v10', 'fond'): ('OK', 'dépasse de l\'écrou nylstop dans l\'air (voulu)'),
    ('pince servo orientation v10', 'fond'): ('OK', 'dépasse de l\'écrou nylstop dans l\'air (voulu)'),
}
# où chaque vis est décrite dans la notice : (tableau, identifiant) ; la longueur du modèle doit y être écrite « M3×L »
NOTICE_REF = {} if V10 else {
    'palonnier inclinaison': [('BUY', 'm3horn'), ('STEPS', 'v9-servo')],
    'pattes servo inclinaison': [('BUY', 'm3horn'), ('STEPS', 'v9-servo')],
    'etrier sur palonnier orientation': [('BUY', 'hornpan'), ('BUY', 'm3v9'), ('STEPS', 'v9-etrier')],
    'bras droit sur traverse': [('BUY', 'm3v9'), ('STEPS', 'v9-etrier')],
    'pattes servo orientation': [('STEPS', 'v9-coude')],
    'coude sur colonne': [('BUY', 'm3v9'), ('STEPS', 'v9-coude')],
    'ESC fraisee': [('BUY', 'm3esc'), ('STEPS', 'v9-etrier')],
    'bride haute + support ESC': [('BUY', 'm3esc'), ('STEPS', 'v9-etrier')],
    'bride basse E': [('BAG', 'E')],
    'plaque avant D': [('BAG', 'D')],
    'clip NFC': [('BUY', 'm3fhc'), ('STEPS', 'v9-tir')],
    'capteur de tir': [('BUY', 'm3v9'), ('STEPS', 'v9-tir')],
    'carte capteur de tir': [('STEPS', 'v9-tir')],
    'pivot sans tete': [('BUY', 'm3v9'), ('STEPS', 'v9-etrier')],
}
bad = 0
def out(etat, msg):
    global bad; bad += etat == 'ECHEC'; print(etat, msg, flush=True)

# ---- vis du modèle (échos) ----
f = tempfile.mktemp(suffix='.echo')
subprocess.run([*OPENSCAD(), '-o', f, '-D', 'which="visall"', SCAD], capture_output=True)
V = []
for l in open(f, encoding='utf-8', errors='replace'):
    m = re.search(r'"VIS;([^;]+);([^;]+);([^;]+);([^;]+);(\w+)"', l)
    if m: V.append(dict(nom=m.group(1), p=np.array(eval('[' + m.group(2) + ']'), float), u=np.array(eval('[' + m.group(3) + ']'), float),
                        L=float(m.group(4)), tete=m.group(5)))
if not V: out('ECHEC', 'aucune vis annoncée par le modèle (échos « VIS; »)'); sys.exit(1)
for v in V: v['u'] /= np.linalg.norm(v['u'])

M = {}
for fn in sorted(glob.glob(P + '/*.stl')):
    n = os.path.basename(fn)[:-4]; t = n.rsplit('_', 1)[0]
    if t in VIS_PIECES or t in IGNORE: continue
    M[n] = trimesh.load(fn)
typ = lambda n: n.rsplit('_', 1)[0]
def dedans(n, Q):   # points dans la pièce n (nombre d'enroulement)
    m = M[n]; lo, hi = m.bounds; r = np.zeros(len(Q), bool)
    s = ((Q > lo - 0.01) & (Q < hi + 0.01)).all(1)
    if s.any():
        r[s] = igl.signed_distance(Q[s], m.vertices.astype(float), m.faces.astype(np.int64),
                                   sign_type=igl.SIGNED_DISTANCE_TYPE_FAST_WINDING_NUMBER)[0] < 0
    return r
def repere(u):
    a = np.array([1., 0, 0]) if abs(u[0]) < 0.9 else np.array([0, 1., 0])
    e1 = np.cross(u, a); e1 /= np.linalg.norm(e1); return e1, np.cross(u, e1)
K = 12; ANG = np.linspace(0, 2 * np.pi, K, endpoint=False)
for v in V:
    e1, e2 = repere(v['u']); v['e'] = (e1, e2)
    v['pres'] = [n for n in M if (np.abs(M[n].bounds.mean(0) - v['p']) < M[n].extents / 2 + v['L'] + 8).all()]

# ---- d : prise, fond, débordement ; c : matière autour des trous ----
groupes = {}
for v in V:
    p, u, L = v['p'], v['u'], v['L']; e1, e2 = v['e']
    ts = np.arange(0.05, L + 3.01, 0.1)
    ax = p + np.outer(ts, u)
    ring = lambda rho: (ax[:, None, :] + rho * (np.cos(ANG)[None, :, None] * e1 + np.sin(ANG)[None, :, None] * e2)).reshape(-1, 3)
    cls = np.array(['vide'] * len(ts), dtype=object); qui = [None] * len(ts)
    plein = np.zeros(len(ts), bool); pl_qui = [None] * len(ts)
    for n in v['pres']:
        ins = dedans(n, ax)
        for i in np.where(ins & ~plein)[0]: plein[i] = True; pl_qui[i] = n
        f145 = dedans(n, ring(1.53)).reshape(len(ts), K).mean(1) >= 0.5
        f185 = dedans(n, ring(1.85)).reshape(len(ts), K).mean(1) >= 0.5
        f225 = dedans(n, ring(2.25)).reshape(len(ts), K).mean(1) >= 0.5
        for i in range(len(ts)):
            c = 'filet' if f145[i] else 'passage' if f185[i] else 'insert' if f225[i] else None
            if c and (cls[i] == 'vide' or ['vide', 'insert', 'passage', 'filet'].index(c) > ['vide', 'insert', 'passage', 'filet'].index(cls[i])):
                cls[i] = c; qui[i] = n
    dans = ts <= L - 0.05
    if v['tete'] == 'fraisee': dans &= ts > 1.65
    prise = 0.1 * (dans & (cls == 'filet') & ~plein).sum()   # filet : trou plus petit que la vis (Ø2,5-3 : autotaraudeuse, taraudé, palonnier alu, écrou)
    i = 0
    while i < len(ts):   # inserts : les INSERT_L premiers mm de chaque trou Ø4
        if cls[i] == 'insert':
            j = i
            while j + 1 < len(ts) and cls[j + 1] == 'insert': j += 1
            prise += max(0.0, min(L, ts[i] - 0.05 + INSERT_L) - max(ts[i] - 0.05, 0.0))
            i = j + 1
        else: i += 1
    kp = np.where(plein)[0]; t_plein = ts[kp[0]] - 0.05 if len(kp) else None
    fond = (t_plein - L) if t_plein is not None else None
    tip = p + u * L
    balle = (np.hypot(tip[0], tip[1]) < R_BALLE + FOND_MIN and 25 < tip[2] < 160)   # pointe dans la colonne de balles
    v['fond'] = fond; v['prise'] = prise; v['cls'] = cls; v['qui'] = qui; v['ts'] = ts
    nom = v['nom']; g = groupes.setdefault(nom, dict(prise=99, fond=99, pb=[], n=0, L=L, tete=v['tete'], obst=set())); g['n'] += 1
    g['prise'] = min(g['prise'], prise); g['fond'] = min(g['fond'], 99 if fond is None else fond)
    if fond is not None and fond < FOND_MIN: g['obst'].add(typ(pl_qui[kp[0]]))
    if balle: g['pb'].append('pointe dans le passage de la balle')
    # c : matière autour du trou, pièces imprimées seulement
    for n in set(x for x in qui if x):
        if typ(n) in ACHAT: continue
        sel = np.array([q == n for q in qui]) & dans & ~plein
        if not sel.any(): continue
        c = 'filet' if (cls[sel] == 'filet').any() else 'insert' if (cls[sel] == 'insert').any() else 'passage'
        mini = 2.0 if c in ('filet', 'insert') else 1.6
        rh = {'filet': 1.3, 'insert': 2.0, 'passage': 1.7}[c]
        tsel = ts[sel]; garde = (tsel >= tsel.min() + 1.0) & (tsel <= tsel.max() - 1.0)   # 1 mm à l'entrée et à la sortie du trou : surfaces courbes, chanfreins
        axs = (ax[sel][garde] if garde.any() else ax[sel][len(tsel) // 2:len(tsel) // 2 + 1])[::2]
        # paroi par couche (plus grand rayon jusqu'où tout le tour est plein), puis MÉDIANE sur la profondeur : les entrées sur
        # une surface courbe (jupe du coude, palier) amincissent quelques couches sans être une paroi mince
        couche = np.full(len(axs), mini)
        for rho in np.arange(rh + 0.15, rh + mini + 0.01, 0.15):
            Q = (axs[:, None, :] + rho * (np.cos(ANG)[None, :, None] * e1 + np.sin(ANG)[None, :, None] * e2)).reshape(-1, 3)
            ok = dedans(n, Q).reshape(len(axs), K).all(1)
            couche = np.where(~ok & (couche >= mini), rho - rh - 0.15, couche)
        worst = float(np.median(couche))
        if worst < mini:
            g.setdefault('paroi', []).append((typ(n), round(worst, 2), mini, c))
for nom, g in groupes.items():
    L = g['L']; nominal = f"M3×{L:g}".replace('.', ',') if L != 4.9 else 'M3×5'
    msgs = []; etat = 'OK'
    if g['prise'] < PRISE_MIN - 0.05:
        e, why = BLANCHE.get((nom, 'prise'), ('ECHEC', ''))
        etat = e if e == 'ECHEC' or etat == 'OK' else etat; msgs.append(f"en prise {g['prise']:.1f} mm < {PRISE_MIN}" + (f' : {why}' if why else ''))
    if g['fond'] < FOND_MIN:
        if g['fond'] < -0.05 and (nom, 'fond') not in BLANCHE: etat = 'ECHEC'; msgs.append(f"traverse {'/'.join(sorted(g['obst']))} ({g['fond']:.1f} mm)")
        else:
            e, why = BLANCHE.get((nom, 'fond'), ('ECHEC', ''))
            if e == 'ECHEC': etat = 'ECHEC'; msgs.append(f"marge en fond {g['fond']:.1f} mm < {FOND_MIN} ({'/'.join(sorted(g['obst']))})")
            else:
                if e == 'AVERT' and etat == 'OK': etat = 'AVERT'
                msgs.append(f"fond {g['fond']:.1f} mm : {why}")
    for x in g['pb']: etat = 'ECHEC'; msgs.append(x)
    for (pc, w, mini, c) in g.get('paroi', []): etat = 'ECHEC'; msgs.append(f"paroi de {pc} autour du trou ({c}) {w:.2f} mm < {mini}")
    out(etat, f"vis {nom} ({g['n']} × {nominal} {g['tete']}) : en prise {g['prise']:.1f} mm, fond {'> 3' if g['fond'] >= 3 else format(g['fond'], '.1f')} mm" + (' — ' + ' ; '.join(msgs) if msgs else ''))

# ---- e : accès de la clé ----
html = open(NOTICE, encoding='utf-8').read()
def entrees(tab):
    m = re.search(r'const ' + tab + r'=\[(.*?)\];', html, re.S)
    return {re.search(r'\b(?:id|l):"([^"]+)"', l).group(1): l for l in m.group(1).split('\n') if re.search(r'\b(?:id|l):"([^"]+)"', l)} if m else {}
T = {t: entrees(t) for t in ('BUY', 'BAG', 'STEPS')}
acces = {}
for v in V:
    pres, etape = ETAPE.get(v['nom'], (None, None))
    noms = [n for n in M if pres is None or typ(n) in pres]
    r = OUTIL_R.get(v['nom'], 2.5); e1, e2 = v['e']
    s0 = v['p'] - v['u'] * TETE_H[v['tete']]
    ts = np.arange(0.5, ACCES_MIN + 0.01, 1.0)
    Q = s0[None, :] - np.outer(ts, v['u'])
    Q = np.vstack([Q] + [Q + r * (np.cos(a) * e1 + np.sin(a) * e2) for a in np.linspace(0, 2 * np.pi, 8, endpoint=False)])
    bloc = np.zeros(len(Q), bool); par = {}
    for n in noms:
        b = dedans(n, Q)
        if b.any(): par[n] = b; bloc |= b
    tb = np.tile(ts, 9)[bloc]; libre = float(tb.min() - 0.5) if len(tb) else ACCES_MIN
    obst = min(par, key=lambda n: np.tile(ts, 9)[par[n]].min()) if par else None
    a = acces.setdefault(v['nom'], [ACCES_MIN, None, etape]); 
    if libre < a[0]: a[0] = libre; a[1] = obst
for nom, (libre, obst, etape) in acces.items():
    if libre >= ACCES_MIN: out('OK', f'accès clé {nom} : ≥ {ACCES_MIN:.0f} mm libres'); continue
    txt = T['STEPS'].get(etape, '')
    if re.search(r'coudée', txt): out('OK', f'accès clé {nom} : {libre:.0f} mm libres (bloqué par {typ(obst)}) — clé coudée annoncée à l\'étape « {etape} »')
    else: out('ECHEC', f'accès clé {nom} : {libre:.0f} mm libres (bloqué par {typ(obst)}) et la notice n\'annonce pas de clé coudée à l\'étape « {etape} »')

# ---- d : nomenclature (notice) <-> modèle ----
for nom, refs in NOTICE_REF.items():
    g = groupes.get(nom)
    if not g: out('ECHEC', f'vis « {nom} » attendue dans le modèle'); continue
    L = 5 if g['L'] == 4.9 else g['L']; motif = f'M3×{L:g}'
    for tab, ident in refs:
        txt = T[tab].get(ident)
        if txt is None: out('ECHEC', f'notice : {tab} « {ident} » introuvable (vis {nom})'); continue
        if not re.search(re.escape(motif) + r'(?!\d)', txt):
            out('ECHEC', f'notice {tab} « {ident} » : vis {nom} = {motif} dans le modèle, la notice dit ' + ', '.join(sorted(set(re.findall(r'M3×\d+', txt)))))
out('OK', f'{len(V)} vis du modèle contrôlées ({len(groupes)} sortes)')
sys.exit(1 if bad else 0)
