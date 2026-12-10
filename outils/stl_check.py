"""Regénère chaque STL de stl/ depuis le modèle et compare les volumes (règle n°1, étape 6).
Usage : python3 stl_check.py   (depuis outils/). Code de sortie 1 si un fichier est périmé.
        python3 stl_check.py --ecrire [fichier ...] : RÉÉCRIT dans stl/ les fichiers périmés (et ceux nommés, ex. tete/manchon.stl,
        quand seule l'orientation change), depuis le modèle ; leurs doubles (tete/ = roues/) aussi.
Les volumes ne dépendent pas de l'orientation : on compare le volume et les dimensions triées."""
from oscad import OPENSCAD
import subprocess, os, sys, tempfile, json
import numpy as np, trimesh
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
CAD = os.path.join(ROOT, 'cad')
TOL = 0.005          # écart relatif de volume toléré (facettes OpenSCAD selon la version)

def inc(f): return f'include <{os.path.join(CAD, f)}>\n'
TETE = inc('tete/systeme_v9.scad') + 'part="none";\n'
ROUES = inc('roues/roues_param.scad') + 'piece="none";\n'
V9 = os.path.join(CAD, 'assemblage', 'v09_impression.scad')
DECO = os.path.join(CAD, 'tete', 'plaque_avant_designs.scad')   # faces déco coulissantes : stl/deco/NN_nom.stl = style NN

JOBS = {
    # tête (chaîne v4 -> v9 : la tête imprimée est celle de la v0.9)
    'tete/cadre.stl':          TETE + 'frame();',
    'tete/plaque_avant.stl':   TETE + 'translate([0,0,-inner_y]) rotate([90,0,0]) front_plate();',   # 10/12 : couchée, dos (y 36) sur le plateau, rails vers le haut
    'tete/manchon.stl':        TETE + 'translate([0,0,-44]) rotate([-90,0,0]) manchon_v4();',   # 11/12 : bride sur le plateau à z 0 (avant : z min 44)
    'tete/plaque_moteur.stl':  TETE + 'motor_plate();',
    'tete/bague_neutre.stl':   TETE + 'bague_neutre();',
    'tete/clip_nfc.stl':       TETE + 'clip_nfc_imp();',   # x2 : tient le lecteur NFC PN532 derrière la plaque avant
    'tete/support_capteur_tir.stl': TETE + 'support_tir_imp();',   # 10/12 : support du 2e TCRT5000 (capteur de tir), vissé derrière la plaque avant
    'tete/cales_0.4-4.0.stl':  TETE + 'for (i = [1:10]) translate([0, (i-1)*12, 0]) shim(i*0.4);',
    # roues (identiques dans stl/tete/ et stl/roues/)
    'roues/moyeu_M5.stl':              ROUES + 'hub();',
    'roues/moyeu_M6.stl':              ROUES + 'bore_d=6.2; hub();',
    'roues/moyeu_chambre_M5.stl':      ROUES + 'hub_ct();',
    'roues/moyeu_chambre_M6.stl':      ROUES + 'bore_d=6.2; hub_ct();',
    'roues/bande_TPU.stl':             ROUES + 'tyre();',
    'roues/bande_TPU_49.6.stl':        ROUES + 'tyre_id=49.6; tyre();',   # bande plus serrée sur la jante
    'roues/bague_serrage.stl':         ROUES + 'clamp();',
    'roues/bague_serrage_chambre.stl': ROUES + 'clamp_ct();',
    'roues/guide_coupe_chambre.stl':   ROUES + 'guide();',
}
SAME = {'tete/' + n: 'roues/' + n for n in ('moyeu_M5.stl', 'moyeu_M6.stl', 'moyeu_chambre_M5.stl',
        'bande_TPU.stl', 'bague_serrage.stl', 'bague_serrage_chambre.stl', 'guide_coupe_chambre.stl')}
V9P = ['pied_colonne', 'coude_support', 'etrier', 'etrier_bras_droit', 'roue_4bras', 'support_esc',
       'goulotte', 'equerre_moteur', 'tiroir_batterie']

tmp = tempfile.mkdtemp(prefix='stlchk_')
def render(key):
    out = os.path.join(tmp, key.replace('/', '__'))
    if key.startswith('v0.9/'):
        cmd = [*OPENSCAD(), '-o', out, '-D', f'which="{key[5:-4]}"', V9]
    elif key.startswith('deco/'):
        cmd = [*OPENSCAD(), '-o', out, '-D', f'style={int(key[5:7])}', '-D', 'quoi="impression"', DECO]
    else:
        src = out[:-4] + '.scad'; open(src, 'w').write(JOBS[key] + '\n'); cmd = [*OPENSCAD(), '-o', out, src]
    r = subprocess.run(cmd, capture_output=True, text=True)
    return key, out if r.returncode == 0 and os.path.exists(out) else None, r.stderr[-300:]

keys = list(JOBS) + [f'v0.9/{p}.stl' for p in V9P] + sorted('deco/' + n for n in os.listdir(os.path.join(ROOT, 'stl', 'deco')) if n.endswith('.stl'))
rows = []; bad = 0
with ThreadPoolExecutor(os.cpu_count() or 4) as ex:
    built = {k: (o, e) for k, o, e in ex.map(render, keys)}
known = set(keys) | set(SAME)
for f in sorted(os.path.relpath(os.path.join(d, n), os.path.join(ROOT, 'stl'))
                for d, _, ns in os.walk(os.path.join(ROOT, 'stl')) for n in ns if n.endswith('.stl')):
    k = SAME.get(f, f)
    if f not in known:
        rows.append((f, None, None, 'sans source connue')); continue
    o, err = built[k]
    if not o:
        rows.append((f, None, None, 'erreur OpenSCAD : ' + err.strip().splitlines()[-1] if err.strip() else 'erreur OpenSCAD')); bad += 1; continue
    a = trimesh.load(os.path.join(ROOT, 'stl', f)); b = trimesh.load(o)
    dv = (b.volume - a.volume) / a.volume
    de = float(np.abs(np.sort(a.extents) - np.sort(b.extents)).max())
    ok = abs(dv) <= TOL and de <= 0.5
    bad += not ok
    rows.append((f, round(a.volume), round(b.volume), 'OK' if ok else f'PÉRIMÉ (volume {dv*100:+.2f} %, cotes {de:.1f} mm)'))
if '--ecrire' in sys.argv:
    import shutil
    forces = set(sys.argv[sys.argv.index('--ecrire') + 1:])
    for f, va, vb, s_ in rows:
        if s_.startswith('PÉRIMÉ') or f in forces:
            o = built[SAME.get(f, f)][0]
            if o: shutil.copy(o, os.path.join(ROOT, 'stl', f)); print('écrit :', f)
for f, va, vb, s in rows:
    print(f'{f:36s} {va if va is not None else "":>9} {vb if vb is not None else "":>9}  {s}')
json.dump([dict(fichier=f, vol_stl=va, vol_modele=vb, etat=s) for f, va, vb, s in rows], open('stl_check.json', 'w'), ensure_ascii=False)
print('STL périmés :', bad)
sys.exit(1 if bad else 0)
