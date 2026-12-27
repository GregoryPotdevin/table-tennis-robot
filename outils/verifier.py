"""Chaîne complète de vérification (règle n°1 de CLAUDE.md), avec un verdict par contrôle.
Usage : cd outils && python3 verifier.py [--sans-export] [--sans-page]
Écrit un résumé Markdown (verification.md, et $GITHUB_STEP_SUMMARY sous GitHub Actions).
Code de sortie 1 si un contrôle échoue. Trois verdicts : ✅, ⚠️ (à surveiller, sans échec : cotes « en attente de mesure »,
fichiers à redéposer dans l'artefact), ❌.
Contrôles de fabrication (lancés en parallèle, une ligne OK / AVERT / ECHEC par constat) :
  ctrl_impression (a, c) · ctrl_telechargements (b) · ctrl_vis (c trous, d, e) · ctrl_balle (f) · ctrl_coherence (g) · ctrl_montee (la roue à 4 bras monte vraiment les balles) ·
  ctrl_file3d (file de balles en 3D, du trou du seau aux roues de tir, tête inclinée comprise ; seul sur les 4 cœurs, ~1 min 15)."""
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

# Mode v0.10 (tête + cardan) : réutilise exactement la même chaîne de contrôles que v0.9
if '--v10' in sys.argv:
    import shutil
    from concurrent.futures import ThreadPoolExecutor
    from oscad import OPENSCAD
    if '--sans-export' not in sys.argv:
        shutil.rmtree('parts10', ignore_errors=True)
        p = run('python3 export.py 10')
        errs = [l for l in p.stdout.splitlines() if l.startswith('ERR')] + ([p.stderr.strip()[-200:]] if p.returncode else [])
        shutil.rmtree('parts10_imp', ignore_errors=True); os.makedirs('parts10_imp', exist_ok=True)
        imp_src = '../cad/assemblage/v10_impression.scad'
        imp_names = re.findall(r'which=="(\w+)"', open(imp_src).read())
        def _exp_imp(n):
            r = subprocess.run([*OPENSCAD(), '-o', f'parts10_imp/{n}.stl', '-D', f'which="{n}"', imp_src], capture_output=True, text=True)
            return n, r.returncode, r.stderr.splitlines()[-1] if r.returncode else ''
        with ThreadPoolExecutor(8) as ex:
            for n, rc, e in ex.map(_exp_imp, imp_names):
                if rc: errs.append(f'{n}: {e}')
        note('Export OpenSCAD v0.10 (assemblage + impression)', not errs,
             '; '.join(errs[:3]) or f'parts10 + {len(imp_names)} STL d\'impression à plat')

    p = run('python3 interf9.py parts10')
    lignes = [l for l in p.stdout.splitlines() if l.strip()]
    note('Interférences v0.10 (interf9)', p.returncode == 0 and not lignes,
         'aucune (100 % manifold)' if not lignes else f'{len(lignes)} : ' + ' ; '.join(lignes[:3]))

    p = run('python3 sweep9.py', env={'PARTS': 'parts10'})
    try:
        s = json.load(open('sweep10.json'))['v10']; jeu = min(t[2] for t in s['tight'])
        t0 = min(s['tight'], key=lambda t: t[2])
        note('Débattement v0.10 (sweep9)', p.returncode == 0 and not s['collisions'] and jeu >= JEU_MIN,
             f"{s['poses']} poses, collisions : {len(s['collisions'])}, jeu mini {jeu} mm ({t0[0]}/{t0[1]} à {t0[3]}°, {t0[4]}°)")
    except Exception as e: note('Débattement v0.10 (sweep9)', False, str(e)[:200])

    p = run('python3 ballpath9.py', env={'PARTS': 'parts10'})
    jeux = [(m[0], m[1], float(m[2]), m[3]) for m in re.findall(r"^(-?\d+) (-?\d+) jeu mini balle \(([-\d.]+), '(\w+)'\)", p.stdout, re.M)]
    if len(jeux) == 9:
        w = min(jeux, key=lambda j: j[2])
        note('Trajet de la balle v0.10 (ballpath9)', w[2] > 0, f'9 positions, jeu mini {w[2]} mm ({w[3]})')
    else: note('Trajet de la balle v0.10 (ballpath9)', False, 'sortie illisible : ' + (p.stderr or p.stdout)[-200:])

    def _run_ctrl(cmd, titre, env=None):
        p = run(cmd, env=env)
        l = [x.split(' ', 1) for x in p.stdout.splitlines() if x.split(' ', 1)[0] in ('OK', 'AVERT', 'ECHEC')]
        ko = [x[1] for x in l if x[0] == 'ECHEC']; av = [x[1] for x in l if x[0] == 'AVERT']
        if p.returncode or ko or not l:
            note(titre, False, ' ; '.join(ko[:3]) or (p.stderr or p.stdout)[-300:])
        elif av:
            mes = sum('EN ATTENTE DE MESURE' in a for a in av)
            note(titre, 'avert', (f'{mes} en attente de mesure' if mes else '') + (' ; ' if mes and mes < len(av) else '') +
                 (' ; '.join(a for a in av if 'EN ATTENTE DE MESURE' not in a)[:300] if mes < len(av) else '') +
                 ' | ' + ' ; '.join(x[1] for x in l if x[0] == 'OK')[:200])
        else: note(titre, True, ' ; '.join(x[1] for x in l)[:300])

    _run_ctrl('python3 ctrl_balle.py', 'Passage de la balle v0.10, vraies parois (ctrl_balle)', env={'PARTS': 'parts10'})
    _run_ctrl('python3 ctrl_mobiles.py', 'Pièces tournantes & cales v0.10 (ctrl_mobiles)', env={'PARTS': 'parts10'})
    _run_ctrl('python3 ctrl_montee.py', "Montée des balles v0.10 (ctrl_montee) : défaut connu, roue et pied à ne pas imprimer", env={'PARTS': 'parts10'})
    note('Montée des balles v0.10g et v0.10b', 'avert', 'NON SIMULÉE : même roue à bras droits que la v0.10, donc sans doute le même défaut ; roue et pied à ne pas imprimer')
    note('File de balles en 3D v0.10, v0.10g et v0.10b (ctrl_file3d)', 'avert', 'NON SIMULÉE : la montée échoue déjà avec cette roue (lignes ci-dessus), et le pied, la goulotte et la planche sont ceux que la v0.9 vient de corriger')
    _run_ctrl('python3 ctrl_liaison.py', 'Transmission servo -> disque -> pièce v0.10 (ctrl_liaison)', env={'PARTS': 'parts10'})
    _run_ctrl('python3 ctrl_vis.py', 'Vis v0.10 : prise, fond, parois, accès outil (ctrl_vis)',
              env={'PARTS': 'parts10', 'SCAD': '../cad/assemblage/ex10.scad'})
    _run_ctrl('python3 ctrl_impression.py', 'Impression v0.10 : plateau, appui, surplombs, parois (ctrl_impression)', env={'V10': '1'})
    _run_ctrl('python3 ctrl_coherence.py', 'Cohérence CAO v0.10 et cotes mes_* (ctrl_coherence)', env={'V10': '1'})

    p = run('python3 sim.py', env={'V10': '1'})
    try:
        s10 = json.load(open('sim_v10.json'))['res']['v10']
        note('Simulations mécaniques v0.10 (sim)', p.returncode == 0 and not s10['trop_grand_pour_P2S'],
             f"PETG tête+cardan {s10['masse_petg_tete_cardan_g']} g, tête {s10['masse_tete_kg']} kg, "
             f"couple incl. {s10['couple_servo_total_Nm']} / {s10['servo_dispo_Nm']} N·m, P2S OK")
    except Exception as e: note('Simulations mécaniques v0.10 (sim)', False, str(e)[:200])

    # Variantes mode filet v0.10g (Option A : gouttières pliables + filet) et v0.10b (Option B : filet commerce)
    for tag, label in (('10g', 'v0.10g Option A (gouttières pliables + filet)'), ('10b', 'v0.10b Option B (filet du commerce)')):
        d = 'parts' + tag
        if '--sans-export' not in sys.argv:
            shutil.rmtree(d, ignore_errors=True)
            pe = run(f'python3 export.py {tag}')
            errs = [l for l in pe.stdout.splitlines() if l.startswith('ERR')] + ([pe.stderr.strip()[-200:]] if pe.returncode else [])
            if errs: note(f'Export {label}', False, '; '.join(errs[:3])); continue
        pi = run(f'python3 interf9.py {d}')
        li = [l for l in pi.stdout.splitlines() if l.strip()]
        note(f'Interférences {label} (interf9)', pi.returncode == 0 and not li,
             'aucune (100 % manifold)' if not li else f'{len(li)} : ' + ' ; '.join(li[:3]))
        ps = run('python3 sweep9.py', env={'PARTS': d})
        try:
            sw = json.load(open(f'sweep{tag}.json'))['v' + tag]; jeu = min(t[2] for t in sw['tight'])
            t0 = min(sw['tight'], key=lambda t: t[2])
            note(f'Débattement {label} (sweep9)', ps.returncode == 0 and not sw['collisions'] and jeu >= JEU_MIN,
                 f"{sw['poses']} poses, collisions : {len(sw['collisions'])}, jeu mini {jeu} mm ({t0[0]}/{t0[1]} à {t0[3]}°, {t0[4]}°)")
        except Exception as e: note(f'Débattement {label} (sweep9)', False, str(e)[:200])
        pb = run('python3 ballpath9.py', env={'PARTS': d})
        jb = [(m[0], m[1], float(m[2]), m[3]) for m in re.findall(r"^(-?\d+) (-?\d+) jeu mini balle \(([-\d.]+), '(\w+)'\)", pb.stdout, re.M)]
        if len(jb) == 9:
            w = min(jb, key=lambda j: j[2])
            note(f'Trajet de la balle {label} (ballpath9)', w[2] > 0, f'9 positions, jeu mini {w[2]} mm ({w[3]})')
        else: note(f'Trajet de la balle {label} (ballpath9)', False, 'sortie illisible : ' + (pb.stderr or pb.stdout)[-200:])
        _run_ctrl('python3 ctrl_mobiles.py', f'Pièces tournantes & cales {label} (ctrl_mobiles)', env={'PARTS': d})

    md = ['## Vérification du modèle v0.10 (classique + Option A + Option B)', '', '| | Contrôle | Détail |', '|---|---|---|']
    md += [f"| {ICONE[ok]} | {n} | {d.replace('|', '/')} |" for n, ok, d in R]
    md += ['', f"**{sum(ok is True for _, ok, _ in R)}/{len(R)} contrôles réussis, {sum(ok == 'avert' for _, ok, _ in R)} à surveiller (⚠️), "
               f"{sum(ok is False for _, ok, _ in R)} en échec.** Durée : {time.time() - T0:.0f} s."]
    open('verification_v10.md', 'w').write('\n'.join(md) + '\n')
    print('\n'.join(md))
    sys.exit(0 if all(ok is not False for _, ok, _ in R) else 1)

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

