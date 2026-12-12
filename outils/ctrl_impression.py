"""Contrôles a et c (parois) : imprimabilité des STL de la notice (liste PRINT, v0.9 + communs).
 a. z min = 0 ; tient dans 220 × 220 × 250 ; surface d'appui >= APPUI_MIN ; centre de gravité dans l'enveloppe convexe de
    l'appui avec MARGE_MIN ; pièce élancée (hauteur du CdG / marge > ELANCE) -> « brim » demandé dans PRINT ;
    surplombs > 50° (normale vers le bas à plus de 50° de la verticale, hors appui et hors ponts horizontaux) : si PRINT dit
    « sans support », aucun îlot de surplomb > ILOT_MAX mm² hors liste blanche ; aucun surplomb sur une surface où roule la
    balle hors liste blanche (ébavurage/ponçage annoncé dans la notice) ;
 c. épaisseur de paroi par lancer de rayons (vers l'intérieur, depuis N points de la surface) : < PAROI_MIN signalé.
Usage : cd outils && python3 ctrl_impression.py   (RACINE=autre copie du dépôt). Sortie : OK / AVERT / ECHEC."""
import warnings; warnings.filterwarnings("ignore")
import os, re, sys, json, numpy as np, trimesh
from concurrent.futures import ProcessPoolExecutor
from scipy.spatial import ConvexHull
from shapely.geometry import Polygon, Point
ROOT = os.environ.get('RACINE', os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
PLATEAU = (220, 220, 250); APPUI_MIN = 200.0; MARGE_MIN = 3.0; ELANCE = 4.0
SURPLOMB_NZ = -np.sin(np.radians(50)); PONT_NZ = -0.995; ILOT_MAX = 30.0
PAROI_MIN = 1.2; DENSITE = 0.4   # rayons par mm² de surface
# repère d'impression -> repère monde (v09_impression.scad) et axe du passage de la balle (monde), pour les surfaces de roulement
CANAL = {
    'pied_colonne.stl': (lambda q: q, [(0, -45, 45), (0, 0, 45), (0, 0, 156)], 22.6),
    'coude_support.stl': (lambda q: q + [0, 0, 132], [(0, 0, 156), (0, 0, 182), (0, 0.62, 189.8), (0, 2.45, 197.5), (0, 5.45, 204.7),
        (0, 9.55, 211.4), (0, 14.6, 217.4), (0, 20.6, 222.5), (0, 27.3, 226.6), (0, 34.5, 229.6), (0, 42.2, 231.4), (0, 50, 232), (0, 66, 232)], 22.6),
    'goulotte.stl': (lambda q: q * [1, -1, -1] + [0, 0, 99.5], [(0, -81, 140), (0, -81, 96), (0, -48, 66), (0, -16, 48), (0, -5, 46)], 22.6),
}
# LISTE BLANCHE (cas assumés) : (fichier, quoi, zone monde x0,y0,z0,x1,y1,z1) -> (raison, mot à trouver dans la notice ou None)
BLANCHE = [
    ('coude_support.stl', 'roulement', (-30, 30, 150, 30, 40, 260), "lèvre du bec évasé (y 36 → 38), sans support", r'lèvre du bec'),
    ('coude_support.stl', 'roulement', (-30, -25, 150, 30, 40, 260), "plafond du virage du canal (pas de support dans le canal)", r'plafond du virage'),
    ('goulotte.stl', 'roulement', (-30, -110, 20, 30, 0, 120), "fond de l'alésage (plafond à l'impression, la goulotte est retournée)", r"fond de l'alésage"),
    ('pied_colonne.stl', 'roulement', (-30, -45, 60, 30, -5, 90), "plafond de l'entrée oblongue : la balle arrive par le bas du tube et n'y touche pas", None),
    ('pied_colonne.stl', 'surplomb', (-50, -50, 0, 50, 50, 160), "ponts courts (logement de l'équerre, passage de l'axe, entrée de la balle) annoncés dans PRINT", r'ponts courts'),
    ('manchon.stl', 'surplomb', (-100, -100, -100, 100, 100, 100), "voûtes des trous Ø16 et de la goulotte des phases, < 8 mm de portée", None),
    ('equerre_moteur.stl', 'surplomb', (-50, -50, 0, 50, 50, 60), "dessous du trou Ø11 de l'axe (voûte de 11 mm)", None),
    ('support_capteur_tir.stl', 'surplomb', (-50, -50, 0, 50, 50, 30), "chanfrein de la visière", None),
    ('etrier_bras_droit.stl', 'surplomb', (-80, -80, 0, 80, 80, 30), "voûtes des trous Ø3,2/Ø6 couchés", None),
]
html = open(os.path.join(ROOT, 'notice', 'index.html'), encoding='utf-8').read()
def tableau(nom):
    m = re.search(r'const ' + nom + r'=\[(.*?)\];', html, re.S); return m.group(1).split('\n') if m else []
PRINT = [l for l in tableau('PRINT') if 'id:' in l]
STEPS = '\n'.join(tableau('STEPS'))
V10 = os.environ.get('V10') == '1'
def chemin(f):
    if V10:
        p = os.path.join(ROOT, 'outils', 'parts10_imp', f)
        return p if os.path.exists(p) else None
    for d in ('v0.9', 'tete', 'roues'):
        p = os.path.join(ROOT, 'stl', d, f)
        if os.path.exists(p): return p
FICHIERS = []
if V10:
    V10_FIN = {
        'coude_support_v10.stl': 'supports arborescents sous le coude, PAS dans le canal (lèvre du bec évasé à ébavurer)',
        'support_esc_v10.stl': 'supports sous les 2 pattes',
    }
    import glob as _glob
    for _p in sorted(_glob.glob(os.path.join(ROOT, 'outils', 'parts10_imp', '*.stl'))):
        _f = os.path.basename(_p)
        FICHIERS.append((_f, V10_FIN.get(_f, 'sans support')))
else:
    for l in PRINT:
        if 'x:"old"' in l: continue
        fin = re.search(r'fin:"([^"]*)"', l).group(1)
        for f in re.findall(r'"([^"]+\.stl)"', l): FICHIERS.append((f, fin))
def analyse(job):
    f, fin = job; r = []; p = chemin(f)
    if not p: return f, [('ECHEC', 'absent de stl/')]
    m = trimesh.load(p); b = m.bounds; n = m.face_normals; c = m.triangles_center; a = m.area_faces
    if abs(b[0, 2]) > 0.01: r.append(('ECHEC', f'z min = {b[0, 2]:.2f} (doit être 0 : pièce posée sur le plateau)'))
    e = m.extents
    if not (max(e[0], e[1]) <= max(PLATEAU[:2]) and min(e[0], e[1]) <= min(PLATEAU[:2]) and e[2] <= PLATEAU[2]):
        r.append(('ECHEC', f'ne tient pas dans {PLATEAU} : {np.round(e, 0)}'))
    bed = (n[:, 2] < -0.99) & (c[:, 2] < b[0, 2] + 0.05); appui = a[bed].sum()
    cg = m.center_mass if m.is_volume else m.centroid
    marge = -99.0
    if bed.any():
        P = m.triangles[bed][:, :, :2].reshape(-1, 2); poly = Polygon(P[ConvexHull(P).vertices]); q = Point(cg[:2])
        marge = poly.exterior.distance(q) * (1 if poly.contains(q) else -1)
    if appui < APPUI_MIN: r.append(('ECHEC', f'surface d\'appui {appui:.0f} mm² < {APPUI_MIN:.0f}'))
    if marge < MARGE_MIN: r.append(('ECHEC', f'centre de gravité à {marge:.1f} mm du bord de l\'appui (< {MARGE_MIN})'))
    elif (cg[2] - b[0, 2]) / marge > ELANCE and not re.search(r'brim|bordure', fin, re.I):
        r.append(('ECHEC', f'élancée (hauteur du CdG {cg[2] - b[0, 2]:.0f} mm / marge {marge:.1f} mm > {ELANCE}) : « brim » attendu dans PRINT'))
    # surplombs
    ov = (n[:, 2] < SURPLOMB_NZ) & (n[:, 2] > PONT_NZ) & ~bed
    ilots = []
    if ov.any():
        sub = m.submesh([np.where(ov)[0]], append=True)
        for s in sub.split(only_watertight=False):
            if s.area >= 3: ilots.append(s)
    T, axe, rc = CANAL.get(f, (None, None, None))
    sans = re.search(r'sans support|pas de support', fin, re.I) and not re.search(r'supports? (sous|arbor)', fin, re.I)
    def blanche(quoi, s):
        w = T(s.vertices) if T else s.vertices; lo, hi = w.min(0), w.max(0)
        for (ff, qq, z, why, mot) in BLANCHE:
            if ff == f and qq == quoi and (lo >= np.array(z[:3]) - 0.5).all() and (hi <= np.array(z[3:]) + 0.5).all():
                if mot and not re.search(mot, '\n'.join(PRINT) + STEPS, re.I): return ('ECHEC', why + ' : la notice ne l\'annonce pas')
                return ('OK', why)
        return None
    if sans:
        for s in ilots:
            if s.area <= ILOT_MAX: continue
            w = blanche('surplomb', s)
            if w is None: r.append(('ECHEC', f'« sans support » mais surplomb > 50° de {s.area:.0f} mm² en z {s.bounds[0, 2]:.0f}..{s.bounds[1, 2]:.0f}'))
            elif w[0] == 'ECHEC': r.append(w)
    if T:   # surfaces de roulement : faces à moins de rc de l'axe du passage, tournées vers lui
        A = np.array(axe, float)
        def dist_axe(q):
            d = np.full(len(q), 1e9)
            for i in range(len(A) - 1):
                u = A[i + 1] - A[i]; t = np.clip(((q - A[i]) @ u) / (u @ u), 0, 1); d = np.minimum(d, np.linalg.norm(q - (A[i] + t[:, None] * u), axis=1))
            return d
        for s in ilots:
            w = T(s.triangles_center)
            if (dist_axe(w) < rc).mean() < 0.5: continue
            bl = blanche('roulement', s)
            if bl is None: r.append(('ECHEC', f'surplomb sans support sur une surface où roule la balle : {s.area:.0f} mm², monde {np.round(T(s.vertices).min(0))}..{np.round(T(s.vertices).max(0))}'))
            else: r.append(bl)
    # c : parois minces
    np.random.seed(0)
    N = int(np.clip(m.area * DENSITE, 3000, 40000))
    pts, fi = trimesh.sample.sample_surface(m, N, seed=0); nr = m.face_normals[fi]
    loc, ri, ti = m.ray.intersects_location(pts - nr * 1e-3, -nr, multiple_hits=False)
    th = np.full(len(pts), np.inf)
    face = (m.face_normals[ti] * -nr[ri]).sum(1) > 0.95   # paroi : faces opposées PARALLÈLES (à 18° près) ; les arêtes vives (coins en biseau, rencontre de deux perçages) ne comptent pas
    th[ri[face]] = np.linalg.norm(loc[face] - (pts[ri[face]] - nr[ri[face]] * 1e-3), axis=1)
    # îlots de paroi mince (points à moins de 3 mm les uns des autres) ; aire estimée = nb de points × aire / N : une arête vive
    # (rencontre de deux perçages, chanfrein) ne donne que quelques points, une vraie paroi mince une surface
    mince = np.where(th < PAROI_MIN)[0]; pas = m.area / N
    if len(mince):
        from scipy.sparse.csgraph import connected_components
        from scipy.spatial import cKDTree
        paires = cKDTree(pts[mince]).query_pairs(3.0, output_type='ndarray')
        import scipy.sparse as sp
        G = sp.coo_matrix((np.ones(len(paires)), (paires[:, 0], paires[:, 1])), shape=(len(mince), len(mince))) if len(paires) else sp.coo_matrix((len(mince), len(mince)))
        nc, lab = connected_components(G, directed=False)
        for c in range(nc):
            idx = mince[lab == c]; aire = len(idx) * pas
            if aire < ILOT_PAROI: continue
            k = idx[np.argmin(th[idx])]
            why = next(((e, w) for (ff, z, e, w) in PAROI_BLANCHE if ff == f and (pts[k] >= np.array(z[:3])).all() and (pts[k] <= np.array(z[3:])).all()), None)
            r.append((why[0] if why else 'ECHEC', f'paroi de {th[k]:.2f} mm < {PAROI_MIN} sur ≈ {aire:.0f} mm² vers {np.round(pts[k], 0)} (repère d\'impression)' + (f' : {why[1]}' if why else '')))
    r.append(('INFO', f'appui {appui:.0f} mm², marge du CdG {marge:.1f} mm, paroi mini {np.min(th):.2f} mm'))
    return f, r
ILOT_PAROI = 4.0   # mm² : en dessous, arête vive ou chanfrein, pas une paroi
PAROI_BLANCHE = [   # parois minces voulues (liste blanche commentée) : (fichier, zone du repère d'impression, état, raison)
    ('cales_0.4-4.0.stl', (-1e3, -1e3, -1e3, 1e3, 1e3, 1e3), 'OK', "cales de 0,4 à 1,2 mm : c'est leur rôle"),
    ('cales_v10.stl', (-1e3, -1e3, -1e3, 1e3, 1e3, 1e3), 'OK', "cales de 0,4 à 1,2 mm : c'est leur rôle"),
    ('cadre.stl', (25, 25, 0, 135, 125, 30), 'OK', "poteaux du capteur Hall des anciennes versions (logement 4,2 et rainure 2,4 : 0,5-0,9 mm) : sans rôle en v0.9, ils ne portent rien"),
    ('manchon.stl', (50, -45, 0, 80, 25, 30), 'AVERT', "EN ATTENTE DE MESURE : fond de 0,75 mm sous la poche des pattes du servo d'inclinaison (hauteur des pattes à mesurer, srv_tab)"),
    ('coude_support.stl', (-30, 20, 95, 30, 45, 130), 'OK', "bec évasé : la paroi s'amincit jusqu'à la lèvre (y 36 → 38), lèvre à ébavurer (notice)"),
    ('clip_nfc.stl', (-50, -80, -1, 50, 0, 3), 'OK', "bord du clip rogné au rayon du carter (r 30,8) : arête, la carte NFC n'appuie pas là"),
]
if __name__ == '__main__':
    bad = 0
    with ProcessPoolExecutor(4) as ex:
        for f, r in ex.map(analyse, FICHIERS):
            pb = [x for x in r if x[0] in ('ECHEC', 'AVERT')]
            info = [x[1] for x in r if x[0] == 'INFO']
            if not pb: print('OK', f, ':', '; '.join(info + [x[1] for x in r if x[0] == 'OK']))
            for e, msg in pb: bad += e == 'ECHEC'; print(e, f, ':', msg)
    sys.exit(1 if bad else 0)
