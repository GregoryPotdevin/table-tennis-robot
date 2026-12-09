"""Page des décors de la plaque avant : site/designs/index.html (GitHub Pages) depuis cad/tete/plaque_avant_designs.scad.
Usage : python3 designs_page.py   (depuis outils/ ; il faut openscad)"""
from oscad import OPENSCAD
import os, subprocess, tempfile, base64, json, gzip, trimesh
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SRC = os.path.join(ROOT, 'cad', 'tete', 'plaque_avant_designs.scad')
tmp = tempfile.mkdtemp(prefix='deco_')
jobs = [('plaque', ['-D', 'quoi="plaque"'])] + [(f'relief{i}', ['-D', f'style={i}']) for i in range(1, 25)]
def run(j):
    n, a = j; out = os.path.join(tmp, n + '.stl')
    subprocess.run([*OPENSCAD(), '-o', out, *a, SRC], check=True, capture_output=True); return n, out
with ThreadPoolExecutor(8) as ex: files = dict(ex.map(run, jobs))
data = {n: base64.b64encode(gzip.compress(trimesh.load(f).export(file_type='stl'), 9, mtime=0)).decode() for n, f in sorted(files.items())}
html = open(os.path.join(ROOT, 'outils', 'designs.tpl.html'), encoding='utf-8').read().replace('__DATA__', json.dumps(data))
os.makedirs(os.path.join(ROOT, 'site', 'designs'), exist_ok=True)
open(os.path.join(ROOT, 'site', 'designs', 'index.html'), 'w', encoding='utf-8').write(html)
print('site/designs/index.html', len(html) // 1024, 'ko')
