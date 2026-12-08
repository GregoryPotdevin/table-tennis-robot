"""Compare la vue 3D régénérée (site/, outils/meta.json) avec la version enregistrée dans git (HEAD).
À lancer après build.py + gen.py. Les fichiers ne sont pas identiques octet par octet d'une machine à l'autre :
on compare les pièces (noms, volumes, encombrements) et les nombres avec une tolérance.
Code de sortie 1 si la page publiée ne correspond plus au modèle."""
import json, subprocess, sys, base64, io, os
import numpy as np, trimesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
REL, ABS = 0.005, 0.15        # 0,5 % ou 0,15 (mm, g, N·m…)
def head(p):
    r = subprocess.run(['git', 'show', 'HEAD:' + p], cwd=ROOT, capture_output=True, text=True)
    return json.loads(r.stdout) if r.returncode == 0 else None
def now(p): return json.load(open(os.path.join(ROOT, p)))

def diff(a, b, p, out):
    if len(out) > 30: return
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b), key=str):
            if k not in a: out.append(f'{p}/{k} : nouveau')
            elif k not in b: out.append(f'{p}/{k} : disparu')
            else: diff(a[k], b[k], f'{p}/{k}', out)
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b): out.append(f'{p} : {len(a)} → {len(b)} éléments')
        else:
            for i, (x, y) in enumerate(zip(a, b)): diff(x, y, f'{p}[{i}]', out)
    elif isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool):
        if abs(a - b) > max(ABS, REL * abs(a)): out.append(f'{p} : {a} → {b}')
    elif a != b: out.append(f'{p} : {str(a)[:40]} → {str(b)[:40]}')

def parts(j):
    sc = trimesh.load(io.BytesIO(base64.b64decode(j['glb'])), file_type='glb')
    return {n: dict(vol=round(float(abs(g.volume)), 1), bb=np.round(g.bounds, 1).tolist())
            for n, g in sc.geometry.items()}

rows = []; bad = 0
for f in ['outils/meta.json', 'site/sim.json', 'site/cables.json'] + [f'site/model{v}.json' for v in (5, 6, 7, 8, 9, '9g')]:
    a = head(f)
    if a is None: rows.append((f, 'nouveau fichier')); bad += 1; continue
    b = now(f); out = []
    if 'model' in f:
        ABS_, REL_ = ABS, REL; globals().update(ABS=0.3, REL=0.005)   # volumes en mm³, cotes en mm
        diff(parts(a), parts(b), '', out); globals().update(ABS=ABS_, REL=REL_)
    else: diff(a, b, '', out)
    bad += bool(out)
    rows.append((f, 'à jour' if not out else 'DIFFÉRENT : ' + ' ; '.join(out[:6]) + (' …' if len(out) > 6 else '')))
# la page elle-même : le gabarit et les données doivent donner le même index.html
r = subprocess.run(['git', 'diff', '--quiet', 'HEAD', '--', 'outils/index.tpl.html'], cwd=ROOT)
if r.returncode: rows.append(('outils/index.tpl.html', 'modifié : régénérer site/index.html')); bad += 1
for f, s in rows: print(f'{f:24s} {s}')
json.dump([dict(fichier=f, etat=s) for f, s in rows], open(os.path.join(ROOT, 'outils', 'site_check.json'), 'w'), ensure_ascii=False)
sys.exit(1 if bad else 0)
