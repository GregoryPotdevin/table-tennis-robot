"""Chaîne complète de vérification (règle n°1 de CLAUDE.md), avec un verdict par contrôle.
Usage : cd outils && python3 verifier.py [--sans-export] [--sans-page]
Écrit un résumé Markdown (verification.md, et $GITHUB_STEP_SUMMARY sous GitHub Actions).
Code de sortie 1 si un contrôle échoue. Trois verdicts : ✅, ⚠️ (à surveiller, sans échec : cotes « en attente de mesure »,
fichiers à redéposer dans l'artefact), ❌.
Contrôles de fabrication (lancés en parallèle, une ligne OK / AVERT / ECHEC par constat) :
  ctrl_impression (a, c) · ctrl_telechargements (b) · ctrl_vis (c trous, d, e) · ctrl_balle (f) · ctrl_coherence (g)."""
import subprocess, sys, os, json, re, time
os.chdir(os.path.dirname(os.path.abspath(__file__)))
JEU_MIN = 1.5            # mm, jeu minimal entre pièces mobiles (sweep9)
R = []                   # (contrôle, état, détail) ; état : True, False ou 'avert'
T0 = time.time()

def run(cmd, env=None, timeout=1800):
    t = time.time()
    p = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout, env={**os.environ, **(env or {})})
    print(f'$ {cmd}  ({time.time() - t:.0f} s)\n{p.stdout}{p.stderr}', flush=True)
    return p
ICONE = {True: '✅', False: '❌', 'avert': '⚠️'}
def note(nom, ok, detail=''):
    ok = ok if ok == 'avert' else bool(ok)
    R.append((nom, ok, detail)); print(ICONE[ok], nom, detail, flush=True)
CTRL = {}                # contrôles de fabrication lancés en tâche de fond : nom -> (titre, Popen, t0)
def lancer(nom, titre):
    CTRL[nom] = (titre, subprocess.Popen(f'python3 {nom}.py', shell=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True), time.time())
def recolter(nom):
    titre, pr, t = CTRL.pop(nom)
    out, err = pr.communicate(timeout=600)
    print(f'$ python3 {nom}.py  ({time.time() - t:.0f} s)\n{out}{err[-2000:]}', flush=True)
    l = [x.split(' ', 1) for x in out.splitlines() if x.split(' ', 1)[0] in ('OK', 'AVERT', 'ECHEC')]
    ko = [x[1] for x in l if x[0] == 'ECHEC']; av = [x[1] for x in l if x[0] == 'AVERT']
    if pr.returncode or ko or not l:
        note(titre, False, ' ; '.join(ko[:3]) or (err or out)[-300:])
    elif av:
        mes = sum('EN ATTENTE DE MESURE' in a for a in av)
        note(titre, 'avert', (f'{mes} en attente de mesure' if mes else '') + (' ; ' if mes and mes < len(av) else '') +
             (' ; '.join(a for a in av if 'EN ATTENTE DE MESURE' not in a)[:300] if mes < len(av) else '') +
             ' | ' + ' ; '.join(x[1] for x in l if x[0] == 'OK')[:200])
    else: note(titre, True, ' ; '.join(x[1] for x in l)[:300])

# 1. export des pièces (toutes les versions : cables.py et la vue 3D en ont besoin)
if '--sans-export' not in sys.argv:
    import shutil   # dossiers vidés : les attaches de câbles (cables.py) ne doivent pas fausser sweep9
    import hashlib
    def empreinte(src):   # hash du fichier d'assemblage et de tout ce qu'il inclut (include/use, récursif)
        h, vus, pile = hashlib.sha1(), set(), [os.path.abspath(src)]
        while pile:
            f = pile.pop()
            if f in vus or not os.path.exists(f): continue
            vus.add(f); t = open(f, 'rb').read(); h.update(f.encode() + t)
            for m in re.findall(rb'(?:include|use)\s*<([^>]+)>', t):
                pile.append(os.path.normpath(os.path.join(os.path.dirname(f), m.decode())))
        return h.hexdigest()
    SRC = {'5': ('parts', 'ex.scad'), '6': ('parts6', 'ex6.scad'), '7': ('parts7', 'ex7.scad'), '8': ('parts8', 'ex8.scad'),
           '9': ('parts9', 'ex9.scad'), '9g': ('parts9g', 'ex9g.scad')}   # 9g : variante gouttière, affichée dans la vue 3D
    errs, faits = [], []
    for v, (d, ex) in SRC.items():
        e = empreinte(f'../cad/assemblage/{ex}'); stamp = os.path.join(d, '.empreinte')
        # v5 à v8 (anciens modèles) : ré-exportés seulement si leurs sources (fichiers inclus compris) ont changé ; v9 et v9g toujours
        if v in ('5', '6', '7', '8') and os.path.exists(stamp) and open(stamp).read() == e: continue
        shutil.rmtree(d, ignore_errors=True)
        p = run(f'python3 export.py {v}')
        err = [l for l in p.stdout.splitlines() if l.startswith('ERR')] + ([p.stderr.strip()[-200:]] if p.returncode else [])
        errs += err; faits.append('v' + v)
        if not err: open(stamp, 'w').write(e)
    note('Export OpenSCAD (v5 à v9, v9g)', not errs, '; '.join(errs[:3]) or 'exportés : ' + ', '.join(faits))

# 2. interférences statiques : aucune ligne
p = run('python3 interf9.py')
lignes = [l for l in p.stdout.splitlines() if l.strip()]
note('Interférences (interf9)', p.returncode == 0 and not lignes,
     'aucune' if not lignes else f'{len(lignes)} : ' + ' ; '.join(lignes[:3]))

