"""Contrôle b : les téléchargements de la notice.
 - chaque fichier de la liste PRINT (f/fc) existe dans stl/ (tete, v0.9, roues) ou est un zip de notice_statique.ZIPS ;
 - chaque fichier PRINT a un identifiant de téléchargement dans DL ou DL9 (sinon le bouton de l'artefact ne marche pas) ;
 - chaque clé de DL/DL9 correspond à un fichier de stl/ ou à un zip ;
 - les zips générés (site/stl/*.zip, s'ils existent) contiennent exactement les STL du dossier correspondant ;
 - ⚠️ si un STL (ou le contenu d'un zip) a changé depuis la dernière mise à jour des identifiants DL/DL9 :
   empreintes md5 de référence dans outils/dl_ref.json (commité). Les identifiants DL/DL9 sont ceux des fichiers
   déposés dans l'artefact claude.ai (opaques, ce ne sont pas des md5) : après avoir redéposé les fichiers et mis à
   jour DL/DL9, lance `python3 ctrl_telechargements.py --maj-ref` pour reprendre les empreintes actuelles.
Sortie : une ligne par constat, préfixée OK / AVERT / ECHEC ; code 1 s'il y a un ECHEC."""
import os, re, sys, json, hashlib, zipfile
ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.environ.get('RACINE', os.path.join(ICI, '..'))
NOTICE = os.path.join(RACINE, 'notice', 'index.html')
REF = os.path.join(ICI, 'dl_ref.json')
ZIPS = {'tete_impression.zip': 'tete', 'roues.zip': 'roues', 'v09_impression.zip': 'v0.9', 'decos.zip': 'deco'}   # = notice_statique.ZIPS
DOSSIERS = ('v0.9', 'tete', 'roues')
STL = os.path.join(RACINE, 'stl')

def md5(b): return hashlib.md5(b).hexdigest()
def chemin(n):
    for d in DOSSIERS:
        p = os.path.join(STL, d, n)
        if os.path.exists(p): return p
def empreinte(n):
    """md5 du fichier, ou pour un zip md5 de la liste (nom, md5) des fichiers du dossier (les zips ne sont pas déterministes)."""
    if n in ZIPS:
        d = os.path.join(STL, ZIPS[n])
        return md5(''.join(f'{f}:{md5(open(os.path.join(d, f), "rb").read())};' for f in sorted(os.listdir(d))).encode())
    p = chemin(n)
    return md5(open(p, 'rb').read()) if p else None

html = open(NOTICE, encoding='utf-8').read()
dl = {}
for m in re.finditer(r'const (DL9?)=(\{[^}]*\})', html): dl.update(json.loads(m.group(2)))
i0 = html.index('const PRINT='); i1 = html.index('];', i0)
imp = sorted({n for m in re.finditer(r'\bfc?:\[([^\]]*)\]', html[i0:i1]) for n in re.findall(r'"([^"]+\.(?:stl|zip))"', m.group(1))})
R = []
if not dl: R.append(('ECHEC', 'tables DL/DL9 introuvables dans la notice'))
for n in imp:
    if n not in ZIPS and not chemin(n): R.append(('ECHEC', f'PRINT propose {n}, absent de stl/{{{",".join(DOSSIERS)}}}'))
    if n not in dl: R.append(('ECHEC', f'PRINT propose {n} sans identifiant de téléchargement (DL/DL9) : bouton mort dans l\'artefact'))
for n in sorted(dl):
    if n not in ZIPS and not chemin(n): R.append(('ECHEC', f'DL/DL9 référence {n}, absent de stl/'))
for z, d in ZIPS.items():
    p = os.path.join(RACINE, 'site', 'stl', z)
    if not os.path.exists(p): continue      # généré par notice_statique.py (étape « page » du vérificateur)
    with zipfile.ZipFile(p) as f:
        dedans = {i.filename: md5(f.read(i)) for i in f.infolist()}
    attendu = {n: md5(open(os.path.join(STL, d, n), 'rb').read()) for n in os.listdir(os.path.join(STL, d))}
    if dedans != attendu:
        diff = sorted(set(dedans) ^ set(attendu) | {n for n in dedans if n in attendu and dedans[n] != attendu[n]})
        R.append(('ECHEC', f'site/stl/{z} ne correspond pas à stl/{d}/ ({", ".join(diff[:4])}) : relancer notice_statique.py'))

if '--maj-ref' in sys.argv:
    json.dump({n: empreinte(n) for n in sorted(dl)}, open(REF, 'w'), indent=1, sort_keys=True)
    print(f'OK {REF} réécrit ({len(dl)} fichiers)'); sys.exit(0)
ref = json.load(open(REF)) if os.path.exists(REF) else {}
if not ref: R.append(('ECHEC', 'outils/dl_ref.json absent (empreintes de référence des téléchargements)'))
chg = [n for n in sorted(dl) if n in ref and empreinte(n) != ref[n]]
if chg:
    R.append(('AVERT', f'{len(chg)} fichier(s) changé(s) depuis la dernière mise à jour des liens DL/DL9 ({", ".join(chg)}) : '
                       'les boutons de la notice (artefact) servent encore l\'ancienne version. Redéposer, mettre à jour DL/DL9, puis --maj-ref'))
for n in sorted(set(dl) - set(ref)): R.append(('AVERT', f'{n} : pas d\'empreinte de référence (lancer --maj-ref après mise à jour des liens)'))
if not any(r[0] == 'ECHEC' for r in R):
    R.append(('OK', f'{len(imp)} fichiers PRINT, {len(dl)} liens DL/DL9, {len(ZIPS)} zips cohérents ; {len(chg)} fichier(s) modifié(s) depuis les liens'))
for r in R: print(*r)
sys.exit(1 if any(r[0] == 'ECHEC' for r in R) else 0)