p = run('python3 ctrl_colliers.py')   # colliers et bouts des boucles, que check_cables ignore
note('Colliers et boucles sur toute la course (ctrl_colliers)', p.returncode == 0, (p.stdout.strip().splitlines() or [p.stderr[-300:]])[-1][:300])

# contrôles de fabrication indépendants des étapes suivantes : en parallèle, pendant stl_check, la vue 3D et la page (après cables.py, qui écrit ses attaches dans parts9/)
lancer('ctrl_vis', 'Vis : prise, fond, têtes, matière autour des trous, accès outil (ctrl_vis)')
lancer('ctrl_impression', 'Impression : plateau, appui, surplombs, parois (ctrl_impression)')
lancer('ctrl_balle', 'Passage de la balle, vraies parois (ctrl_balle)')
lancer('ctrl_coherence', 'Broches config.h ↔ notice, cotes des servos (ctrl_coherence)')

# montée des balles par la roue à 4 bras : v0.9 (doit passer), témoin (l'ancienne roue doit être refusée), v0.9g (défaut connu, affiché)
def montee(titre, args='', connu=False, **env):
    p = run(f'python3 ctrl_montee.py {args}', env=env)
    l = [x.split(' ', 1) for x in p.stdout.splitlines() if x.split(' ', 1)[0] in ('OK', 'ECHEC')]
    ok = p.returncode == 0 and bool(l) and all(x[0] == 'OK' for x in l)
    d = ' ; '.join(x[1] for x in l)[:400] or (p.stderr or p.stdout)[-300:]
    note(titre, True if ok else 'avert' if connu and l else False, d if ok or not connu else 'DÉFAUT CONNU, roue et pied à ne pas imprimer : ' + d)
