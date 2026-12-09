"""Commande OpenSCAD à utiliser par tous les outils.
Préfère un OpenSCAD récent (2024+, moteur Manifold : exports ~20× plus rapides qu'en 2021.01 avec CGAL) :
variable OPENSCAD, sinon `openscad-nightly` dans le PATH, sinon `openscad`."""
import os, re, shutil, subprocess, functools

@functools.lru_cache(None)
def OPENSCAD():
    exe = os.environ.get('OPENSCAD') or shutil.which('openscad-nightly') or 'openscad'
    try: v = subprocess.run([exe, '--version'], capture_output=True, text=True).stderr + subprocess.run([exe, '--version'], capture_output=True, text=True).stdout
    except OSError: v = ''
    an = re.search(r'version (\d{4})', v)
    return [exe] + (['--backend=manifold'] if an and int(an.group(1)) >= 2024 else [])