# 3. balayage orientation × inclinaison : aucune collision, jeu >= 1,5 mm
p = run('python3 sweep9.py')
try:
    s = json.load(open('sweep9.json'))['v9']; jeu = min(t[2] for t in s['tight'])
    t0 = min(s['tight'], key=lambda t: t[2])
    note('Débattement (sweep9)', p.returncode == 0 and not s['collisions'] and jeu >= JEU_MIN,
         f"{s['poses']} poses, collisions : {len(s['collisions'])}, jeu mini {jeu} mm ({t0[0]}/{t0[1]} à {t0[3]}°, {t0[4]}°)")
except Exception as e: note('Débattement (sweep9)', False, str(e)[:200])

# 4. trajet de la balle : jeu > 0 à toutes les positions
p = run('python3 ballpath9.py')
jeux = [(m[0], m[1], float(m[2]), m[3]) for m in re.findall(r"^(-?\d+) (-?\d+) jeu mini balle \(([-\d.]+), '(\w+)'\)", p.stdout, re.M)]
if len(jeux) == 9:
    w = min(jeux, key=lambda j: j[2])
    note('Trajet de la balle (ballpath9)', w[2] > 0, f'9 positions, jeu mini {w[2]} mm ({w[3]})')
else: note('Trajet de la balle (ballpath9)', False, 'sortie illisible : ' + (p.stderr or p.stdout)[-200:])

# 5. câbles
p1 = run('python3 cables.py'); p2 = run('python3 check_cables.py', env={'ONLY': 'v9'})
ok = p1.returncode == 0 and p2.returncode == 0 and 'v9 OK' in p2.stdout
note('Câbles (cables + check_cables)', ok, f'{len(json.load(open("site/cables.json"))["v9"]["cables"])} câbles, boucles d\'orientation et d\'inclinaison' if ok else (p2.stdout + p2.stderr)[-300:])

# contrôles de fabrication indépendants des étapes suivantes : en parallèle, pendant stl_check, la vue 3D et la page (après cables.py, qui écrit ses attaches dans parts9/)
lancer('ctrl_vis', 'Vis : prise, fond, têtes, matière autour des trous, accès outil (ctrl_vis)')
lancer('ctrl_impression', 'Impression : plateau, appui, surplombs, parois (ctrl_impression)')
lancer('ctrl_balle', 'Passage de la balle, vraies parois (ctrl_balle)')
lancer('ctrl_coherence', 'Broches config.h ↔ notice, cotes des servos (ctrl_coherence)')

# 6. STL du dépôt = modèle
p = run('python3 stl_check.py')
m = re.search(r'STL périmés : (\d+)', p.stdout)
pb = [l.split()[0] for l in p.stdout.splitlines() if 'PÉRIMÉ' in l or 'erreur' in l]
n = len([l for l in p.stdout.splitlines() if l.rstrip().endswith('OK')])
note('STL à jour (stl_check)', p.returncode == 0, f'{n} fichiers identiques au modèle' if p.returncode == 0 else 'périmés : ' + ', '.join(pb))

# 7. vue 3D régénérée = vue publiée
run('python3 sim.py'); pb_ = run('python3 build.py'); pg = run('python3 gen.py')
p = run('python3 site_check.py')
diff = [l for l in p.stdout.splitlines() if 'à jour' not in l]
note('Vue 3D à jour (build + gen + site_check)', pb_.returncode == 0 and pg.returncode == 0 and p.returncode == 0,
     'site/ correspond au modèle' if p.returncode == 0 else ' ; '.join(diff)[:400])

# 8. la page s'ouvre dans un navigateur
run('python3 notice_statique.py')   # site/notice + site/stl (zips) : aussi pour ctrl_telechargements
if '--sans-page' not in sys.argv:
    p = run('node test_page.mjs', timeout=300)
    try: t = json.load(open('test_page.json'))
    except Exception: t = []
    ko = [x for x in t if not x['ok']]
    note('Page 3D et notice dans Chromium (test_page)', p.returncode == 0 and t and not ko,
         f'{len(t)} tests, captures dans outils/captures/' if not ko else ' ; '.join(f"{x['test']} {x['detail']}" for x in ko)[:400])

for n in list(CTRL): recolter(n)
# téléchargements : après notice_statique (zips de site/stl/)
lancer('ctrl_telechargements', 'Téléchargements PRINT ↔ stl/ ↔ zips ↔ DL/DL9 (ctrl_telechargements)'); recolter('ctrl_telechargements')

md = ['## Vérification du modèle v0.9', '', '| | Contrôle | Détail |', '|---|---|---|']
md += [f"| {ICONE[ok]} | {n} | {d.replace('|', '/')} |" for n, ok, d in R]
md += ['', f"**{sum(ok is True for _, ok, _ in R)}/{len(R)} contrôles réussis, {sum(ok == 'avert' for _, ok, _ in R)} à surveiller (⚠️), "
           f"{sum(ok is False for _, ok, _ in R)} en échec.** Durée : {time.time() - T0:.0f} s."]
open('verification.md', 'w').write('\n'.join(md) + '\n')
if os.environ.get('GITHUB_STEP_SUMMARY'): open(os.environ['GITHUB_STEP_SUMMARY'], 'a').write('\n'.join(md) + '\n')
print('\n'.join(md))
sys.exit(0 if all(ok is not False for _, ok, _ in R) else 1)