montee('Montée des balles v0.9 (ctrl_montee)', PARTS='parts9')
montee("Montée : l'ancienne roue est refusée (ctrl_montee --temoin)", '--temoin', PARTS='parts9')
montee('Montée des balles v0.9g (ctrl_montee)', connu=True, PARTS='parts9g')

p = run('python3 ctrl_file3d.py', env={'PARTS': 'parts9'})
l = [x.split(' ', 1) for x in p.stdout.splitlines() if x.split(' ', 1)[0] in ('OK', 'ECHEC')]
note('File de balles en 3D, pied -> roues de tir, tête inclinée (ctrl_file3d)', p.returncode == 0 and len(l) == 2 and all(x[0] == 'OK' for x in l),
     ' ; '.join(x[1] for x in l)[:600] or (p.stderr or p.stdout)[-300:])
note('File de balles en 3D v0.9g', 'avert', 'NON SIMULÉE : pied retourné et goulotte différente, et ancienne roue qui ne monte pas les balles (ligne ci-dessus) ; roue et pied à ne pas imprimer')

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
p = run('python3 notice3d.py')
note('Vues 3D de la notice = modèle (notice3d)', p.returncode == 0, p.stdout.strip().splitlines()[-1][:300] if p.stdout.strip() else p.stderr[-300:])
p = run('python3 vignettes.py')
note('Vignettes de la notice = STL (vignettes)', p.returncode == 0, p.stdout.strip().splitlines()[-1][:300] if p.stdout.strip() else p.stderr[-300:])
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
