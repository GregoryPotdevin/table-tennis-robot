"""Vignettes de la liste « Imprimer » de la notice (notice/th/<id>.png), rendues depuis les STL du dépôt.
    python3 vignettes.py            : contrôle (sortie 1 si une vignette ne correspond plus à son STL)
    python3 vignettes.py --ecrire   : regénère les vignettes périmées (--tout : toutes)
Les empreintes (md5 du STL rendu) sont dans notice/th/empreintes.json."""
import os, re, sys, json, glob, hashlib, subprocess, tempfile
from oscad import OPENSCAD
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
TH = os.path.join(ROOT, 'notice', 'th'); REF = os.path.join(TH, 'empreintes.json')

def items():
    s = open(os.path.join(ROOT, 'notice', 'index.html'), encoding='utf-8').read()
    bloc = s[s.index('const PRINT=['):]; bloc = bloc[:bloc.index('];')]
    for m in re.finditer(r'id:"([^"]+)"[^}]*?\bf:\["([^"]+)"', bloc):
        if m.group(2).endswith('.stl'): yield m.group(1), m.group(2)

def stl(nom):
    c = sorted(glob.glob(os.path.join(ROOT, 'stl', '**', nom), recursive=True))
    return c[0] if c else None

def rendre(src, dst):
    from PIL import Image
    with tempfile.TemporaryDirectory() as d:
        scad, png = os.path.join(d, 'v.scad'), os.path.join(d, 'v.png')
        open(scad, 'w').write(f'color("#bc6320") import("{src}");\n')
        subprocess.run([*OPENSCAD(), '-o', png, '--imgsize=600,600', '--viewall', '--autocenter', '--projection=o',
                        '--colorscheme=Tomorrow', scad], capture_output=True, check=True)
        im = Image.open(png).convert('RGBA'); px = im.load()
        fond = px[1, 1]
        for y in range(im.height):
            for x in range(im.width):
                p = px[x, y]
                if max(abs(p[i] - fond[i]) for i in range(3)) < 6: px[x, y] = (0, 0, 0, 0)
        im = im.crop(im.getbbox()); c = max(im.size) + 24
        carre = Image.new('RGBA', (c, c), (0, 0, 0, 0)); carre.paste(im, ((c - im.width) // 2, (c - im.height) // 2))
        carre.resize((198, 198), Image.LANCZOS).save(dst, optimize=True)

ref = json.load(open(REF)) if os.path.exists(REF) else {}
perimees, manque = [], []
for i, f in items():
    p = stl(f)
    if not p: manque.append(f'{i} ({f} introuvable)'); continue
    h = hashlib.md5(open(p, 'rb').read()).hexdigest()
    if ref.get(i) != h or '--tout' in sys.argv or not os.path.exists(os.path.join(TH, i + '.png')):
        perimees.append((i, p, h))
if '--ecrire' in sys.argv:
    for i, p, h in perimees:
        rendre(p, os.path.join(TH, i + '.png')); ref[i] = h; print('écrit', i)
    json.dump(ref, open(REF, 'w'), indent=1, sort_keys=True); perimees = []
for m in manque: print('AVERT', m)
if perimees:
    print('PÉRIMÉES : ' + ', '.join(i for i, _, _ in perimees) + ' (python3 vignettes.py --ecrire)'); sys.exit(1)
print(f'OK vignettes à jour')
